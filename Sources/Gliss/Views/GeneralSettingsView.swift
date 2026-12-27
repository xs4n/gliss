import SwiftUI

struct GeneralSettingsView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            LSPageHeader(
                title: "General",
                subtitle: "App lifecycle, Trackpad protection, config files, and permissions.",
                metricLabel: "VERSION",
                metricValue: "1.1.0"
            )

            InstrumentModule("Application") {
                HStack(spacing: 12) {
                    ColoredSquircleIcon(systemName: "menubar.rectangle", tone: .violet, size: 30)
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
                    ColoredSquircleIcon(systemName: "sunrise.fill", tone: .amber, size: 30)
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
                    ColoredSquircleIcon(systemName: "hand.raised.fill", tone: .mint, size: 30)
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
                    ColoredSquircleIcon(systemName: "app.connected.to.app.below.fill", tone: .cyan, size: 30)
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
                    .buttonStyle(LSTactileButtonStyle(warmCTA: true))
                }
            }

            InstrumentModule("System Access") {
                HStack(spacing: 12) {
                    ColoredSquircleIcon(
                        systemName: state.accessibilityTrusted ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                        tone: state.accessibilityTrusted ? .mint : .amber,
                        size: 32
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Accessibility permission")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(LSTheme.ink)
                        Text(state.accessibilityTrusted
                             ? "Granted. Global CGEventTap and VSync Trackpad flywheel engine are active."
                             : "Required so Gliss can intercept wheel events and mouse buttons.")
                            .font(.system(size: 11.5))
                            .foregroundColor(LSTheme.muted)
                    }

                    Spacer()

                    if state.accessibilityTrusted {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(LSTheme.signalGreen)
                                .frame(width: 7, height: 7)
                            Text("GRANTED")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(LSTheme.signalGreen)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(LSTheme.signalGreen.opacity(0.14))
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
                                    .foregroundColor(LSTheme.faint)
                            } else {
                                ForEach(Array(state.recentLogs.suffix(14).enumerated()), id: \.offset) { _, line in
                                    Text(line)
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundColor(LSTheme.muted)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 92)
                    .padding(10)
                    .background(LSTheme.well)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}
