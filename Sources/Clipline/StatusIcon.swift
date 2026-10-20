import AppKit

enum StatusIcon {
    static func image(watchingClipboard: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            let context = NSGraphicsContext.current!.cgContext
            context.scaleBy(x: 0.75, y: 0.75)
            NSColor.black.set()
            let card = NSBezierPath()
            card.move(to: NSPoint(x: 3.8, y: 6.3))
            card.line(to: NSPoint(x: 18.2, y: 3.7))
            card.curve(to: NSPoint(x: 20.7, y: 5.5), controlPoint1: NSPoint(x: 19.5, y: 3.5), controlPoint2: NSPoint(x: 20.4, y: 4.2))
            card.line(to: NSPoint(x: 22, y: 13))
            card.curve(to: NSPoint(x: 16, y: 19.3), controlPoint1: NSPoint(x: 22.3, y: 15), controlPoint2: NSPoint(x: 18.3, y: 18.9))
            card.line(to: NSPoint(x: 6.3, y: 21))
            card.curve(to: NSPoint(x: 3.8, y: 19.2), controlPoint1: NSPoint(x: 4.9, y: 21.3), controlPoint2: NSPoint(x: 4, y: 20.5))
            card.line(to: NSPoint(x: 2, y: 9))
            card.curve(to: NSPoint(x: 3.8, y: 6.3), controlPoint1: NSPoint(x: 1.7, y: 7.5), controlPoint2: NSPoint(x: 2.4, y: 6.6))
            card.close()
            card.lineWidth = 1.6
            if watchingClipboard { card.fill() } else { card.stroke() }

            let fold = NSBezierPath()
            fold.move(to: NSPoint(x: 16, y: 19.3))
            fold.curve(to: NSPoint(x: 22, y: 13), controlPoint1: NSPoint(x: 19.4, y: 18.6), controlPoint2: NSPoint(x: 17, y: 14.5))
            fold.lineWidth = 1.4
            fold.lineCapStyle = .round
            context.saveGState()
            if watchingClipboard { context.setBlendMode(.clear) }
            fold.stroke()
            context.restoreGState()

            let clip = NSBezierPath(roundedRect: NSRect(x: 10, y: 1.4, width: 4.3, height: 5.7), xRadius: 1.3, yRadius: 1.3)
            // A small gap keeps the clip legible against the filled card at menu-bar size.
            context.saveGState()
            context.setBlendMode(.clear)
            clip.lineWidth = 1.4
            clip.stroke()
            context.restoreGState()
            clip.fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
