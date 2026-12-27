#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Gliss"
BUNDLE_DIR="$PROJECT_DIR/build/${APP_NAME}.app"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$PROJECT_DIR/build/AppIcon.iconset"
SOURCE_LOGO="$PROJECT_DIR/assets/AppIconSource.png"

echo "==> Building $APP_NAME (release)..."
cd "$PROJECT_DIR"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/${APP_NAME}"
echo "==> Packaging app bundle at $BUNDLE_DIR..."
rm -rf "$BUNDLE_DIR" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$ICONSET_DIR"

cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

# Bundle Plus Jakarta Sans font files into Contents/Resources/Fonts
if [ -d "$PROJECT_DIR/assets/Fonts" ]; then
    mkdir -p "$RESOURCES_DIR/Fonts"
    cp "$PROJECT_DIR/assets/Fonts/"*.ttf "$RESOURCES_DIR/Fonts/"
fi

# Build full Retina macOS AppIcon.icns + in-app BrandLogo.png from assets/AppIconSource.png
swift - "$SOURCE_LOGO" "$ICONSET_DIR" "$RESOURCES_DIR/BrandLogo.png" <<'SWIFT'
import AppKit
import CoreGraphics

let srcPath = CommandLine.arguments[1]
let outDir = CommandLine.arguments[2]
let brandLogoDst = CommandLine.arguments[3]

guard let srcImg = NSImage(contentsOfFile: srcPath) else {
    fputs("Missing AppIconSource.png at \(srcPath)\n", stderr)
    exit(1)
}

func renderSquircleIcon(px: Int, includeShadow: Bool) -> Data? {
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

    let inset = includeShadow ? s * 0.09 : s * 0.02
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.225
    let squircle = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

    if includeShadow && px >= 64 {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor(red: 0.25, green: 0.16, blue: 0.65, alpha: 0.30)
        shadow.shadowBlurRadius = s * 0.036
        shadow.shadowOffset = NSSize(width: 0, height: -s * 0.016)
        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        NSColor.white.setFill()
        squircle.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    NSGraphicsContext.saveGraphicsState()
    squircle.addClip()
    srcImg.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()

    // Subtle frosted glass rim highlight
    NSColor.white.withAlphaComponent(0.36).setStroke()
    squircle.lineWidth = max(0.75, s * 0.008)
    squircle.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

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
    if let data = renderSquircleIcon(px: px, includeShadow: true) {
        try? data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
    }
}

if let brandData = renderSquircleIcon(px: 256, includeShadow: false) {
    try? brandData.write(to: URL(fileURLWithPath: brandLogoDst))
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
    <string>1.2.0</string>
    <key>CFBundleVersion</key>
    <string>4</string>
    <key>ATSApplicationFontsPath</key>
    <string>Fonts</string>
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
