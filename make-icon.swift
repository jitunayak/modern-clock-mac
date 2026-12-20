import AppKit
import ImageIO

let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

let canvas = NSRect(x: 0, y: 0, width: size, height: size)
let rounded = NSBezierPath(roundedRect: NSRect(x: 28, y: 28, width: 968, height: 968), xRadius: 230, yRadius: 230)
rounded.addClip()

NSColor.black.setFill()
canvas.fill()

let darkGlass = NSGradient(colors: [
    NSColor(calibratedWhite: 0.05, alpha: 1),
    NSColor(calibratedWhite: 0.18, alpha: 1),
    NSColor(calibratedWhite: 0.03, alpha: 1)
])!
darkGlass.draw(in: canvas, angle: 35)

func polygon(_ points: [NSPoint], fill: NSColor, stroke: NSColor? = nil, width: CGFloat = 1) {
    let path = NSBezierPath()
    path.move(to: points[0])
    for point in points.dropFirst() { path.line(to: point) }
    path.close()
    fill.setFill(); path.fill()
    if let stroke { stroke.setStroke(); path.lineWidth = width; path.stroke() }
}

// Faceted crystal silhouette.
let top = NSPoint(x: 512, y: 902)
let left = NSPoint(x: 178, y: 654)
let right = NSPoint(x: 846, y: 654)
let bottom = NSPoint(x: 512, y: 144)
polygon([top, left, NSPoint(x: 512, y: 654)], fill: NSColor(calibratedWhite: 0.96, alpha: 0.96))
polygon([top, NSPoint(x: 512, y: 654), right], fill: NSColor(calibratedWhite: 0.70, alpha: 0.98))
polygon([left, bottom, NSPoint(x: 512, y: 654)], fill: NSColor(calibratedWhite: 0.34, alpha: 0.98))
polygon([NSPoint(x: 512, y: 654), bottom, right], fill: NSColor(calibratedWhite: 0.16, alpha: 0.98))
polygon([left, NSPoint(x: 512, y: 654), bottom], fill: NSColor(calibratedWhite: 0.56, alpha: 0.98))
polygon([NSPoint(x: 512, y: 654), right, bottom], fill: NSColor(calibratedWhite: 0.28, alpha: 0.98))

// White crystal edge and glass highlight.
let edge = NSBezierPath()
edge.move(to: top); edge.line(to: left); edge.line(to: bottom); edge.line(to: right); edge.line(to: top)
NSColor.white.withAlphaComponent(0.92).setStroke(); edge.lineWidth = 8; edge.lineJoinStyle = .round; edge.stroke()
let shine = NSBezierPath(); shine.move(to: NSPoint(x: 264, y: 760)); shine.curve(to: NSPoint(x: 470, y: 852), controlPoint1: NSPoint(x: 316, y: 864), controlPoint2: NSPoint(x: 402, y: 892))
NSColor.white.withAlphaComponent(0.72).setStroke(); shine.lineWidth = 16; shine.lineCapStyle = .round; shine.stroke()

// Minimal clock hands cut into the crystal face.
let center = NSPoint(x: 512, y: 604)
func hand(to point: NSPoint, width: CGFloat, color: NSColor) {
    let path = NSBezierPath(); path.move(to: center); path.line(to: point); path.lineWidth = width; path.lineCapStyle = .round
    color.setStroke(); path.stroke()
}
hand(to: NSPoint(x: 512, y: 742), width: 22, color: .black)
hand(to: NSPoint(x: 668, y: 530), width: 14, color: NSColor.black.withAlphaComponent(0.85))
NSColor.black.setFill(); NSBezierPath(ovalIn: NSRect(x: center.x - 20, y: center.y - 20, width: 40, height: 40)).fill()
NSColor.white.setFill(); NSBezierPath(ovalIn: NSRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14)).fill()

image.unlockFocus()
guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
