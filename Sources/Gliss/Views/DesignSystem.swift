import SwiftUI

// MARK: - Awwwards Palette Tokens (Machined Graphite & Signal Orange)

enum LSTheme {
    static let ground = Color(red: 0.051, green: 0.055, blue: 0.067)          // #0D0E11
    static let rail = Color(red: 0.067, green: 0.075, blue: 0.094)            // #111318
    static let surface = Color(red: 0.086, green: 0.094, blue: 0.118)         // #16181E
    static let surfaceHover = Color(red: 0.110, green: 0.122, blue: 0.149)    // #1C1F26
    static let well = Color(red: 0.059, green: 0.067, blue: 0.082)            // #0F1115

    static let ink = Color(red: 0.949, green: 0.941, blue: 0.925)             // #F2F0EC
    static let muted = Color(red: 0.557, green: 0.576, blue: 0.620)           // #8E939E
    static let faint = Color(red: 0.365, green: 0.388, blue: 0.435)           // #5D636F

    static let line = Color.white.opacity(0.085)
    static let lineStrong = Color.white.opacity(0.16)
    static let topHighlight = Color.white.opacity(0.06)

    static let accent = Color(red: 0.941, green: 0.353, blue: 0.157)          // #F05A28
    static let accentSoft = Color(red: 0.941, green: 0.353, blue: 0.157).opacity(0.16)
    static let signalGreen = Color(red: 0.204, green: 0.780, blue: 0.482)     // #34C77B
    static let warning = Color(red: 0.961, green: 0.651, blue: 0.137)         // #F5A623
    static let danger = Color(red: 0.922, green: 0.310, blue: 0.310)          // #EB4F4F

    static let springSnappy = Animation.spring(response: 0.28, dampingFraction: 0.82)
    static let springGlide = Animation.spring(response: 0.42, dampingFraction: 0.86)
}

// MARK: - Tactile Button Styles

struct LSTactileButtonStyle: ButtonStyle {
    var prominent: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .medium))
            .foregroundColor(prominent ? .white : LSTheme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(prominent ? LSTheme.accent : LSTheme.surfaceHover)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(prominent ? Color.white.opacity(0.18) : LSTheme.lineStrong, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct LSGhostButtonStyle: ButtonStyle {
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(hovered ? LSTheme.ink : LSTheme.muted)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(hovered ? LSTheme.surfaceHover : Color.clear)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.14), value: hovered)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
            .onHover { hovered = $0 }
    }
}

// MARK: - Machined Instrument Module Container (Concentric 16pt outer radius)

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
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(-0.15)
                            .foregroundColor(LSTheme.ink)
                    }
                    Spacer()
                    if let telemetryTag {
                        Text(telemetryTag)
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundColor(LSTheme.accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(LSTheme.accentSoft)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                }
                .padding(.horizontal, 2)
            }

            VStack(alignment: .leading, spacing: 14) {
                content()
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LSTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [LSTheme.topHighlight.opacity(2.0), LSTheme.line],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.28), radius: 14, x: 0, y: 6)

            if let caption {
                Text(caption)
                    .font(.system(size: 11.5))
                    .foregroundColor(LSTheme.muted)
                    .lineSpacing(2)
                    .padding(.horizontal, 4)
            }
        }
    }
}

// MARK: - Precision Hairline Divider

struct LSHairline: View {
    var body: some View {
        Rectangle()
            .fill(LSTheme.line)
            .frame(height: 1)
    }
}

// MARK: - Custom Machined Toggle Switch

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
                    .font(.system(size: 13, weight: .medium))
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
                        .fill(isOn ? LSTheme.accent : LSTheme.well)
                        .frame(width: 40, height: 22)
                        .overlay(
                            Capsule()
                                .strokeBorder(isOn ? LSTheme.accent.opacity(0.6) : (hovered ? LSTheme.lineStrong : LSTheme.line), lineWidth: 1)
                        )
                        .shadow(color: isOn ? LSTheme.accent.opacity(0.32) : .clear, radius: 6, x: 0, y: 0)

                    Circle()
                        .fill(isOn ? Color.white : LSTheme.muted)
                        .frame(width: 16, height: 16)
                        .padding(3)
                        .shadow(color: Color.black.opacity(0.35), radius: 2, x: 0, y: 1)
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

// MARK: - Custom Calibrated Slider (Precision Tick Marks + Live Tabular Readout)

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
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(disabled ? LSTheme.faint : LSTheme.ink)
                Spacer()
                HStack(spacing: 3) {
                    Text(String(format: format, value))
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(isDragging ? LSTheme.accent : LSTheme.ink)
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundColor(LSTheme.muted)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(LSTheme.well)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isDragging ? LSTheme.accent.opacity(0.55) : LSTheme.line, lineWidth: 1)
                )
            }

            // Precision Drag Track with Calibrated Millimeter Ticks
            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let thumbX = CGFloat(normalized) * width

                ZStack(alignment: .leading) {
                    // Tick marks underneath
                    HStack(spacing: 0) {
                        ForEach(0..<25, id: \.self) { idx in
                            Rectangle()
                                .fill(idx % 6 == 0 ? LSTheme.lineStrong : LSTheme.line)
                                .frame(width: 1, height: idx % 6 == 0 ? 7 : 4)
                            if idx < 24 { Spacer(minLength: 0) }
                        }
                    }
                    .offset(y: 9)

                    // Base recessed groove
                    Capsule()
                        .fill(LSTheme.well)
                        .frame(height: 5)
                        .overlay(Capsule().strokeBorder(LSTheme.line, lineWidth: 0.75))

                    // Active fill bar
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [LSTheme.accent.opacity(0.75), LSTheme.accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(4, thumbX), height: 5)

                    // Machined Thumb Knob
                    Circle()
                        .fill(Color.white)
                        .frame(width: isDragging ? 17 : (isHovered ? 16 : 14), height: isDragging ? 17 : (isHovered ? 16 : 14))
                        .overlay(
                            Circle()
                                .strokeBorder(LSTheme.accent, lineWidth: isDragging ? 2.5 : 1.5)
                        )
                        .shadow(color: LSTheme.accent.opacity(isDragging ? 0.55 : 0.2), radius: isDragging ? 8 : 3, x: 0, y: 1)
                        .position(x: max(7, min(width - 7, thumbX)), y: 11)
                        .animation(.easeOut(duration: 0.12), value: isDragging)
                        .animation(.easeOut(duration: 0.12), value: isHovered)
                }
                .frame(height: 24)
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
            .frame(height: 24)
            .onHover { isHovered = $0 }

            if minLabel != nil || maxLabel != nil {
                HStack {
                    Text(minLabel ?? "")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(LSTheme.faint)
                    Spacer()
                    Text(maxLabel ?? "")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(LSTheme.faint)
                }
            }
        }
        .opacity(disabled ? 0.45 : 1.0)
    }
}

// MARK: - Sliding Concentric Segmented Pill Control

struct LSSegmentedControl<T: Hashable & Identifiable>: View {
    let items: [T]
    @Binding var selection: T
    let title: (T) -> String
    @Namespace private var pillNS

    var body: some View {
        HStack(spacing: 3) {
            ForEach(items) { item in
                let active = (selection == item)
                Button {
                    withAnimation(LSTheme.springSnappy) {
                        selection = item
                    }
                } label: {
                    Text(title(item))
                        .font(.system(size: 12, weight: active ? .semibold : .medium))
                        .foregroundColor(active ? LSTheme.ink : LSTheme.muted)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background {
                            if active {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(LSTheme.surfaceHover)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(LSTheme.lineStrong, lineWidth: 1)
                                    )
                                    .matchedGeometryEffect(id: "activePill", in: pillNS)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LSTheme.well)
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(LSTheme.line, lineWidth: 1)
                )
        )
    }
}

// MARK: - Page Display Header (Editorial Optical Tracking)

struct LSPageHeader: View {
    let title: String
    let subtitle: String
    var metricLabel: String? = nil
    var metricValue: String? = nil

    var body: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 28, weight: .bold))
                    .tracking(-0.8)
                    .foregroundColor(LSTheme.ink)
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(LSTheme.muted)
            }
            Spacer()
            if let metricLabel, let metricValue {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(metricLabel)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(LSTheme.faint)
                    Text(metricValue)
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(LSTheme.accent)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(LSTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(LSTheme.line, lineWidth: 1)
                )
            }
        }
    }
}
