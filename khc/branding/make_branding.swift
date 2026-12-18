// KHC branding – renders branding images from the KHC logo, for every KHC app.
// Usage: swift make_branding.swift <logo.jpg> <out-dir> ["Product Name"] ["credit line"]
// Every product name is shown with "King's House Church" directly underneath it (user request 2026-12-14).
// Output: splash (400x348), toolbar brand strip (logo + name), and square app icons.
import AppKit

let args = CommandLine.arguments
guard args.count >= 3, let logo = NSImage(contentsOfFile: args[1]) else { print("usage: make_branding.swift <logo> <outdir>"); exit(1) }
let out = args[2]

let charcoal = NSColor(srgbRed: 0x1A/255.0, green: 0x1A/255.0, blue: 0x1E/255.0, alpha: 1)
let purple   = NSColor(srgbRed: 0x5F/255.0, green: 0x03/255.0, blue: 0x91/255.0, alpha: 1)
let gold     = NSColor(srgbRed: 0xE7/255.0, green: 0xAB/255.0, blue: 0x26/255.0, alpha: 1)
let goldHi   = NSColor(srgbRed: 0xFF/255.0, green: 0xD9/255.0, blue: 0x4A/255.0, alpha: 1)
let grey     = NSColor(srgbRed: 0.65, green: 0.65, blue: 0.68, alpha: 1)

func render(_ w: Int, _ h: Int, _ draw: () -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}
func save(_ rep: NSBitmapImageRep, _ name: String) {
    let path = (out as NSString).appendingPathComponent(name)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    print("wrote", path)
}
func text(_ s: String, _ size: CGFloat, _ color: NSColor, bold: Bool = true) -> NSAttributedString {
    let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
    return NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color])
}
func drawLogo(_ r: NSRect, radius: CGFloat) {
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).addClip()
    logo.draw(in: r, from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
}

let church = "King's House Church"

// 1. Splash 400x348: charcoal, logo, gold name, credit line
save(render(400, 348) {
    charcoal.setFill(); NSRect(x: 0, y: 0, width: 400, height: 348).fill()
    purple.setFill(); NSRect(x: 0, y: 0, width: 400, height: 4).fill()
    drawLogo(NSRect(x: 110, y: 120, width: 180, height: 180), radius: 14)
    let t = text(args.count > 3 ? args[3] : "KHC Audio Studio", 28, gold); let ts = t.size()
    t.draw(at: NSPoint(x: (400 - ts.width) / 2, y: 78))
    let k = text(church, 15, gold, bold: false); let ks = k.size()
    k.draw(at: NSPoint(x: (400 - ks.width) / 2, y: 56))
    let c = text(args.count > 4 ? args[4] : "based on Ardour (GPL)", 11, grey, bold: false); let cs = c.size()
    c.draw(at: NSPoint(x: (400 - cs.width) / 2, y: 24))
}, "splash.png")

// 2. Toolbar brand strip (2x for Retina; shown at 22 px high): logo + name in gold
let H = 44
let product = args.count > 3 ? args[3] : "KHC Audio Studio"
let name = text(product, 23, gold)
let sub = text(church, 14, gold, bold: false)          // "King's House Church" under the product name
let W = H + 10 + Int(ceil(max(name.size().width, sub.size().width))) + 4
save(render(W, H) {
    drawLogo(NSRect(x: 0, y: 0, width: H, height: H), radius: 6)
    name.draw(at: NSPoint(x: CGFloat(H + 10), y: 15))
    sub.draw(at: NSPoint(x: CGFloat(H + 10), y: -1))
}, "toolbar_brand@2x.png")

// 3. App icons: logo on rounded tile with a thin gold rim
for s in [16, 22, 32, 48, 64, 128, 256, 512, 1024] {
    save(render(s, s) {
        let m = CGFloat(s) * 0.06, r = CGFloat(s) * 0.2
        let rect = NSRect(x: m, y: m, width: CGFloat(s) - 2 * m, height: CGFloat(s) - 2 * m)
        drawLogo(rect, radius: r)
        if s >= 48 { goldHi.setStroke(); let p = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: r, yRadius: r); p.lineWidth = max(1, CGFloat(s) / 128); p.stroke() }
    }, "icon_\(s).png")
}
