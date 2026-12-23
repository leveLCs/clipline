import AppKit

/// The words on what hangs, so the line can be searched. A screenshot's are
/// read once with the system's text recognition when it hangs, on this Mac
/// and in the background, and kept on disk with the date of the file they
/// came from. A note's or a link's are its own, read as they are.
@MainActor
final class SearchIndex {
    private struct Entry: Codable {
        var modified: Double
        var text: String
    }

    private var entries: [String: Entry] = [:]
    private var reading: Set<String> = []
    private var live: Set<String> = []
    private var saveWork: DispatchWorkItem?
    private let queue = DispatchQueue(label: "io.github.leveLCs.Clipline.read-text", qos: .utility)
    /// Called when new words arrive, so a search under way sees them.
    var onChange: () -> Void = {}

    nonisolated static let defaultFile = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Clipline/SearchIndex.json")

    private let file: URL

    init(file: URL = SearchIndex.defaultFile) {
        self.file = file
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode([String: Entry].self, from: data) {
            entries = saved
        }
    }

    /// Keeps the words of exactly what hangs: reads what is new or changed,
    /// forgets what left. Cheap when nothing changed.
    func update(_ urls: [URL]) {
        live = Set(urls.map(\.path))
        let before = entries.count
        entries = entries.filter { live.contains($0.key) }
        if entries.count != before { scheduleSave() }
        for url in urls where !isText(url) { read(url) }
    }

    private func read(_ url: URL) {
        let path = url.path
        guard let modified = Note.modificationDate(url)?.timeIntervalSince1970 else { return }
        if let old = entries[path] {
            if old.modified == modified { return }
            // The old words go at once, not when the new ones are ready: they may just have been covered up.
            entries[path] = nil
            scheduleSave()
        }
        guard reading.insert(path).inserted else { return }
        queue.async { [weak self] in
            let text = Self.recognize(url)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.reading.remove(path)
                    // Taken down or saved over while it was read: words since covered up must not be kept.
                    guard self.live.contains(path) else { return }
                    guard Note.modificationDate(url)?.timeIntervalSince1970 == modified else { self.read(url); return }
                    self.entries[path] = Entry(modified: modified, text: Self.fold(text ?? ""))
                    self.scheduleSave()
                    self.onChange()
                }
            }
        }
    }

    /// The text in a picture, or in a recording's first frame.
    nonisolated private static func recognize(_ url: URL) -> String? {
        guard let image = makeThumbnail(url, maxPixels: 2400)?
            .cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        return try? TextRecognition.recognize(image)
    }

    /// Whether an item has every word of the search, ignoring case, accents
    /// and width: "menu" finds "Menú".
    func matches(_ url: URL, _ words: [String]) -> Bool {
        let text: String
        if isText(url) {
            guard let note = Note.cached(url) else { return false }
            var parts = [note.title, note.body]
            if let link = note.link { parts += [link.host ?? "", link.path] }
            text = Self.fold(parts.joined(separator: "\n"))
        } else {
            text = entries[url.path]?.text ?? ""
        }
        return words.allSatisfy { text.contains($0) }
    }

    /// The words of a search, folded the same way as what is searched.
    static func words(_ query: String) -> [String] {
        fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    nonisolated static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    /// Written a moment after the last change, private to the user, like the
    /// screenshots it comes from.
    private func scheduleSave() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, let data = try? JSONEncoder().encode(self.entries) else { return }
            let file = self.file
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: file, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    /// On quitting, what waits to be written is written now.
    func flush() { saveWork?.perform() }
}
