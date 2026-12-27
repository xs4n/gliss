import SwiftUI

struct MainSettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var showDevicePicker = false
    @State private var showAppPicker = false
    @Namespace private var navNS

    var body: some View {
        ZStack {
            // Real macOS behind-window frosted glass vibrancy
            GlassVisualEffect(material: .underWindowBackground, blendingMode: .behindWindow)
                .ignoresSafeArea()

            // Soft pastel lavender-pink-cyan ambient glass tint (reference backdrop)
            ZStack {
                LSTheme.groundTint
                Circle()
                    .fill(LSTheme.violetStart.opacity(0.16))
                    .frame(width: 420, height: 420)
                    .blur(radius: 90)
                    .offset(x: 240, y: -220)
                Circle()
                    .fill(LSTheme.pinkStart.opacity(0.14))
                    .frame(width: 340, height: 340)
                    .blur(radius: 85)
                    .offset(x: -240, y: 240)
                Circle()
                    .fill(LSTheme.cyanStart.opacity(0.12))
                    .frame(width: 280, height: 280)
                    .blur(radius: 75)
                    .offset(x: 280, y: 260)
            }
            .ignoresSafeArea()

            HStack(spacing: 0) {
                // MARK: - Frosted Glass Sidebar Rail
                VStack(alignment: .leading, spacing: 8) {
                    // Brand Identity with custom 3D Gliss Logo
                    HStack(spacing: 11) {
                        if let logoURL = Bundle.main.url(forResource: "BrandLogo", withExtension: "png"),
                           let nsImg = NSImage(contentsOf: logoURL) {
                            Image(nsImage: nsImg)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 40, height: 40)
                                .shadow(color: LSTheme.violetEnd.opacity(0.30), radius: 8, x: 0, y: 4)
                        } else {
                            ColoredSquircleIcon(systemName: "waveform.path", tone: .violet, size: 38)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text("Gliss")
                                .font(.system(size: 16.5, weight: .bold, design: .rounded))
                                .tracking(-0.3)
                                .foregroundColor(LSTheme.ink)
                            Text("Trackpad Flywheel")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                .foregroundColor(LSTheme.muted)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 40)
                    .padding(.bottom, 14)

                    // Navigation Tabs with Colorful Squircle Icons
                    VStack(spacing: 6) {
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

                    // Frosted Status Pill Card in Bottom-Left
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill((state.engineRunning ? LSTheme.signalGreen : LSTheme.warning).opacity(0.18))
                                .frame(width: 24, height: 24)
                            Circle()
                                .fill(state.engineRunning ? LSTheme.signalGreen : LSTheme.warning)
                                .frame(width: 9, height: 9)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.engineRunning ? "Engine active" : "Needs permission")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundColor(LSTheme.ink)
                            Text(state.config.general.ignoreTrackpadCompletely ? "Trackpad safe" : "All pointers")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(LSTheme.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.76))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.92), lineWidth: 1)
                            )
                            .shadow(color: LSTheme.shadowViolet, radius: 8, x: 0, y: 3)
                    )
                    .padding(.horizontal, 12)
                    .padding(.bottom, 14)
                }
                .frame(width: 224)
                .background(
                    ZStack {
                        GlassVisualEffect(material: .sidebar, blendingMode: .behindWindow)
                        LSTheme.railTint
                    }
                    .ignoresSafeArea()
                )

                Rectangle()
                    .fill(Color.white.opacity(0.65))
                    .frame(width: 1)

                // MARK: - Main Airy Glass Workspace Stage
                VStack(spacing: 0) {
                    if state.selectedTab != .general {
                        scopeHeaderBar
                    }

                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 18) {
                            AccessibilityBanner()

                            if let banner = state.statusBannerMessage {
                                HStack(spacing: 10) {
                                    ColoredSquircleIcon(systemName: "checkmark", tone: .mint, size: 22)
                                    Text(banner)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(LSTheme.ink)
                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color.white.opacity(0.86))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(LSTheme.mintEnd.opacity(0.45), lineWidth: 1.2)
                                        )
                                        .shadow(color: LSTheme.shadowViolet, radius: 10, x: 0, y: 4)
                                )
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
                                insertion: .opacity.combined(with: .offset(y: 8)),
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
        .preferredColorScheme(.light)
        .sheet(isPresented: $showDevicePicker) {
            DevicePickerSheet()
                .environmentObject(state)
        }
        .sheet(isPresented: $showAppPicker) {
            AppPickerSheet()
                .environmentObject(state)
        }
    }

    // MARK: - Floating Glass Scope Header Bar

    private var scopeHeaderBar: some View {
        HStack(spacing: 10) {
            Text("Configure")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(LSTheme.muted)

            ScopePillButton(
                icon: state.selectedDevice?.category.symbolName ?? "computermouse",
                label: state.selectedDevice?.productName ?? "All Devices",
                isCustomized: state.selectedDevice != nil
            ) {
                showDevicePicker = true
            }

            Text("in")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(LSTheme.faint)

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
    let icon: String
    let label: String
    let isCustomized: Bool
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(isCustomized ? LSTheme.pinkEnd : LSTheme.accent)
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(LSTheme.ink)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(LSTheme.faint)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6.5)
            .background(
                Capsule()
                    .fill(hovered ? Color.white : Color.white.opacity(0.80))
            )
            .overlay(
                Capsule()
                    .strokeBorder(isCustomized ? LSTheme.pinkEnd.opacity(0.55) : Color.white, lineWidth: 1.2)
            )
            .shadow(color: LSTheme.shadowViolet, radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

private struct NavRailItem: View {
    let tab: SettingsTab
    let isSelected: Bool
    let liveIndicator: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    @State private var hovered = false

    private var iconTone: IconTileTone {
        switch tab {
        case .scrolling: return .pink
        case .pointer:   return .amber
        case .buttons:   return .cyan
        case .general:   return .violet
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                ColoredSquircleIcon(systemName: tab.iconName, tone: iconTone, size: 28)
                    .opacity(isSelected || hovered ? 1.0 : 0.85)

                Text(tab.title)
                    .font(.system(size: 13.5, weight: isSelected ? .bold : .medium, design: .rounded))
                    .foregroundColor(isSelected ? LSTheme.ink : (hovered ? LSTheme.ink.opacity(0.88) : LSTheme.muted))
                    .offset(x: hovered && !isSelected ? 2 : 0)
                    .animation(.easeOut(duration: 0.14), value: hovered)

                Spacer()

                if liveIndicator {
                    Circle()
                        .fill(LSTheme.pinkEnd)
                        .frame(width: 6.5, height: 6.5)
                        .shadow(color: LSTheme.pinkEnd.opacity(0.55), radius: 4)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.92))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white, lineWidth: 1.2)
                        )
                        .shadow(color: LSTheme.shadowViolet, radius: 10, x: 0, y: 4)
                        .matchedGeometryEffect(id: "navSurface", in: namespace)
                } else if hovered {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.48))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}
