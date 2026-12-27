import SwiftUI

struct MainSettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var showDevicePicker = false
    @State private var showAppPicker = false
    @Namespace private var navNS

    var body: some View {
        HStack(spacing: 0) {
            // MARK: - Machined Navigation Rail
            VStack(alignment: .leading, spacing: 6) {
                // Brand Identity Mark (top-left corner discipline)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(LSTheme.surface)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(LSTheme.lineStrong, lineWidth: 1)
                                )
                            // Custom wave + wheel glyph
                            Circle()
                                .fill(LSTheme.accent)
                                .frame(width: 9, height: 9)
                                .shadow(color: LSTheme.accent.opacity(0.65), radius: 5)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text("Gliss")
                                .font(.system(size: 15, weight: .bold))
                                .tracking(-0.4)
                                .foregroundColor(LSTheme.ink)
                            Text("TRACKPAD FLYWHEEL")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundColor(LSTheme.faint)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 38)
                .padding(.bottom, 18)

                // Navigation Tabs with sliding matchedGeometryEffect accent bar
                VStack(spacing: 4) {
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
                .padding(.horizontal, 10)

                Spacer()

                // Active Scheme Quick Summary in Bottom-Left Corner
                VStack(alignment: .leading, spacing: 8) {
                    LSHairline()

                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill((state.engineRunning ? LSTheme.signalGreen : LSTheme.warning).opacity(0.24))
                                .frame(width: 14, height: 14)
                            Circle()
                                .fill(state.engineRunning ? LSTheme.signalGreen : LSTheme.warning)
                                .frame(width: 6, height: 6)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(state.engineRunning ? "Engine active" : "Permission required")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundColor(LSTheme.ink)
                            Text(state.config.general.ignoreTrackpadCompletely ? "Mouse only · Trackpad safe" : "All pointers active")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(LSTheme.muted)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
            }
            .frame(width: 214)
            .background(LSTheme.rail)

            Rectangle()
                .fill(LSTheme.line)
                .frame(width: 1)

            // MARK: - Main Workspace Stage
            VStack(spacing: 0) {
                if state.selectedTab != .general {
                    scopeHeaderBar
                    LSHairline()
                }

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 20) {
                        AccessibilityBanner()

                        if let banner = state.statusBannerMessage {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(LSTheme.signalGreen)
                                    .frame(width: 7, height: 7)
                                Text(banner)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(LSTheme.ink)
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(LSTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(LSTheme.signalGreen.opacity(0.35), lineWidth: 1)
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
                            insertion: .opacity.combined(with: .offset(y: 6)),
                            removal: .opacity
                        ))
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, state.selectedTab == .general ? 34 : 22)
                    .padding(.bottom, 32)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LSTheme.ground)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showDevicePicker) {
            DevicePickerSheet()
                .environmentObject(state)
        }
        .sheet(isPresented: $showAppPicker) {
            AppPickerSheet()
                .environmentObject(state)
        }
    }

    // MARK: - Scope Calibration Header (Device + App Selectors)

    private var scopeHeaderBar: some View {
        HStack(spacing: 10) {
            Text("SCOPE")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(LSTheme.faint)

            ScopePillButton(
                icon: state.selectedDevice?.category.symbolName ?? "computermouse",
                label: state.selectedDevice?.productName ?? "All Devices",
                isCustomized: state.selectedDevice != nil
            ) {
                showDevicePicker = true
            }

            Text("in")
                .font(.system(size: 11.5))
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
        .padding(.horizontal, 28)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .background(LSTheme.ground)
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
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(isCustomized ? LSTheme.accent : LSTheme.muted)
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(LSTheme.ink)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundColor(LSTheme.faint)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(hovered ? LSTheme.surfaceHover : LSTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isCustomized ? LSTheme.accent.opacity(0.45) : (hovered ? LSTheme.lineStrong : LSTheme.line), lineWidth: 1)
            )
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

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                // Active Signal Orange Vertical Hairline Pill
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(LSTheme.accent)
                            .frame(width: 3, height: 16)
                            .matchedGeometryEffect(id: "navAccentBar", in: namespace)
                    } else {
                        Color.clear.frame(width: 3, height: 16)
                    }
                }

                Image(systemName: tab.iconName)
                    .font(.system(size: 13.5, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? LSTheme.ink : (hovered ? LSTheme.ink.opacity(0.85) : LSTheme.muted))
                    .frame(width: 18)

                Text(tab.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? LSTheme.ink : (hovered ? LSTheme.ink.opacity(0.9) : LSTheme.muted))
                    .offset(x: hovered && !isSelected ? 2 : 0)
                    .animation(.easeOut(duration: 0.14), value: hovered)

                Spacer()

                if liveIndicator {
                    Circle()
                        .fill(LSTheme.accent)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: LSTheme.accent.opacity(0.6), radius: 3)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LSTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(LSTheme.line, lineWidth: 1)
                        )
                        .matchedGeometryEffect(id: "navSurface", in: namespace)
                } else if hovered {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LSTheme.surface.opacity(0.55))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}
