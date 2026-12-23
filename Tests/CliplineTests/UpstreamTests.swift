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
        let line = Line(searchFile: folder.appendingPathComponent("SearchIndex.json"))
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
        func pump(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }

        // With the real folder settings: images that hung by themselves from a chosen folder are the user's own files.
        let chosen = folder.appendingPathComponent("chosen")
        try Inbox.selectFolder(chosen)
        assert(Inbox.customFolder?.path == chosen.path && !Inbox.isEnabled)
        let own = try (0..<5).map { n -> URL in
            let url = chosen.appendingPathComponent("own-\(n).png")
            try png.write(to: url); return url
        }
        let mine = Line(searchFile: folder.appendingPathComponent("SearchIndex.json"))
        for item in mine.items { mine.drop(item.id, quietly: true) }
        mine.maxItems = 100
        let ids = own.map { mine.hang($0, quietly: true)! }
        assert(ids.allSatisfy { mine.corner(of: $0) == .hide && !mine.trashesWhenTakenDown($0) })
        mine.query = "matches nothing"
        assert(mine.neighbours(of: ids[2], toTheLeft: true).isEmpty, "Photos a search hides must not come down")
        mine.query = ""
        assert(mine.neighbours(of: ids[2], toTheLeft: true).count == 2)
        mine.pressCorner(ids[4])
        mine.discard([ids[3]])
        mine.takeDown(ids[1], toTheLeft: true); pump(0.2)
        mine.clear(); pump(0.4)
        assert(mine.liveCount == 0)
        assert(own.allSatisfy { FileManager.default.fileExists(atPath: $0.path) }, "Taking down must never trash a chosen folder's files")
        mine.putBack()
        assert(mine.liveCount > 0)
        print("PASS taking down keeps every file in a chosen folder")

        // Sharing hands over an independent copy without the annotation ID, or nothing.
        let shared = folder.appendingPathComponent("shared.png")
        try png.write(to: shared)
        assert(setxattr(shared.path, AnnotationArchive.attribute, "id", 2, 0, 0) == 0)
        let copy = Share.shared.snapshot(of: shared)!
        defer { try? FileManager.default.removeItem(at: copy.deletingLastPathComponent()) }
        func inode(_ url: URL) throws -> Int? { try FileManager.default.attributesOfItem(atPath: url.path)[.systemFileNumber] as? Int }
        check(try Data(contentsOf: copy) == png && inode(copy) != inode(shared))
        assert(getxattr(copy.path, AnnotationArchive.attribute, nil, 0, 0, 0) < 0)
        assert(getxattr(shared.path, AnnotationArchive.attribute, nil, 0, 0, 0) == 2)
        assert(Share.shared.snapshot(of: folder.appendingPathComponent("gone.png")) == nil)
        try FileManager.default.setAttributes([.posixPermissions: 0o444, .immutable: true], ofItemAtPath: shared.path)
        let locked = Share.shared.snapshot(of: shared)
        try FileManager.default.setAttributes([.immutable: false], ofItemAtPath: shared.path)
        assert(locked.map { getxattr($0.path, AnnotationArchive.attribute, nil, 0, 0, 0) < 0 } == true, "A locked photo can be shared")
        if let locked { try FileManager.default.removeItem(at: locked.deletingLastPathComponent()) }
        print("PASS sharing gives an independent copy without the annotation ID")

        // Words read before a photo was covered up or taken down are not kept.
        func words(_ text: String) -> Data {
            let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 600, pixelsHigh: 120, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
            NSColor.white.setFill(); NSRect(x: 0, y: 0, width: 600, height: 120).fill()
            (text as NSString).draw(at: NSPoint(x: 30, y: 30), withAttributes: [.font: NSFont.systemFont(ofSize: 48), .foregroundColor: NSColor.black])
            NSGraphicsContext.restoreGraphicsState()
            return bitmap.representation(using: .png, properties: [:])!
        }
        let indexFile = folder.appendingPathComponent("words.json")
        let index = SearchIndex(file: indexFile)
        let covered = folder.appendingPathComponent("covered.png"), taken = folder.appendingPathComponent("taken.png")
        try words("Private 7351").write(to: covered); try words("Removed 8264").write(to: taken)
        index.update([covered, taken])
        Thread.sleep(forTimeInterval: 1) // the old pixels are read in the background; nothing is delivered yet
        try words("Public words").write(to: covered)
        index.update([covered])
        let deadline = Date().addingTimeInterval(30) // the first recognition loads the model
        while !index.matches(covered, ["public"]) && Date() < deadline { pump(0.2) }
        pump(1.5) // written a second after the last change
        assert(index.matches(covered, ["public"]) && !index.matches(covered, ["7351"]) && !index.matches(taken, ["8264"]))
        let kept = try String(contentsOf: indexFile, encoding: .utf8)
        assert(!kept.contains("7351") && !kept.contains("8264"))
        try words("Later words").write(to: covered)
        index.update([covered]); index.flush()
        assert(!index.matches(covered, ["public"]), "Old words must go before the new ones are read")
        let flushed = try String(contentsOf: indexFile, encoding: .utf8)
        assert(!flushed.contains("public"))
        print("PASS search keeps no words from an older version or a photo taken down")

        assert(Shortcut(keyCode: Shortcut.capture.keyCode, modifiers: [.shift, .command], key: "2").isCapture)
        assert(!Shortcut.standard.isCapture && !Shortcut.standardSearch.isCapture && Shortcut.clear == nil)

        var received: [URL] = []
        let watchFolder = folder.appendingPathComponent("watched")
        try FileManager.default.createDirectory(at: watchFolder, withIntermediateDirectories: true)
        let watcher = ScreenshotWatcher(folder: watchFolder, anyImage: true, onNew: { received.append($0) }, onChange: {})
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
