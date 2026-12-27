# Gliss

**Trackpad-grade VSync smooth scrolling and precision mouse calibration for macOS.**

Gliss turns discrete mechanical mouse wheel notches into fluid, continuous **Apple Trackpad flywheel inertia** synced to your display's hardware VSync (`CVDisplayLink`, 60Hz / 120Hz ProMotion) — while leaving your built-in MacBook Trackpad and Magic Trackpad 100% untouched.

Built natively in pure **Swift + SwiftUI + CoreGraphics + CoreVideo + IOKit** with zero external dependencies.

---

## Features

- **Hardware VSync Smooth Scrolling (`CVDisplayLink`)**
  - Fires exactly once per display refresh frame to eliminate browser frame-pacing judder in Chrome, Safari, Arc, Electron, and native apps.
  - Runs its `CGEventTap` on a dedicated high-priority background thread (`userInteractive`) and automatically sleeps at `0% CPU` when idle.
- **Trackpad Flywheel Physics & Presets**
  - **Trackpad** *(default)* — authentic MacBook flywheel inertia (`460 ms` coast, `68 px` step, `3.0×` flick momentum) with soft-attack velocity blending and viscous exponential coasting.
  - **Liquid** — extra-plush, low-friction glide (`580 ms`, `82 px`, `3.6×`) for long pages and feeds.
  - **Balanced** — responsive daily glide (`360 ms`, `58 px`, `2.4×`) tuned for IDEs and terminals.
  - **Precision** — gentle damped micro-glide (`250 ms`, `42 px`, `1.6×`) for design tools and spreadsheets.
  - **Custom** — full control over Coast Duration, Step Distance, Flick Momentum, and Easing Curve (`Trackpad Inertia`, `Spring Damped`, `Ease Out Quint`, `Ease Out Cubic`).
- **Live Kinetic Curve Oscilloscope**
  - Real-time Canvas visualizing discrete wheel steps vs. your active easing curve, complete with live `px/s` velocity telemetry and an interactive calibration runway.
- **Strict Trackpad Protection**
  - Automatically bypasses all MacBook Trackpad / Magic Trackpad gestures, two-finger scroll, pinch-zoom, inertia, clicks, and trackpad pointer acceleration.
- **Complete Per-Device & Per-App Mouse Settings**
  - **Scrolling**: Reverse scrolling (vertical & horizontal), Accelerated / By Lines / By Pixels modes, and Modifier Keys (`Shift`, `Control`, `Option`, `Command` → Alter orientation, Change speed, Ignore, Zoom).
  - **Pointer**: Disable macOS pointer acceleration (`1:1 linear`), tune acceleration & speed, or press `⌃⇧⌘Z` to revert to macOS defaults.
  - **Buttons**: Universal Back & Forward (`⌘[` / `⌘]`), Click Debouncing (micro-switch double-click filter), and custom button mappings (Mission Control, Spaces, media keys, keyboard shortcuts, or shell commands).
  - **1-Click LinearMouse Import**: Import existing schemes from `~/.config/linearmouse/linearmouse.json`.

---

## Installation

### Option 1: Download Prebuilt App (Apple Silicon / macOS 13+)
1. Download `Gliss-v1.0.0-arm64.zip` from [**Releases**](../../releases/latest).
2. Unzip and drag **`Gliss.app`** into `/Applications`.
3. Because this build is ad-hoc signed (not notarized with an Apple Developer ID), clear macOS Gatekeeper quarantine once:
   ```zsh
   xattr -cr /Applications/Gliss.app
   ```
4. Launch **Gliss** and enable it in **System Settings → Privacy & Security → Accessibility**.

### Option 2: Build from Source
Requires macOS 13+ and Xcode / Swift 5.9+.

```zsh
git clone https://github.com/xs4n/gliss.git
cd gliss
./build-app.sh
cp -R build/Gliss.app /Applications/
open /Applications/Gliss.app
```

---

## Configuration

Settings are stored as human-readable JSON at:
```text
~/.config/gliss/config.json
```

---

## Architecture

```text
Sources/Gliss/
├── GlissApp.swift                  # Menu bar StatusItem, dark window chrome, lifecycle
├── Models/
│   ├── ConfigModels.swift          # Schemes, presets, JSON schema, LinearMouse importer
│   └── AppState.swift              # Observable store, persistence, live telemetry bridge
├── Engine/
│   ├── SmoothScrollEngine.swift    # CVDisplayLink VSync flywheel & easing interpolator
│   ├── EventTapManager.swift       # Dedicated-thread CGEventTap + strict Trackpad bypass
│   ├── DeviceManager.swift         # IOKit HID device discovery & pointer acceleration
│   └── AccessibilityHelper.swift   # AXIsProcessTrusted & System Settings helper
└── Views/
    ├── DesignSystem.swift          # Machined Graphite & Signal Orange UI components
    ├── SmoothCurveStage.swift      # Live Kinetic Curve Oscilloscope & Calibration runway
    ├── MainSettingsView.swift      # Navigation rail + per-device / per-app scope bar
    ├── ScrollingSettingsView.swift # Smooth presets, sliders, modes, modifier keys
    ├── PointerSettingsView.swift   # Pointer curve canvas & IOHID controls
    ├── ButtonsSettingsView.swift   # Universal back/forward, debouncing, button mappings
    ├── GeneralSettingsView.swift   # Lifecycle, Trackpad bypass, config, diagnostics
    └── PickersAndSheets.swift      # Device picker, App picker, Accessibility banner
```

---

## License

MIT — see [LICENSE](LICENSE).
