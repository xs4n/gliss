import SwiftUI

struct GeneralSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var state: AppState

    var body: some View {
        let p = LiquidGlassPalette.forScheme(colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            LSPageHeader(
                title: "General",
                subtitle: "Appearance, Trackpad protection, config files, and permissions.",
                metricLabel: "VERSION",
                metricValue: "1.2.0"
            )

            // MARK: - Appearance Card (White / Dark Liquid Glass)
            InstrumentModule("Appearance") {
                HStack(spacing: 12) {
                    GlassIconBadge(systemName: state.config.general.appearanceMode.icon, highlighted: state.config.general.appearanceMode == .dark, warm: state.config.general.appearanceMode == .light, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Liquid Glass Theme")
                            .font(JakartaFont.semibold(13.5))
                            .foregroundColor(p.ink)
                        Text("Switch between porcelain White glass and smoked Dark glass.")
                            .font(JakartaFont.regular(11.5))
                            .foregroundColor(p.muted)
                    }
                    Spacer()
                    LSSegmentedControl(
                        items: AppearanceMode.allCases,
                        selection: Binding(
                            get: { state.config.general.appearanceMode },
                            set: { mode in state.updateGeneral { $0.appearanceMode = mode } }
                        ),
                        title: { $0 == .light ? "White" : "Dark" }
                    )
                }
            }

            // MARK: - Application Behavior
            InstrumentModule("Application") {
                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "menubar.rectangle", highlighted: true, size: 30)
                    InstrumentToggleRow(
                        title: "Show in menu bar",
                        detail: "Keep a quick-access mouse icon in the macOS menu bar.",
                        isOn: Binding(
                            get: { state.config.general.showInMenuBar },
                            set: { val in state.updateGeneral { $0.showInMenuBar = val } }
                        )
                    )
                }

                LSHairline()

                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "sunrise", warm: true, size: 30)
                    InstrumentToggleRow(
                        title: "Start at login",
                        detail: "Launch Gliss automatically when you sign in to macOS.",
                        isOn: Binding(
                            get: { state.config.general.launchAtLogin },
                            set: { val in state.updateGeneral { $0.launchAtLogin = val } }
                        )
                    )
                }

                LSHairline()

                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "hand.raised", emerald: true, size: 30)
                    InstrumentToggleRow(
                        title: "Bypass trackpad completely",
                        detail: "Never intercept or modify any MacBook Trackpad or Magic Trackpad gestures, scrolls, clicks, or pointer acceleration.",
                        isOn: Binding(
                            get: { state.config.general.ignoreTrackpadCompletely },
                            set: { val in state.updateGeneral { $0.ignoreTrackpadCompletely = val } }
                        )
                    )
                }

                LSHairline()

                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "app.connected.to.app.below.fill", size: 30)
                    InstrumentToggleRow(
                        title: "Bypass events from other applications",
                        detail: "Leave synthetic events sent by utilities such as Logi Options+ untouched.",
                        isOn: Binding(
                            get: { state.config.general.bypassEventsFromOtherApplications },
                            set: { val in state.updateGeneral { $0.bypassEventsFromOtherApplications = val } }
                        )
                    )
                }
            }

            // MARK: - Configuration
            InstrumentModule(
                "Configuration",
                caption: AppState.configFileURL.path
            ) {
                HStack(spacing: 10) {
                    Button("Reload") {
                        state.loadConfig()
                        state.flashBanner("Configuration reloaded from disk.")
                    }
                    .buttonStyle(LSTactileButtonStyle())

                    Button("Reveal in Finder") {
                        state.revealConfigInFinder()
                    }
                    .buttonStyle(LSTactileButtonStyle())

                    Spacer()

                    Button {
                        state.importFromLinearMouse()
                    } label: {
                        Label("Import LinearMouse Config", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(LSTactileButtonStyle(prominent: true))
                }
            }

            // MARK: - Permissions
            InstrumentModule("System Access") {
                HStack(spacing: 12) {
                    GlassIconBadge(
                        systemName: state.accessibilityTrusted ? "checkmark.shield" : "exclamationmark.shield",
                        warm: !state.accessibilityTrusted,
                        emerald: state.accessibilityTrusted,
                        size: 32
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Accessibility permission")
                            .font(JakartaFont.semibold(13.5))
                            .foregroundColor(p.ink)
                        Text(state.accessibilityTrusted
                             ? "Granted. Global CGEventTap and VSync Trackpad flywheel engine are active."
                             : "Required so Gliss can intercept wheel events and mouse buttons.")
                            .font(JakartaFont.regular(11.5))
                            .foregroundColor(p.muted)
                    }

                    Spacer()

                    if state.accessibilityTrusted {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(p.emerald)
                                .frame(width: 7, height: 7)
                            Text("Granted")
                                .font(JakartaFont.semibold(11.5))
                                .foregroundColor(p.emerald)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(p.emerald.opacity(0.14))
                        .clipShape(Capsule())
                    } else {
                        Button("Open Accessibility") {
                            AccessibilityHelper.requestPermissionPrompt()
                            AccessibilityHelper.openSystemAccessibilitySettings()
                        }
                        .buttonStyle(LSTactileButtonStyle(prominent: true))
                    }
                }
            }

            // MARK: - Support / Saweria
            InstrumentModule("Support Development") {
                HStack(spacing: 12) {
                    GlassIconBadge(systemName: "heart.fill", warm: true, size: 34)
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text("Enjoying Gliss?")
                            .font(JakartaFont.semibold(13.5))
                            .foregroundColor(p.ink)
                        Text("Gliss is free and open-source. Support indie development via Saweria.")
                            .font(JakartaFont.regular(11.5))
                            .foregroundColor(p.muted)
                    }
                    Spacer()
                    Button {
                        if let url = URL(string: "https://saweria.co/evnexe") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text("Support on Saweria")
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                        }
                    }
                    .buttonStyle(LSTactileButtonStyle(warmCTA: true))
                }
            }

            // MARK: - Diagnostics
            InstrumentModule("Diagnostics") {
                InstrumentToggleRow(
                    title: "Enable verbose logging",
                    detail: "Stream raw scroll and button events into the console below for calibration.",
                    isOn: Binding(
                        get: { state.config.general.verboseLogging },
                        set: { val in state.updateGeneral { $0.verboseLogging = val } }
                    )
                )

                if state.config.general.verboseLogging {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 3) {
                            if state.recentLogs.isEmpty {
                                Text("Waiting for pointer or wheel input...")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(p.faint)
                            } else {
                                ForEach(Array(state.recentLogs.suffix(14).enumerated()), id: \.offset) { _, line in
                                    Text(line)
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundColor(p.muted)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 92)
                    .padding(10)
                    .background(p.wellFill)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}
