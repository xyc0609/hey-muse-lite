import AppKit
import Foundation

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 64, 128, 256, 512, 1024] {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    let canvas = CGFloat(size)
    let inset = canvas * 0.075
    let box = NSRect(x: inset, y: inset, width: canvas - 2 * inset, height: canvas - 2 * inset)
    let path = NSBezierPath(roundedRect: box, xRadius: canvas * 0.20, yRadius: canvas * 0.20)
    let gradient = NSGradient(starting: NSColor(calibratedRed: 0.19, green: 0.58, blue: 1, alpha: 1),
                              ending: NSColor(calibratedRed: 0.08, green: 0.28, blue: 0.83, alpha: 1))!
    gradient.draw(in: path, angle: -70)
    NSColor.white.withAlphaComponent(0.96).setFill()
    for (index, height) in [0.22, 0.40, 0.57, 0.35, 0.18].enumerated() {
        let width = canvas * 0.065
        let h = canvas * height
        let x = canvas * 0.28 + CGFloat(index) * canvas * 0.095
        NSBezierPath(roundedRect: NSRect(x: x, y: (canvas - h) / 2, width: width, height: h), xRadius: width / 2, yRadius: width / 2).fill()
    }
    image.unlockFocus()
    let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
    let png = bitmap.representation(using: .png, properties: [:])!
    let filename: String
    if size == 1024 { filename = "icon_512x512@2x.png" }
    else { filename = "icon_\(size)x\(size).png" }
    try png.write(to: folder.appendingPathComponent(filename))
    if size >= 32 && size <= 512 {
        try png.write(to: folder.appendingPathComponent("icon_\(size / 2)x\(size / 2)@2x.png"))
    }
}
