import AppKit
import ImageIO

let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

let rect = NSRect(x: 34, y: 34, width: 956, height: 956)
let path = NSBezierPath(roundedRect: rect, xRadius: 228, yRadius: 228)
path.addClip()

let background = NSGradient(colors: [
    NSColor(calibratedRed: 0.08, green: 0.12, blue: 0.25, alpha: 1),
    NSColor(calibratedRed: 0.18, green: 0.36, blue: 0.58, alpha: 1),
    NSColor(calibratedRed: 0.46, green: 0.20, blue: 0.64, alpha: 1)
])!
background.draw(in: rect, angle: 42)

let glow = NSGradient(colors: [NSColor.white.withAlphaComponent(0.34), NSColor.clear])!
glow.draw(from: NSPoint(x: 190, y: 900), to: NSPoint(x: 720, y: 330), options: [])

NSColor.white.withAlphaComponent(0.10).setFill()
NSBezierPath(ovalIn: NSRect(x: -130, y: 570, width: 610, height: 610)).fill()
NSColor(calibratedRed: 0.35, green: 0.85, blue: 1, alpha: 0.20).setFill()
NSBezierPath(ovalIn: NSRect(x: 590, y: -170, width: 560, height: 560)).fill()

let glassRect = NSRect(x: 116, y: 116, width: 792, height: 792)
let glassPath = NSBezierPath(roundedRect: glassRect, xRadius: 185, yRadius: 185)
NSColor.white.withAlphaComponent(0.13).setFill()
glassPath.fill()
NSColor.white.withAlphaComponent(0.36).setStroke()
glassPath.lineWidth = 5
glassPath.stroke()

let face = NSRect(x: 210, y: 210, width: 604, height: 604)
let facePath = NSBezierPath(ovalIn: face)
NSColor.black.withAlphaComponent(0.18).setFill()
facePath.fill()
NSColor.white.withAlphaComponent(0.42).setStroke()
facePath.lineWidth = 4
facePath.stroke()

let center = NSPoint(x: face.midX, y: face.midY)
for tick in 0..<12 {
    let angle = CGFloat(tick) * .pi / 6
    let outer = NSPoint(x: center.x + cos(angle) * 257, y: center.y + sin(angle) * 257)
    let inner = NSPoint(x: center.x + cos(angle) * (tick % 3 == 0 ? 222 : 238), y: center.y + sin(angle) * (tick % 3 == 0 ? 222 : 238))
    let tickPath = NSBezierPath(); tickPath.move(to: inner); tickPath.line(to: outer)
    tickPath.lineWidth = tick % 3 == 0 ? 10 : 5
    tickPath.lineCapStyle = .round
    NSColor.white.withAlphaComponent(tick % 3 == 0 ? 0.92 : 0.65).setStroke()
    tickPath.stroke()
}

func hand(to point: NSPoint, width: CGFloat, alpha: CGFloat) {
    let p = NSBezierPath(); p.move(to: center); p.line(to: point); p.lineWidth = width; p.lineCapStyle = .round
    NSColor.white.withAlphaComponent(alpha).setStroke(); p.stroke()
}
hand(to: NSPoint(x: center.x + 100, y: center.y + 136), width: 24, alpha: 0.96)
hand(to: NSPoint(x: center.x + 192, y: center.y - 62), width: 13, alpha: 0.82)
NSColor.white.setFill(); NSBezierPath(ovalIn: NSRect(x: center.x - 18, y: center.y - 18, width: 36, height: 36)).fill()

image.unlockFocus()
guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
