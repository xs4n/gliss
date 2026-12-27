#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Gliss"
BUNDLE_DIR="$PROJECT_DIR/build/${APP_NAME}.app"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$PROJECT_DIR/build/AppIcon.iconset"

echo "==> Building $APP_NAME (release)..."
cd "$PROJECT_DIR"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/${APP_NAME}"
echo "==> Packaging app bundle at $BUNDLE_DIR..."
rm -rf "$BUNDLE_DIR" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$ICONSET_DIR"

cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

# Generate bespoke machined graphite + signal orange Gliss AppIcon.icns
swift - "$ICONSET_DIR" <<'SWIFT'
import AppKit
import CoreGraphics

let outDir = CommandLine.arguments[1]
let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, px) in sizes {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext

    let inset = s * 0.08
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let path = NSBezierPath(roundedRect: rect, xRadius: s * 0.22, yRadius: s * 0.22)
    let bgGrad = NSGradient(
        starting: NSColor(red: 0.608, green: 0.478, blue: 1.000, alpha: 1.0),
        ending: NSColor(red: 0.431, green: 0.294, blue: 0.969, alpha: 1.0)
    )!
    bgGrad.draw(in: path, angle: -55)

    // Soft floating translucent glass orbs inside icon (matching reference!)
    cg.saveGState()
    path.addClip()
    cg.setFillColor(NSColor(red: 1.0, green: 0.545, blue: 0.929, alpha: 0.40).cgColor)
    cg.fillEllipse(in: CGRect(x: s * 0.58, y: s * 0.58, width: s * 0.42, height: s * 0.42))
    cg.setFillColor(NSColor(red: 0.490, green: 0.902, blue: 1.0, alpha: 0.30).cgColor)
    cg.fillEllipse(in: CGRect(x: s * 0.02, y: s * 0.02, width: s * 0.38, height: s * 0.38))
    cg.restoreGState()

    NSColor.white.withAlphaComponent(0.42).setStroke()
    path.lineWidth = max(1, s * 0.016)
    path.stroke()

    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.07).cgColor)
    cg.setLineWidth(max(0.75, s * 0.008))
    cg.move(to: CGPoint(x: s * 0.20, y: s * 0.50))
    cg.addLine(to: CGPoint(x: s * 0.80, y: s * 0.50))
    cg.strokePath()

    // Soft-attack Trackpad Inertia curve (Gliss signature)
    let curve = CGMutablePath()
    let startX = s * 0.20
    let endX = s * 0.80
    let baseY = s * 0.27
    let topY = s * 0.73
    let k: Double = 5.2
    let a: Double = 24.0
    let f: (Double) -> Double = { x in (1.0 - exp(-k * x)) / k - (1.0 - exp(-a * x)) / a }
    let maxVal = f(1.0)
    for i in 0...60 {
        let u = Double(i) / 60.0
        let eased = CGFloat(f(u) / maxVal)
        let x = startX + (endX - startX) * CGFloat(u)
        let y = baseY + (topY - baseY) * eased
        if i == 0 { curve.move(to: CGPoint(x: x, y: y)) }
        else { curve.addLine(to: CGPoint(x: x, y: y)) }
    }

    cg.setStrokeColor(NSColor.white.withAlphaComponent(0.35).cgColor)
    cg.setLineWidth(max(2.0, s * 0.12))
    cg.setLineCap(.round)
    cg.addPath(curve)
    cg.strokePath()

    cg.setStrokeColor(NSColor.white.cgColor)
    cg.setLineWidth(max(1.5, s * 0.06))
    cg.setLineCap(.round)
    cg.addPath(curve)
    cg.strokePath()

    let dotU = 0.34
    let dotX = startX + (endX - startX) * CGFloat(dotU)
    let dotY = baseY + (topY - baseY) * CGFloat(f(dotU) / maxVal)
    let r = max(1.8, s * 0.065)
    cg.setFillColor(NSColor(red: 1.0, green: 0.776, blue: 0.420, alpha: 1.0).cgColor)
    cg.fillEllipse(in: CGRect(x: dotX - r, y: dotY - r, width: r * 2, height: r * 2))

    NSGraphicsContext.restoreGraphicsState()
    if let data = rep.representation(using: .png, properties: [:]) {
        try? data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
    }
}
SWIFT

iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>Gliss</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.Gliss</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Gliss</string>
    <key>CFBundleDisplayName</key>
    <string>Gliss</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.0</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

echo "==> Ad-hoc code signing $BUNDLE_DIR..."
codesign --force --deep --sign - "$BUNDLE_DIR"

echo "==> Done! Bundle ready at: $BUNDLE_DIR"
