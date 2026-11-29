// Renders the app icon (see docs/DESIGN.md). Run: swift design/render_icon.swift <out.png>
import AppKit

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
// Flip to top-left origin, like the SVG sketch.
ctx.translateBy(x: 0, y: CGFloat(size))
ctx.scaleBy(x: 1, y: -1)

// Background: cranberry radial glow.
let gradient = CGGradient(colorsSpace: space, colors: [color(0xC23B4A), color(0x8E2330)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(gradient, startCenter: CGPoint(x: 310, y: 250), startRadius: 0, endCenter: CGPoint(x: 310, y: 250), endRadius: 900, options: [.drawsAfterEndLocation])

let gold = color(0xE9B84A)

// Ribbon leaving the frame (behind the tag).
ctx.setStrokeColor(gold)
ctx.setLineCap(.round)
ctx.setLineWidth(46)

ctx.saveGState()
ctx.translateBy(x: 512, y: 540)
ctx.rotate(by: 12 * .pi / 180)
ctx.translateBy(x: -512, y: -540)

// Tag outline with clipped top-right corner.
let tag = CGMutablePath()
tag.move(to: CGPoint(x: 310, y: 260))
tag.addLine(to: CGPoint(x: 630, y: 260))
tag.addLine(to: CGPoint(x: 750, y: 380))
tag.addArc(tangent1End: CGPoint(x: 750, y: 820), tangent2End: CGPoint(x: 700, y: 820), radius: 48)
tag.addArc(tangent1End: CGPoint(x: 270, y: 820), tangent2End: CGPoint(x: 270, y: 770), radius: 48)
tag.addArc(tangent1End: CGPoint(x: 270, y: 260), tangent2End: CGPoint(x: 320, y: 260), radius: 48)
tag.closeSubpath()

// Ribbon through the eyelet, drawn first so the tag sits on top of its tail.
let ribbon = CGMutablePath()
ribbon.move(to: CGPoint(x: 648, y: 355))
ribbon.addCurve(to: CGPoint(x: 900, y: 40), control1: CGPoint(x: 700, y: 200), control2: CGPoint(x: 820, y: 60))
ctx.addPath(ribbon); ctx.strokePath()

ctx.setShadow(offset: CGSize(width: 0, height: 18), blur: 40, color: CGColor(gray: 0, alpha: 0.28))
ctx.addPath(tag); ctx.setFillColor(color(0xFFF7EB)); ctx.fillPath()
ctx.setShadow(offset: .zero, blur: 0, color: nil)

// Pine stripe across the lower third, clipped to the tag.
ctx.saveGState()
ctx.addPath(tag); ctx.clip()
ctx.setFillColor(color(0x215843))
ctx.fill(CGRect(x: 250, y: 640, width: 520, height: 72))
ctx.restoreGState()

// Eyelet.
ctx.setFillColor(color(0x8E2330))
ctx.fillEllipse(in: CGRect(x: 612, y: 318, width: 72, height: 72))
ctx.setStrokeColor(gold); ctx.setLineWidth(18)
ctx.strokeEllipse(in: CGRect(x: 612, y: 318, width: 72, height: 72))

// Four-point sparkle.
let c = CGPoint(x: 440, y: 470), r: CGFloat = 96, k: CGFloat = 24
let star = CGMutablePath()
star.move(to: CGPoint(x: c.x, y: c.y - r))
star.addLine(to: CGPoint(x: c.x + k, y: c.y - k))
star.addLine(to: CGPoint(x: c.x + r, y: c.y))
star.addLine(to: CGPoint(x: c.x + k, y: c.y + k))
star.addLine(to: CGPoint(x: c.x, y: c.y + r))
star.addLine(to: CGPoint(x: c.x - k, y: c.y + k))
star.addLine(to: CGPoint(x: c.x - r, y: c.y))
star.addLine(to: CGPoint(x: c.x - k, y: c.y - k))
star.closeSubpath()
ctx.addPath(star); ctx.setFillColor(gold); ctx.fillPath()
ctx.restoreGState()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
