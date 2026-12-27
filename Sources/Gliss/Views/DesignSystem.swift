import SwiftUI
import AppKit

// MARK: - Plus Jakarta Sans Typography Helper

enum JakartaFont {
    static func regular(_ size: CGFloat) -> Font { .custom("PlusJakartaSans-Regular", size: size) }
    static func medium(_ size: CGFloat) -> Font { .custom("PlusJakartaSans-Medium", size: size) }
    static func semibold(_ size: CGFloat) -> Font { .custom("PlusJakartaSans-SemiBold", size: size) }
    static func bold(_ size: CGFloat) -> Font { .custom("PlusJakartaSans-Bold", size: size) }
    static func extrabold(_ size: CGFloat) -> Font { .custom("PlusJakartaSans-ExtraBold", size: size) }
}

// MARK: - Native macOS Liquid Glass Vibrancy View

struct GlassVisualEffect: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var isDark: Bool = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = true
        view.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
        nsView.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
    }
}

// MARK: - Adaptive Kin Liquid Glass Palette (White & Dark Modes)

struct LiquidGlassPalette {
    let isDark: Bool

    // Atmospheric backdrop tints over NSVisualEffectView
    var canvasTint: Color {
        isDark
            ? Color(red: 0.043, green: 0.051, blue: 0.075).opacity(0.76)   // #0B0D13 smoked glass
            : Color(red: 0.961, green: 0.969, blue: 0.984).opacity(0.76)   // #F5F7FB porcelain glass
    }

    var railTint: Color {
        isDark
            ? Color(red: 0.055, green: 0.067, blue: 0.094).opacity(0.62)
            : Color.white.opacity(0.45)
    }

    // Liquid Glass card fill & inner recessed well
    var cardFill: Color {
        isDark ? Color.white.opacity(0.065) : Color.white.opacity(0.70)
    }

    var cardFillElevated: Color {
        isDark ? Color.white.opacity(0.11) : Color.white.opacity(0.90)
    }

    var wellFill: Color {
        isDark ? Color.black.opacity(0.28) : Color(red: 0.933, green: 0.945, blue: 0.969).opacity(0.82)
    }

    // Refractive specular glass rim (bright top-left catchlight -> subtle bottom-right edge)
    var specularRim: LinearGradient {
        if isDark {
            return LinearGradient(
                colors: [Color.white.opacity(0.26), Color.white.opacity(0.06), Color.white.opacity(0.14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color.white.opacity(0.98), Color.white.opacity(0.45), Color.black.opacity(0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var hairline: Color {
        isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.065)
    }

    var shadowColor: Color {
        isDark ? Color.black.opacity(0.42) : Color(red: 0.14, green: 0.22, blue: 0.36).opacity(0.08)
    }

    // Typography inks
    var ink: Color {
        isDark ? Color(red: 0.957, green: 0.965, blue: 0.984) : Color(red: 0.075, green: 0.094, blue: 0.133) // #131822
    }

    var muted: Color {
        isDark ? Color(red: 0.612, green: 0.643, blue: 0.706) : Color(red: 0.396, green: 0.431, blue: 0.494) // #656E7E
    }

    var faint: Color {
        isDark ? Color(red: 0.424, green: 0.459, blue: 0.525) : Color(red: 0.584, green: 0.616, blue: 0.675) // #959DAC
    }

    // Kin Signature Accents: Calm Glacial Blue + Warm Sunlit Amber + Clean Emerald
    var accent: Color {
        isDark ? Color(red: 0.310, green: 0.596, blue: 1.000) : Color(red: 0.169, green: 0.490, blue: 0.984) // #2B7DFB
    }

    var accentSoft: Color {
        accent.opacity(isDark ? 0.20 : 0.12)
    }

    var warmAmber: Color {
        isDark ? Color(red: 0.969, green: 0.682, blue: 0.322) : Color(red: 0.945, green: 0.616, blue: 0.220) // #F19D38
    }

    var warmAmberSoft: Color {
        warmAmber.opacity(isDark ? 0.22 : 0.18)
    }

    var emerald: Color {
        isDark ? Color(red: 0.204, green: 0.827, blue: 0.569) : Color(red: 0.114, green: 0.718, blue: 0.471)
    }

    var danger: Color {
        isDark ? Color(red: 1.000, green: 0.396, blue: 0.431) : Color(red: 0.902, green: 0.267, blue: 0.329)
    }

    // Kin Warm-Amber -> Glacial-Blue Iridescent Hero Aura (exact signature of Kin & Health Karma!)
    var heroAuraGradient: LinearGradient {
        if isDark {
            return LinearGradient(
                colors: [
                    Color(red: 0.86, green: 0.54, blue: 0.18).opacity(0.26),
                    Color(red: 0.18, green: 0.36, blue: 0.68).opacity(0.24),
                    Color.white.opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color(red: 0.996, green: 0.875, blue: 0.682).opacity(0.72), // warm Kin sunlit amber
                    Color(red: 0.955, green: 0.968, blue: 0.995).opacity(0.84), // porcelain glass center
                    Color(red: 0.765, green: 0.882, blue: 1.000).opacity(0.76)  // cool glacial ice blue
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var primaryPillGradient: LinearGradient {
        LinearGradient(
            colors: [accent, isDark ? Color(red: 0.20, green: 0.46, blue: 0.94) : Color(red: 0.11, green: 0.39, blue: 0.92)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var sliderTrackGradient: LinearGradient {
        LinearGradient(
            colors: [warmAmber, accent],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static func forScheme(_ scheme: ColorScheme) -> LiquidGlassPalette {
        LiquidGlassPalette(isDark: scheme == .dark)
    }
}

enum LSTheme {
    static let springSnappy = Animation.spring(response: 0.28, dampingFraction: 0.82)
    static let springGlide = Animation.spring(response: 0.40, dampingFraction: 0.86)
}

// MARK: - Refractive Liquid Glass Card Modifier

struct LiquidGlassSurface: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var radius: CGFloat = 22
    var elevated: Bool = false

    func body(content: Content) -> some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(elevated ? p.cardFillElevated : p.cardFill)
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(p.specularRim, lineWidth: 1.1)
            )
            .shadow(color: p.shadowColor, radius: 18, x: 0, y: 8)
    }
}

extension View {
    func liquidGlassCard(radius: CGFloat = 22, elevated: Bool = false) -> some View {
        modifier(LiquidGlassSurface(radius: radius, elevated: elevated))
    }
}

// MARK: - Kin Style Liquid Glass Button Styles

struct LSTactileButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    var prominent: Bool = false
    var warmCTA: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        configuration.label
            .font(JakartaFont.semibold(12.5))
            .foregroundColor(prominent || warmCTA ? .white : p.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 8.5)
            .background {
                if warmCTA {
                    Capsule().fill(p.warmAmber)
                } else if prominent {
                    Capsule().fill(p.primaryPillGradient)
                } else {
                    ZStack {
                        Capsule().fill(.ultraThinMaterial)
                        Capsule().fill(p.cardFillElevated)
                    }
                }
            }
            .overlay(
                Capsule()
                    .strokeBorder(
                        (prominent || warmCTA)
                            ? Color.white.opacity(0.32)
                            : (p.isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.9)),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: prominent ? p.accent.opacity(0.28) : (warmCTA ? p.warmAmber.opacity(0.28) : p.shadowColor),
                radius: prominent || warmCTA ? 10 : 6,
                x: 0,
                y: 4
            )
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct LSGhostButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        configuration.label
            .font(JakartaFont.medium(12))
            .foregroundColor(hovered ? p.ink : p.muted)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(hovered ? p.cardFillElevated : Color.clear)
            )
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .animation(.easeOut(duration: 0.14), value: hovered)
            .onHover { hovered = $0 }
    }
}

// MARK: - Glass Section Container

struct InstrumentModule<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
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
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 10) {
            if title != nil || telemetryTag != nil {
                HStack(alignment: .firstTextBaseline) {
                    if let title {
                        Text(title)
                            .font(JakartaFont.semibold(13.5))
                            .tracking(-0.2)
                            .foregroundColor(p.ink)
                    }
                    Spacer()
                    if let telemetryTag {
                        Text(telemetryTag)
                            .font(JakartaFont.semibold(10.5))
                            .foregroundColor(p.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(p.accentSoft))
                            .overlay(Capsule().strokeBorder(p.accent.opacity(0.22), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 4)
            }

            VStack(alignment: .leading, spacing: 14) {
                content()
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .liquidGlassCard(radius: 22)

            if let caption {
                Text(caption)
                    .font(JakartaFont.regular(11.5))
                    .foregroundColor(p.muted)
                    .lineSpacing(2)
                    .padding(.horizontal, 6)
            }
        }
    }
}

// MARK: - Hairline Divider

struct LSHairline: View {
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        Rectangle()
            .fill(LiquidGlassPalette.forScheme(colorScheme).hairline)
            .frame(height: 1)
    }
}

// MARK: - Clean Liquid Glass Toggle Switch

struct InstrumentToggleRow: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool
    var disabled: Bool = false

    @State private var hovered = false

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 2.5) {
                Text(title)
                    .font(JakartaFont.semibold(13.5))
                    .foregroundColor(disabled ? p.faint : p.ink)
                if let detail {
                    Text(detail)
                        .font(JakartaFont.regular(11.5))
                        .foregroundColor(p.muted)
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
                        .fill(isOn ? AnyShapeStyle(p.primaryPillGradient) : AnyShapeStyle(p.wellFill))
                        .frame(width: 44, height: 24)
                        .overlay(
                            Capsule()
                                .strokeBorder(
                                    isOn ? Color.white.opacity(0.35) : (hovered ? p.accent.opacity(0.4) : p.hairline),
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: isOn ? p.accent.opacity(0.30) : .clear, radius: 7, x: 0, y: 2)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 18, height: 18)
                        .padding(3)
                        .shadow(color: Color.black.opacity(0.18), radius: 3, x: 0, y: 1)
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

// MARK: - Calibrated Liquid Glass Slider (Warm Amber -> Kin Sky Blue)

struct CalibratedSliderRow: View {
    @Environment(\.colorScheme) private var colorScheme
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
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(JakartaFont.semibold(13))
                    .foregroundColor(disabled ? p.faint : p.ink)
                Spacer()
                HStack(spacing: 3) {
                    Text(String(format: format, value))
                        .font(JakartaFont.bold(12.5))
                        .monospacedDigit()
                        .foregroundColor(isDragging ? p.accent : p.ink)
                    if !unit.isEmpty {
                        Text(unit)
                            .font(JakartaFont.medium(11))
                            .foregroundColor(p.muted)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 3.5)
                .background(p.wellFill)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(isDragging ? p.accent.opacity(0.55) : p.hairline, lineWidth: 1)
                )
            }

            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let thumbX = CGFloat(normalized) * width

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(p.wellFill)
                        .frame(height: 6)
                        .overlay(Capsule().strokeBorder(p.hairline, lineWidth: 0.8))

                    Capsule()
                        .fill(p.sliderTrackGradient)
                        .frame(width: max(8, thumbX), height: 6)

                    // Liquid Glass Refractive Knob
                    Circle()
                        .fill(Color.white)
                        .frame(width: isDragging ? 20 : (isHovered ? 19 : 17), height: isDragging ? 20 : (isHovered ? 19 : 17))
                        .overlay(
                            Circle()
                                .strokeBorder(isDragging ? p.accent : Color.black.opacity(0.08), lineWidth: isDragging ? 2 : 1)
                        )
                        .shadow(color: p.accent.opacity(isDragging ? 0.35 : 0.18), radius: isDragging ? 8 : 4, x: 0, y: 2)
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
                        .font(JakartaFont.medium(10.5))
                        .foregroundColor(p.faint)
                    Spacer()
                    Text(maxLabel ?? "")
                        .font(JakartaFont.medium(10.5))
                        .foregroundColor(p.faint)
                }
            }
        }
        .opacity(disabled ? 0.45 : 1.0)
    }
}

// MARK: - Liquid Glass Segmented Capsule

struct LSSegmentedControl<T: Hashable & Identifiable>: View {
    @Environment(\.colorScheme) private var colorScheme
    let items: [T]
    @Binding var selection: T
    let title: (T) -> String
    @Namespace private var pillNS

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        HStack(spacing: 4) {
            ForEach(items) { item in
                let active = (selection == item)
                Button {
                    withAnimation(LSTheme.springSnappy) {
                        selection = item
                    }
                } label: {
                    Text(title(item))
                        .font(active ? JakartaFont.semibold(12.5) : JakartaFont.medium(12.5))
                        .foregroundColor(active ? p.ink : p.muted)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7.5)
                        .background {
                            if active {
                                Capsule()
                                    .fill(p.cardFillElevated)
                                    .overlay(Capsule().strokeBorder(p.specularRim, lineWidth: 1))
                                    .shadow(color: p.shadowColor, radius: 6, x: 0, y: 2)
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
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(p.wellFill)
            }
        )
        .overlay(Capsule().strokeBorder(p.specularRim, lineWidth: 1))
    }
}

// MARK: - Kin Style Warm-Amber to Glacial-Blue Hero Bento Card

struct LSPageHeader: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let subtitle: String
    var metricLabel: String? = nil
    var metricValue: String? = nil

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(p.heroAuraGradient)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(p.specularRim, lineWidth: 1.2)
                )

            HStack(alignment: .center, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(JakartaFont.bold(26))
                        .tracking(-0.7)
                        .foregroundColor(p.ink)
                    Text(subtitle)
                        .font(JakartaFont.regular(13))
                        .foregroundColor(p.muted)
                }
                Spacer()
                if let metricLabel, let metricValue {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(metricLabel)
                            .font(JakartaFont.semibold(10))
                            .tracking(0.6)
                            .foregroundColor(p.muted)
                        Text(metricValue)
                            .font(JakartaFont.bold(17))
                            .monospacedDigit()
                            .foregroundColor(p.ink)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(.ultraThinMaterial)
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(p.cardFillElevated)
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(p.specularRim, lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 20)
        }
        .shadow(color: p.shadowColor, radius: 20, x: 0, y: 10)
    }
}

// MARK: - Minimal Liquid Glass Icon Badge (Calm Monochrome / Accent Tint)

struct GlassIconBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let systemName: String
    var highlighted: Bool = false
    var warm: Bool = false
    var emerald: Bool = false
    var size: CGFloat = 32

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        let tint: Color = emerald ? p.emerald : (warm ? p.warmAmber : (highlighted ? p.accent : p.muted))
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                .fill(highlighted || warm || emerald ? tint.opacity(p.isDark ? 0.22 : 0.14) : p.wellFill)
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                        .strokeBorder(highlighted || warm || emerald ? tint.opacity(0.28) : p.hairline, lineWidth: 1)
                )

            Image(systemName: systemName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundColor(tint)
        }
    }
}
