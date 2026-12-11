import AppKit

enum IconError: Error { case missingOutput, bitmapUnavailable, symbolUnavailable, encodingFailed }

@MainActor
func makeIcon() throws {
    guard CommandLine.arguments.count == 2 else { throw IconError.missingOutput }
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
                                        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { throw IconError.bitmapUnavailable }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    NSColor(white: 0.16, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 1024, height: 1024), xRadius: 224, yRadius: 224).fill()
    let configuration = NSImage.SymbolConfiguration(pointSize: 520, weight: .semibold)
        .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
    guard let symbol = NSImage(systemSymbolName: "eye.slash", accessibilityDescription: nil)?
        .withSymbolConfiguration(configuration) else {
        NSGraphicsContext.restoreGraphicsState()
        throw IconError.symbolUnavailable
    }
    let scale = min(700 / symbol.size.width, 600 / symbol.size.height)
    let size = NSSize(width: symbol.size.width * scale, height: symbol.size.height * scale)
    symbol.draw(in: NSRect(x: (1024 - size.width) / 2, y: (1024 - size.height) / 2, width: size.width, height: size.height))
    NSGraphicsContext.restoreGraphicsState()
    guard let data = bitmap.representation(using: .png, properties: [:]) else { throw IconError.encodingFailed }
    try data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]), options: .atomic)
}

try await makeIcon()
