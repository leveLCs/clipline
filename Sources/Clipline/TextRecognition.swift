import AppKit
import Vision

enum TextRecognition {
    static func recognize(_ image: CGImage) throws -> String? {
        let mixed = VNRecognizeTextRequest(), detected = VNRecognizeTextRequest()
        let supported = try mixed.supportedRecognitionLanguages()
        for request in [mixed, detected] {
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["zh-Hant", "en-US"].filter { supported.contains($0) }
        }
        detected.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image).perform([mixed, detected])
        // Chinese-first reading garbles English ("Helo", "fu11"), and language detection can drop the Chinese
        // from a mixed line, so only lines without Chinese come from the detected pass.
        let text = (mixed.results ?? []).compactMap { line -> String? in
            guard let text = line.topCandidates(1).first?.string, isLatin(text) else {
                return line.topCandidates(1).first?.string
            }
            let box = line.boundingBox
            let slack = box.height * CGFloat(image.height) / CGFloat(image.width)
            // Matching both ends skips lines the two passes split differently, which would lose or repeat words.
            let match = detected.results?.first {
                box.minY < $0.boundingBox.midY && $0.boundingBox.midY < box.maxY
                    && abs($0.boundingBox.minX - box.minX) < slack && abs($0.boundingBox.maxX - box.maxX) < slack
            }
            return match?.topCandidates(1).first?.string ?? text
        }
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private static func isLatin(_ text: String) -> Bool {
        let letters = text.unicodeScalars.filter(\.properties.isAlphabetic)
        return !letters.isEmpty && letters.allSatisfy { $0.value < 0x250 }
    }

    @MainActor
    static func copy(_ text: String?, to pasteboard: NSPasteboard = .general) -> Bool {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        pasteboard.clearContents()
        return pasteboard.setString(text, forType: .string)
    }
}

enum CaptureStorage {
    static func save(_ image: CGImage, folder: URL = Inbox.folder) throws -> URL {
        guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let id = UUID().uuidString
        let temporary = folder.appendingPathComponent(".capture-\(id).tmp")
        let destination = folder.appendingPathComponent("Capture-\(id).png")
        let fd = open(temporary.path, O_WRONLY | O_CREAT | O_EXCL, S_IRUSR | S_IWUSR)
        guard fd >= 0 else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close(); try? fm.removeItem(at: temporary) }
        try handle.write(contentsOf: png)
        try handle.close()
        // Only expose a complete PNG to the folder watcher, with private permissions already set.
        try fm.moveItem(at: temporary, to: destination)
        return destination
    }
}
