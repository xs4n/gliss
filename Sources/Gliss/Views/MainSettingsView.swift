import SwiftUI

struct MainSettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var showDevicePicker = false
    @State private var showAppPicker = false
    @Namespace private var navNS
    @Namespace private var modeNS

    private var isDark: Bool {
        state.config.general.appearanceMode == .dark
    }

    private var palette: LiquidGlassPalette {
        LiquidGlassPalette(isDark: isDark)
    }

    var body: some View {
        let p = palette
        ZStack {
            // 1. Native macOS Liquid Glass behind-window blur
            GlassVisualEffect(material: .hudWindow, blendingMode: .behindWindow, isDark: isDark)
                .ignoresSafeArea()

            // 2. Subtle Kin atmospheric warm-amber + glacial-blue aura
            ZStack {
                p.canvasTint
                Circle()
                    .fill(p.warmAmber.opacity(isDark ? 0.14 : 0.18))
                    .frame(width: 440, height: 440)
                    .blur(radius: 110)
                    .offset(x: -180, y: -210)
                Circle()
                    .fill(p.accent.opacity(isDark ? 0.16 : 0.14))
                    .frame(width: 460, height: 460)
                    .blur(radius: 120)
                    .offset(x: 260, y: 210)
            }
            .ignoresSafeArea()

            HStack(spacing: 0) {
                // MARK: - Frosted Liquid Glass Navigation Rail
                VStack(alignment: .leading, spacing: 8) {
                    // Brand Identity
                    HStack(spacing: 11) {
                        if let logoURL = Bundle.main.url(forResource: "BrandLogo", withExtension: "png"),
                           let nsImg = NSImage(contentsOf: logoURL) {
                            Image(nsImage: nsImg)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 36, height: 36)
                                .shadow(color: p.shadowColor, radius: 6, x: 0, y: 3)
                        } else {
                            GlassIconBadge(systemName: "waveform.path", highlighted: true, size: 36)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text("Gliss")
                                .font(JakartaFont.bold(16.5))
                                .tracking(-0.4)
                                .foregroundColor(p.ink)
                            Text("Trackpad Flywheel")
                                .font(JakartaFont.medium(10.5))
                                .foregroundColor(p.muted)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 40)
                    .padding(.bottom, 14)

                    // Navigation Tabs
                    VStack(spacing: 5) {
                        ForEach(SettingsTab.allCases) { tab in
                            NavRailItem(
                                tab: tab,
                                isSelected: state.selectedTab == tab,
                                liveIndicator: tab == .scrolling && state.currentScheme.scrolling.smooth.enabled,
                                namespace: navNS
                            ) {
                                withAnimation(LSTheme.springSnappy) {
                                    state.selectedTab = tab
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 12)

                    Spacer()

                    // Subtle Liquid Glass Support Button (Saweria)
                    Button {
                        if let url = URL(string: "https://saweria.co/evnexe") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(p.warmAmber)
                            Text("Support Gliss")
                                .font(JakartaFont.semibold(12))
                                .foregroundColor(p.ink)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(p.faint)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8.5)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(p.warmAmberSoft.opacity(0.55))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(p.warmAmber.opacity(0.28), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12)

                    // Light ("White") / Dark Liquid Glass Mode Switcher
                    HStack(spacing: 4) {
                        ForEach(AppearanceMode.allCases) { mode in
                            let selected = state.config.general.appearanceMode == mode
                            Button {
                                withAnimation(LSTheme.springSnappy) {
                                    state.updateGeneral { $0.appearanceMode = mode }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: mode.icon)
                                        .font(.system(size: 11, weight: .semibold))
                                    Text(mode == .light ? "White" : "Dark")
                                        .font(selected ? JakartaFont.semibold(11.5) : JakartaFont.medium(11.5))
                                }
                                .foregroundColor(selected ? p.ink : p.muted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6.5)
                                .background {
                                    if selected {
                                        Capsule()
                                            .fill(p.cardFillElevated)
                                            .overlay(Capsule().strokeBorder(p.specularRim, lineWidth: 1))
                                            .shadow(color: p.shadowColor, radius: 5, x: 0, y: 2)
                                            .matchedGeometryEffect(id: "themePill", in: modeNS)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3.5)
                    .background(Capsule().fill(p.wellFill))
                    .overlay(Capsule().strokeBorder(p.hairline, lineWidth: 1))
                    .padding(.horizontal, 12)

                    // Live Engine Status Glass Pill
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill((state.engineRunning ? p.emerald : p.warmAmber).opacity(0.20))
                                .frame(width: 22, height: 22)
                            Circle()
                                .fill(state.engineRunning ? p.emerald : p.warmAmber)
                                .frame(width: 8, height: 8)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.engineRunning ? "Engine active" : "Needs permission")
                                .font(JakartaFont.semibold(11.5))
                                .foregroundColor(p.ink)
                            Text(state.config.general.ignoreTrackpadCompletely ? "Trackpad safe" : "All pointers")
                                .font(JakartaFont.regular(10.5))
                                .foregroundColor(p.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .liquidGlassCard(radius: 15)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 14)
                }
                .frame(width: 226)
                .background(
                    ZStack {
                        GlassVisualEffect(material: .sidebar, blendingMode: .behindWindow, isDark: isDark)
                        p.railTint
                    }
                    .ignoresSafeArea()
                )

                Rectangle()
                    .fill(p.hairline)
                    .frame(width: 1)

                // MARK: - Main Workspace Stage
                VStack(spacing: 0) {
                    if state.selectedTab != .general {
                        scopeHeaderBar(p: p)
                    }

                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 18) {
                            AccessibilityBanner()

                            if let banner = state.statusBannerMessage {
                                HStack(spacing: 10) {
                                    GlassIconBadge(systemName: "checkmark", emerald: true, size: 24)
                                    Text(banner)
                                        .font(JakartaFont.semibold(12.5))
                                        .foregroundColor(p.ink)
                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .liquidGlassCard(radius: 15, elevated: true)
                                .transition(.move(edge: .top).combined(with: .opacity))
                            }

                            Group {
                                switch state.selectedTab {
                                case .scrolling:
                                    ScrollingSettingsView()
                                case .pointer:
                                    PointerSettingsView()
                                case .buttons:
                                    ButtonsSettingsView()
                                case .general:
                                    GeneralSettingsView()
                                }
                            }
                            .id(state.selectedTab)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .offset(y: 6)),
                                removal: .opacity
                            ))
                        }
                        .padding(.horizontal, 26)
                        .padding(.top, state.selectedTab == .general ? 34 : 14)
                        .padding(.bottom, 30)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .preferredColorScheme(isDark ? .dark : .light)
        .animation(LSTheme.springGlide, value: isDark)
        .sheet(isPresented: $showDevicePicker) {
            DevicePickerSheet()
                .environmentObject(state)
                .preferredColorScheme(isDark ? .dark : .light)
        }
        .sheet(isPresented: $showAppPicker) {
            AppPickerSheet()
                .environmentObject(state)
                .preferredColorScheme(isDark ? .dark : .light)
        }
    }

    // MARK: - Floating Liquid Glass Scope Header

    private func scopeHeaderBar(p: LiquidGlassPalette) -> some View {
        HStack(spacing: 10) {
            Text("Scope")
                .font(JakartaFont.medium(12))
                .foregroundColor(p.muted)

            ScopePillButton(
                icon: state.selectedDevice?.category.symbolName ?? "computermouse",
                label: state.selectedDevice?.productName ?? "All Devices",
                isCustomized: state.selectedDevice != nil
            ) {
                showDevicePicker = true
            }

            Text("in")
                .font(JakartaFont.regular(12))
                .foregroundColor(p.faint)

            ScopePillButton(
                icon: "app.dashed",
                label: state.selectedAppName ?? "All Apps",
                isCustomized: state.selectedAppBundleID != nil
            ) {
                showAppPicker = true
            }

            Spacer()

            if state.selectedDevice != nil || state.selectedAppBundleID != nil {
                Button("Reset") {
                    withAnimation(LSTheme.springSnappy) {
                        state.selectDevice(nil)
                        state.selectApp(bundleID: nil, displayName: nil)
                    }
                }
                .buttonStyle(LSGhostButtonStyle())
            }
        }
        .padding(.horizontal, 26)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

private struct ScopePillButton: View {
    @Environment(\.colorScheme) private var colorScheme
    let icon: String
    let label: String
    let isCustomized: Bool
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(isCustomized ? p.accent : p.muted)
                Text(label)
                    .font(JakartaFont.semibold(12))
                    .foregroundColor(p.ink)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(p.faint)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6.5)
            .background(
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    Capsule().fill(hovered ? p.cardFillElevated : p.cardFill)
                }
            )
            .overlay(
                Capsule()
                    .strokeBorder(isCustomized ? p.accent.opacity(0.55) : (p.isDark ? Color.white.opacity(0.16) : Color.white.opacity(0.9)), lineWidth: 1)
            )
            .shadow(color: p.shadowColor, radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

private struct NavRailItem: View {
    @Environment(\.colorScheme) private var colorScheme
    let tab: SettingsTab
    let isSelected: Bool
    let liveIndicator: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        Button(action: action) {
            HStack(spacing: 11) {
                GlassIconBadge(
                    systemName: tab.iconName,
                    highlighted: isSelected,
                    size: 28
                )

                Text(tab.title)
                    .font(isSelected ? JakartaFont.semibold(13.5) : JakartaFont.medium(13.5))
                    .foregroundColor(isSelected ? p.ink : (hovered ? p.ink.opacity(0.85) : p.muted))
                    .offset(x: hovered && !isSelected ? 2 : 0)
                    .animation(.easeOut(duration: 0.14), value: hovered)

                Spacer()

                if liveIndicator {
                    Circle()
                        .fill(p.accent)
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.cardFillElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(p.specularRim, lineWidth: 1.1)
                        )
                        .shadow(color: p.shadowColor, radius: 8, x: 0, y: 3)
                        .matchedGeometryEffect(id: "navSurface", in: namespace)
                } else if hovered {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.cardFill)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}
