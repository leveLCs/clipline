import AppKit

@main struct UpstreamTests {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clipline-upstream-\(UUID().uuidString)").resolvingSymlinksInPath()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let domain = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName
        precondition(domain != "io.github.leveLCs.Clipline")
        UserDefaults.standard.removePersistentDomain(forName: domain)
        defer { UserDefaults.standard.removePersistentDomain(forName: domain) }
        UserDefaults.standard.set(true, forKey: "soundOff")
        func check(_ value: Bool) { assert(value) }
        let heic = folder.appendingPathComponent("bad.heic")
        func whole(_ bytes: [UInt8], extension ext: String = "heic", before: Int? = nil) throws -> Bool {
            let url = folder.appendingPathComponent("fixture").appendingPathExtension(ext)
            try Data(bytes).write(to: url)
            return ScreenshotWatcher.isWhole(url, size: bytes.count, before: before)
        }
        if CommandLine.arguments.contains("--malformed-heic") {
            // A second box claims Int.max bytes after a valid first box.
            try Data([0,0,0,8,102,114,101,101,0,0,0,1,109,100,97,116,127,255,255,255,255,255,255,255]).write(to: heic)
            assert(!ScreenshotWatcher.isWhole(heic, size: 24, before: nil))
            check(try !whole([0,0,0,1,109,100,97,116,255,255,255,255,255,255,255,255]))
            check(try !whole([0,0,0,1,109,100,97,116,0,0,0,0,0,0,0,8]))
            check(try whole([0,0,0,1,109,100,97,116,0,0,0,0,0,0,0,16]))
            print("PASS malformed and extended HEIC boxes fail safely")
            return
        }
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 80, pixelsHigh: 60, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.systemBlue.setFill(); NSRect(x: 0, y: 0, width: 80, height: 60).fill()
        NSGraphicsContext.restoreGraphicsState()
        let png = bitmap.representation(using: .png, properties: [:])!
        check(try whole(Array(png), extension: "png"))
        check(try !whole(Array(png.dropLast(8)), extension: "png"))
        check(try !whole([73,73,42,0], extension: "tiff"))
        check(try whole([73,73,42,0], extension: "tiff", before: 4))
        print("PASS complete and incomplete image detection")
        let urls = try (0..<4).map { n -> URL in
            let url = folder.appendingPathComponent("image-\(n).png")
            try png.write(to: url); return url
        }
        let line = Line()
        let first = line.hang(urls[0], quietly: true)!
        let second = line.hang(urls[1], quietly: true)!
        let third = line.hang(urls[2], quietly: true)!
        line.discard(third, quietly: true)
        line.setHeld(first, true)
        line.maxItems = 2
        line.putBack()
        assert(line.items.contains { $0.id == first && $0.held && !$0.falling }, "Put back must not evict a held photo")
        assert(line.items.contains { $0.id == second && $0.falling })
        assert(urls.allSatisfy { FileManager.default.fileExists(atPath: $0.path) })
        line.pin(first)
        assert(line.items.first?.id == first && line.items.first?.kept == true)
        line.maxItems = 1
        _ = line.hang(urls[3], quietly: true)
        assert(line.items.first?.id == first && line.items.first?.falling == false)
        line.trim()
        assert(line.liveCount == 1 && line.keptCount == 1)
        assert(line.hangKept(urls[1]))
        assert(line.items.contains { $0.url == urls[1] && $0.kept && $0.byHand && !$0.falling }, "Manual pin must precede capacity eviction")
        assert(line.items.contains { $0.id == first && $0.kept && !$0.falling })
        let absent = folder.appendingPathComponent("missing.png")
        let absentID = UUID()
        assert(!Held.show(absentID, url: absent, line: line, onHangBack: { _, _ in assertionFailure() }))
        assert(!Held.heldIDs.contains(absentID))
        print("PASS pinning, held protection, failed hold, manual pinned capacity and put back")
        var received: [URL] = []
        let watchFolder = folder.appendingPathComponent("watched")
        try FileManager.default.createDirectory(at: watchFolder, withIntermediateDirectories: true)
        let watcher = ScreenshotWatcher(folder: watchFolder, anyImage: true, onNew: { received.append($0) }, onChange: {})
        func pump(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
        watcher.start(); pump(0.6)
        let partial = watchFolder.appendingPathComponent("partial.png")
        try png.dropLast(12).write(to: partial); pump(0.9)
        assert(received.isEmpty)
        let handle = try FileHandle(forWritingTo: partial); try handle.seekToEnd(); try handle.write(contentsOf: png.suffix(12)); try handle.close()
        pump(1.3)
        assert(received.map { $0.resolvingSymlinksInPath().path } == [partial.resolvingSymlinksInPath().path], "received=\(received.map { $0.absoluteString }) expected=\(partial.absoluteString)")
        let cancelled = watchFolder.appendingPathComponent("cancelled.png")
        try png.dropLast(12).write(to: cancelled); pump(0.6); watcher.stop()
        try png.write(to: cancelled); pump(0.8)
        assert(received.map { $0.resolvingSymlinksInPath().path } == [partial.resolvingSymlinksInPath().path], "received=\(received.map { $0.absoluteString }) expected=\(partial.absoluteString)")
        print("PASS real folder watcher waits for complete bytes and stops pending delivery")
    }
}
