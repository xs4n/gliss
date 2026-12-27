import SwiftUI
import AppKit

// MARK: - Real macOS Frosted Glass (NSVisualEffectView)

struct GlassVisualEffect: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}

// MARK: - Reference Palette Tokens (Frosted Lavender Glass · Violet · Pink · Amber · Cyan)

enum LSTheme {
    // Airy frosted lavender-white canvas tints (layered over NSVisualEffectView)
    static let groundTint = Color(red: 0.961, green: 0.949, blue: 1.000).opacity(0.76)   // #F5F2FF glass
    static let railTint = Color(red: 0.945, green: 0.929, blue: 0.996).opacity(0.62)     // #F1EDFE glass
    static let surface = Color.white.opacity(0.78)
    static let surfaceHover = Color.white.opacity(0.92)
    static let well = Color(red: 0.941, green: 0.929, blue: 0.992).opacity(0.85)         // #F0EDFD

    // Typography inks (high-contrast deep indigo on light glass)
    static let ink = Color(red: 0.129, green: 0.114, blue: 0.247)                        // #211D3F
    static let muted = Color(red: 0.455, green: 0.439, blue: 0.569)                      // #747091
    static let faint = Color(red: 0.600, green: 0.584, blue: 0.706)                      // #9995B4

    // Glass specular borders & shadows
    static let line = Color(red: 0.486, green: 0.361, blue: 1.000).opacity(0.11)
    static let lineStrong = Color(red: 0.486, green: 0.361, blue: 1.000).opacity(0.24)
    static let glassBorder = Color.white.opacity(0.88)
    static let shadowViolet = Color(red: 0.44, green: 0.31, blue: 0.92).opacity(0.12)

    // Reference Hero Violet & Vibrant Accent Gradients
    static let violetStart = Color(red: 0.608, green: 0.478, blue: 1.000)                // #9B7AFF
    static let violetEnd = Color(red: 0.431, green: 0.294, blue: 0.969)                  // #6E4BF7
    static let accent = Color(red: 0.486, green: 0.361, blue: 1.000)                     // #7C5CFF
    static let accentSoft = Color(red: 0.486, green: 0.361, blue: 1.000).opacity(0.12)

    static let pinkStart = Color(red: 1.000, green: 0.545, blue: 0.929)                  // #FF8BED
    static let pinkEnd = Color(red: 0.925, green: 0.298, blue: 0.851)                    // #EC4CD9

    static let amberStart = Color(red: 1.000, green: 0.776, blue: 0.420)                 // #FFC66B
    static let amberEnd = Color(red: 1.000, green: 0.588, blue: 0.212)                   // #FF9636

    static let cyanStart = Color(red: 0.490, green: 0.902, blue: 1.000)                  // #7DE6FF
    static let cyanEnd = Color(red: 0.220, green: 0.761, blue: 0.961)                    // #38C2F5

    static let mintStart = Color(red: 0.439, green: 0.922, blue: 0.835)                  // #70EBD5
    static let mintEnd = Color(red: 0.180, green: 0.831, blue: 0.710)                    // #2ED4B5

    static let signalGreen = Color(red: 0.165, green: 0.769, blue: 0.557)                // #2AC48E
    static let warning = Color(red: 0.980, green: 0.600, blue: 0.200)                    // #FA9933
    static let danger = Color(red: 0.937, green: 0.306, blue: 0.424)                     // #EF4E6C

    // Reusable Gradients matching the reference image
    static let heroVioletGradient = LinearGradient(
        colors: [violetStart, violetEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let pinkPillGradient = LinearGradient(
        colors: [pinkStart, pinkEnd],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let amberPillGradient = LinearGradient(
        colors: [amberStart, amberEnd],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cyanGradient = LinearGradient(
        colors: [cyanStart, cyanEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let mintGradient = LinearGradient(
        colors: [mintStart, mintEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Signature Pink -> Violet -> Cyan gradient slider track from the reference UI
    static let spectrumTrackGradient = LinearGradient(
        colors: [pinkEnd, violetStart, cyanEnd],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let springSnappy = Animation.spring(response: 0.28, dampingFraction: 0.80)
    static let springGlide = Animation.spring(response: 0.42, dampingFraction: 0.84)
}

// MARK: - Colorful Reference Squircle Icon Tile (Picture / Video / File Style)

enum IconTileTone {
    case pink, amber, cyan, mint, violet

    var gradient: LinearGradient {
        switch self {
        case .pink:   return LinearGradient(colors: [LSTheme.pinkStart, LSTheme.pinkEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .amber:  return LinearGradient(colors: [LSTheme.amberStart, LSTheme.amberEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .cyan:   return LinearGradient(colors: [LSTheme.cyanStart, LSTheme.cyanEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .mint:   return LinearGradient(colors: [LSTheme.mintStart, LSTheme.mintEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .violet: return LinearGradient(colors: [LSTheme.violetStart, LSTheme.violetEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    var glowColor: Color {
        switch self {
        case .pink:   return LSTheme.pinkEnd
        case .amber:  return LSTheme.amberEnd
        case .cyan:   return LSTheme.cyanEnd
        case .mint:   return LSTheme.mintEnd
        case .violet: return LSTheme.violetEnd
        }
    }
}

struct ColoredSquircleIcon: View {
    let systemName: String
    let tone: IconTileTone
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(tone.gradient)
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                )
                .shadow(color: tone.glowColor.opacity(0.32), radius: 7, x: 0, y: 4)

            Image(systemName: systemName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundColor(.white)
        }
    }
}

// MARK: - Tactile Glass & Gradient Button Styles

struct LSTactileButtonStyle: ButtonStyle {
    var prominent: Bool = false
    var warmCTA: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundColor(prominent || warmCTA ? .white : LSTheme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 8.5)
            .background {
                if warmCTA {
                    Capsule().fill(LSTheme.amberPillGradient)
                } else if prominent {
                    Capsule().fill(LSTheme.pinkPillGradient)
                } else {
                    Capsule().fill(Color.white.opacity(0.84))
                }
            }
            .overlay(
                Capsule()
                    .strokeBorder(
                        (prominent || warmCTA) ? Color.white.opacity(0.42) : LSTheme.lineStrong,
                        lineWidth: 1
                    )
            )
            .shadow(
                color: warmCTA
                    ? LSTheme.amberEnd.opacity(0.32)
                    : (prominent ? LSTheme.pinkEnd.opacity(0.32) : LSTheme.shadowViolet),
                radius: prominent || warmCTA ? 10 : 6,
                x: 0,
                y: 4
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct LSGhostButtonStyle: ButtonStyle {
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(hovered ? LSTheme.accent : LSTheme.muted)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(hovered ? Color.white.opacity(0.75) : Color.clear)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.14), value: hovered)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
            .onHover { hovered = $0 }
    }
}

// MARK: - Frosted Glass Card Container (Reference Soft White Glass Panel)

struct InstrumentModule<Content: View>: View {
    let title: String?
    let caption: String?
    let telemetryTag: String?
    @ViewBuilder let content: () -> Content

    init(
        _ title: String? = nil,
        caption: String? = nil,
        telemetryTag: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.caption = caption
        self.telemetryTag = telemetryTag
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if title != nil || telemetryTag != nil {
                HStack(alignment: .firstTextBaseline) {
                    if let title {
                        Text(title)
                            .font(.system(size: 14, weight: .bold))
                            .tracking(-0.2)
                            .foregroundColor(LSTheme.ink)
                    }
                    Spacer()
                    if let telemetryTag {
                        Text(telemetryTag)
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(LSTheme.pinkPillGradient))
                            .shadow(color: LSTheme.pinkEnd.opacity(0.28), radius: 5, x: 0, y: 2)
                    }
                }
                .padding(.horizontal, 4)
            }

            VStack(alignment: .leading, spacing: 14) {
                content()
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(LSTheme.surface)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(.ultraThinMaterial)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), LSTheme.accent.opacity(0.14)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
            )
            .shadow(color: LSTheme.shadowViolet, radius: 18, x: 0, y: 8)

            if let caption {
                Text(caption)
                    .font(.system(size: 11.5))
                    .foregroundColor(LSTheme.muted)
                    .lineSpacing(2)
                    .padding(.horizontal, 6)
            }
        }
    }
}

// MARK: - Soft Lavender Hairline Divider

struct LSHairline: View {
    var body: some View {
        Rectangle()
            .fill(LSTheme.line)
            .frame(height: 1)
    }
}

// MARK: - Frosted Violet-Pink Toggle Switch

struct InstrumentToggleRow: View {
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool
    var disabled: Bool = false

    @State private var hovered = false

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 2.5) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(disabled ? LSTheme.faint : LSTheme.ink)
                if let detail {
                    Text(detail)
                        .font(.system(size: 11.5))
                        .foregroundColor(LSTheme.muted)
                        .lineSpacing(1.5)
                }
            }
            Spacer()

            Button {
                guard !disabled else { return }
                withAnimation(LSTheme.springSnappy) {
                    isOn.toggle()
                }
            } label: {
                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn ? AnyShapeStyle(LSTheme.pinkPillGradient) : AnyShapeStyle(LSTheme.well))
                        .frame(width: 44, height: 24)
                        .overlay(
                            Capsule()
                                .strokeBorder(isOn ? Color.white.opacity(0.45) : (hovered ? LSTheme.lineStrong : LSTheme.line), lineWidth: 1)
                        )
                        .shadow(color: isOn ? LSTheme.pinkEnd.opacity(0.35) : .clear, radius: 7, x: 0, y: 3)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 18, height: 18)
                        .padding(3)
                        .shadow(color: Color.black.opacity(0.14), radius: 3, x: 0, y: 1.5)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(disabled)
            .onHover { hovered = $0 }
        }
        .opacity(disabled ? 0.5 : 1.0)
    }
}

// MARK: - Reference Spectrum Gradient Slider (Pink -> Violet -> Cyan + Crisp White Ringed Knob)

struct CalibratedSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var unit: String = ""
    var format: String = "%.2f"
    var minLabel: String? = nil
    var maxLabel: String? = nil
    var disabled: Bool = false

    @State private var isDragging = false
    @State private var isHovered = false

    private var normalized: Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return max(0, min(1, (value - range.lowerBound) / span))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(disabled ? LSTheme.faint : LSTheme.ink)
                Spacer()
                HStack(spacing: 3) {
                    Text(String(format: format, value))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(isDragging ? LSTheme.violetEnd : LSTheme.ink)
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(LSTheme.muted)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(LSTheme.well)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(isDragging ? LSTheme.violetStart.opacity(0.6) : LSTheme.line, lineWidth: 1)
                )
            }

            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let thumbX = CGFloat(normalized) * width

                ZStack(alignment: .leading) {
                    // Soft frosted track groove
                    Capsule()
                        .fill(LSTheme.well)
                        .frame(height: 8)
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.75), lineWidth: 1))

                    // Signature Reference Gradient Bar (Pink -> Violet -> Cyan)
                    Capsule()
                        .fill(LSTheme.spectrumTrackGradient)
                        .frame(width: max(8, thumbX), height: 8)
                        .shadow(color: LSTheme.violetStart.opacity(0.28), radius: 6, x: 0, y: 2)

                    // Crisp White Floating Thumb Ringed in Violet-Cyan (Reference Right Screen)
                    Circle()
                        .fill(Color.white)
                        .frame(width: isDragging ? 20 : (isHovered ? 19 : 17), height: isDragging ? 20 : (isHovered ? 19 : 17))
                        .overlay(
                            Circle()
                                .strokeBorder(LSTheme.violetStart, lineWidth: isDragging ? 3 : 2.2)
                        )
                        .shadow(color: LSTheme.violetEnd.opacity(isDragging ? 0.42 : 0.25), radius: isDragging ? 8 : 5, x: 0, y: 2)
                        .position(x: max(9, min(width - 9, thumbX)), y: 11)
                        .animation(.easeOut(duration: 0.12), value: isDragging)
                        .animation(.easeOut(duration: 0.12), value: isHovered)
                }
                .frame(height: 22)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            guard !disabled else { return }
                            isDragging = true
                            let pct = max(0, min(1, Double(drag.location.x / width)))
                            let raw = range.lowerBound + pct * (range.upperBound - range.lowerBound)
                            let snapped = (raw / step).rounded() * step
                            value = max(range.lowerBound, min(range.upperBound, snapped))
                        }
                        .onEnded { _ in
                            isDragging = false
                        }
                )
            }
            .frame(height: 22)
            .onHover { isHovered = $0 }

            if minLabel != nil || maxLabel != nil {
                HStack {
                    Text(minLabel ?? "")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(LSTheme.faint)
                    Spacer()
                    Text(maxLabel ?? "")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(LSTheme.faint)
                }
            }
        }
        .opacity(disabled ? 0.45 : 1.0)
    }
}

// MARK: - Reference White Capsule + Pink-Magenta Active Pill Segmented Control (Storage | Cloudes Style)

struct LSSegmentedControl<T: Hashable & Identifiable>: View {
    let items: [T]
    @Binding var selection: T
    let title: (T) -> String
    @Namespace private var pillNS

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items) { item in
                let active = (selection == item)
                Button {
                    withAnimation(LSTheme.springSnappy) {
                        selection = item
                    }
                } label: {
                    Text(title(item))
                        .font(.system(size: 12.5, weight: active ? .bold : .medium))
                        .foregroundColor(active ? .white : LSTheme.muted)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background {
                            if active {
                                Capsule()
                                    .fill(LSTheme.pinkPillGradient)
                                    .shadow(color: LSTheme.pinkEnd.opacity(0.32), radius: 8, x: 0, y: 3)
                                    .matchedGeometryEffect(id: "activePill", in: pillNS)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.88))
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white, lineWidth: 1.2)
                )
                .shadow(color: LSTheme.shadowViolet, radius: 10, x: 0, y: 4)
        )
    }
}

// MARK: - Reference Violet Hero Header Card (Floating Glass Orbs + Crisp White Title)

struct LSPageHeader: View {
    let title: String
    let subtitle: String
    var metricLabel: String? = nil
    var metricValue: String? = nil

    var body: some View {
        ZStack {
            // Signature Violet-Lavender Hero Gradient Banner
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LSTheme.heroVioletGradient)
                .overlay(
                    ZStack {
                        // Subtle floating translucent glass orbs (matching the reference hero)
                        Circle()
                            .fill(Color.white.opacity(0.16))
                            .frame(width: 110, height: 110)
                            .offset(x: 210, y: -38)
                        Circle()
                            .fill(LSTheme.pinkStart.opacity(0.28))
                            .frame(width: 78, height: 78)
                            .blur(radius: 4)
                            .offset(x: -180, y: 42)
                        Circle()
                            .fill(LSTheme.cyanStart.opacity(0.20))
                            .frame(width: 54, height: 54)
                            .offset(x: 110, y: 44)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1.2)
                )
                .shadow(color: LSTheme.violetEnd.opacity(0.30), radius: 20, x: 0, y: 10)

            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .tracking(-0.5)
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.84))
                }
                Spacer()
                if let metricLabel, let metricValue {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(metricLabel)
                            .font(.system(size: 9.5, weight: .bold, design: .rounded))
                            .foregroundColor(Color.white.opacity(0.75))
                        Text(metricValue)
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.20))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                            )
                    )
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
        }
    }
}
