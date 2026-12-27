<div align="center">

<img src="docs/logo.png" alt="Gliss Logo" width="128" />

# Gliss

**Trackpad-grade VSync smooth scrolling & precision mouse calibration for macOS.**

[![Build & Release Gliss](https://github.com/xs4n/gliss/actions/workflows/build.yml/badge.svg)](https://github.com/xs4n/gliss/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/xs4n/gliss?color=2B7DFB)](https://github.com/xs4n/gliss/releases/latest)
[![Platform](https://img.shields.io/badge/macOS-13%2B%20(Apple%20Silicon)-2B7DFB?logo=apple&logoColor=white)](https://github.com/xs4n/gliss/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-1DB978.svg)](LICENSE)
[![Support on Saweria](https://img.shields.io/badge/Support-Saweria-F19D38?style=flat&logo=heart&logoColor=white)](https://saweria.co/evnexe)

*Mengubah scroll wheel mouse biasa menjadi luncuran halus 60/120Hz serasa MacBook Trackpad — dengan desain **Liquid Glass** (White & Dark Mode), font **Plus Jakarta Sans**, dan isolasi penuh untuk Trackpad bawaan.*

<br/>

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/scrolling.png" alt="Gliss White Liquid Glass" />
      <p align="center"><b>White Liquid Glass</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/scrolling-dark.png" alt="Gliss Dark Liquid Glass" />
      <p align="center"><b>Dark Liquid Glass</b></p>
    </td>
  </tr>
</table>

</div>

---

## Tampilan Aplikasi (Interface Showcase)

Dirancang dengan estetika **Apple Liquid Glass** (`NSVisualEffectView` transparan asli macOS), tipografi **Plus Jakarta Sans** bawaan, serta **White & Dark Mode** instan — lengkap dengan grafik *Kinetic Curve Oscilloscope* 60fps real-time dan isolasi penuh untuk Trackpad.

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/scrolling.png" alt="Scrolling & Smooth Engine" />
      <p align="center"><b>Scrolling &amp; Live Oscilloscope</b><br/>Preset rasa Trackpad, kurva real-time, dan calibration runway.</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/pointer.png" alt="Pointer Calibration" />
      <p align="center"><b>Pointer Response Curve</b><br/>Matikan akselerasi macOS (1:1 linear) atau atur kurva kecepatan.</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/buttons.png" alt="Mouse Buttons & Debouncing" />
      <p align="center"><b>Buttons &amp; Click Debouncing</b><br/>Universal Back/Forward, filter double-click, dan custom shortcut.</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/general.png" alt="General & Trackpad Protection" />
      <p align="center"><b>General &amp; Trackpad Protection</b><br/>Bypass Trackpad total, Start at Login, dan 1-klik import LinearMouse.</p>
    </td>
  </tr>
</table>

---

## Workflow & Cara Kerja Engine

Gliss memisahkan jalur input mouse dan Trackpad sejak level `CGEventTap` pada thread dedicated (`.userInteractive`), lalu mengunci setiap frame smooth scroll ke **Hardware VSync (`CVDisplayLink`)** agar sinkron 1:1 dengan compositor Chrome, Safari, dan macOS WindowServer (bebas patah-patah `0-2-0-2` dan `0% CPU` saat idle).

```mermaid
flowchart LR
    A["Input Perangkat<br/>(Mouse / Trackpad)"] --> B["Dedicated CGEventTap Thread<br/>(userInteractive QoS)"]
    B --> C{"Event Trackpad?<br/>(isContinuous / Phase / HID)"}
    C -- "Ya (MacBook / Magic Trackpad)" --> D["Pass-Through 100% Utuh<br/>(Gesture & Inertia Asli macOS)"]
    C -- "Tidak (Mouse Wheel / Tombol)" --> E["Cocokkan Scheme<br/>(Per-Device & Per-App)"]
    E --> F["Modifier Keys &amp; Reverse Scroll"]
    F --> G{"Smooth Scroll Aktif?"}
    G -- "Ya" --> H["Trackpad Flywheel Physics<br/>(Soft Attack + Viscous Coast)"]
    H --> I["CVDisplayLink Hardware VSync<br/>(1 Frame = 1 Continuous Pixel Event)"]
    I --> J["Chrome / Safari / VS Code / macOS Apps"]
    G -- "Tidak" --> K["Classic Mode<br/>(Accelerated / By Lines / By Pixels)"]
    K --> J
```

### Automated CI/CD Release Workflow (GitHub Actions)
Repo ini dilengkapi workflow otomatis di [`.github/workflows/build.yml`](.github/workflows/build.yml):
1. Setiap push ke `main` atau Pull Request otomatis menjalankan build release di runner **`macos-15` (Apple Silicon)**, memverifikasi `codesign`, dan mengunggah artefak `.zip`.
2. Setiap push tag versi (`git tag v1.0.1 && git push --tags`) otomatis mempaketkan `Gliss-vX.Y.Z-arm64.zip` dan mempublikasikannya ke **GitHub Releases**.

---

## Tutorial Cara Pakai (Step-by-Step)

### 1. Instalasi Cepat
1. Buka halaman [**Releases**](https://github.com/xs4n/gliss/releases/latest) dan unduh **`Gliss-v1.2.0-arm64.zip`**.
2. Ekstrak file `.zip`, lalu pindahkan **`Gliss.app`** ke folder **`/Applications`**.
3. Karena build ini memakai *ad-hoc signature* (bukan Apple Developer ID berbayar), jalankan perintah ini **sekali saja** di Terminal agar tidak diblokir Gatekeeper:
   ```zsh
   xattr -cr /Applications/Gliss.app
   ```
4. Buka **Gliss** dari `/Applications` atau Spotlight (`⌘ Space` → ketik `Gliss`).

### 2. Mengaktifkan Izin Accessibility (Wajib)
Agar Gliss dapat membaca dan menghaluskan scroll wheel mouse secara global:
1. Klik tombol **Open Settings** di banner peringatan kuning (atau buka manual **System Settings → Privacy & Security → Accessibility**).
2. Klik **`+`**, pilih **`/Applications/Gliss.app`**, lalu pastikan toggle-nya **ON**.
3. Lihat indikator di pojok kiri bawah jendela Gliss — dalam 1–2 detik titiknya otomatis berubah menjadi **hijau (`Engine active · Mouse only · Trackpad safe`)**.

### 3. Memilih Preset Rasa Trackpad
Buka tab **Scrolling** dan coba pilih salah satu preset berikut sambil mengetes scroll di area **Calibration runway**:

| Preset | Coast Duration | Step Distance | Flick Momentum | Curve | Cocok Untuk |
| --- | ---: | ---: | ---: | --- | --- |
| **Trackpad** *(Default)* | `460 ms` | `68 px` | `3.0×` | `Trackpad Inertia` | Rasa paling mirip MacBook Trackpad untuk harian |
| **Liquid** | `580 ms` | `82 px` | `3.6×` | `Trackpad Inertia` | Browsing web, artikel panjang, timeline medsos |
| **Balanced** | `360 ms` | `58 px` | `2.4×` | `Spring Damped` | Coding di VS Code / Xcode / Terminal |
| **Precision** | `250 ms` | `42 px` | `1.6×` | `Ease Out Quint` | Figma, spreadsheet, kontrol presisi |
| **Custom** | `140–700 ms` | `16–120 px` | `1.0–5.0×` | Bebas pilih | Atur sendiri sesuai rasa tanganmu |

> **Tips:** Setelah selesai mengatur, tutup jendela Settings dengan **`⌘W`** — Gliss tetap aktif sangat ringan di **menu bar** (ikon mouse di kanan atas layar). Klik ikon menu bar untuk *Toggle Trackpad Smooth Scroll* cepat atau membuka Settings kembali.

### 4. Mengatur Per-Device & Per-Aplikasi (Scope Bar)
Di bagian atas jendela Gliss terdapat bar **`SCOPE [All Devices] in [All Apps]`**:
- Klik **All Devices** untuk memilih mouse tertentu (misal *Logitech Pebble M350s* atau *USB Receiver*).
- Klik **All Apps** untuk membuat setting khusus satu aplikasi (misalnya: di **Google Chrome** pakai preset `Liquid`, sedangkan di **VS Code** pakai `Balanced`).

### 5. Pointer, Tombol Samping, & Import dari LinearMouse
- **Reverse Scrolling**: aktifkan di tab **Scrolling → Direction & Scaling** (terpisah untuk Vertical & Horizontal).
- **Shift + Scroll Horizontal**: sudah aktif otomatis di **Modifier Keys** (`Shift (⇧) → Alter orientation`).
- **Matikan Akselerasi Mouse**: buka tab **Pointer → Disable pointer acceleration**. Tekan **`⌃⇧⌘Z`** kapan saja untuk kembali ke default macOS.
- **Tombol Back/Forward & Anti Double-Click**: buka tab **Buttons** untuk mengaktifkan *Universal Back & Forward* (`⌘[` / `⌘]`), *Click Debouncing*, atau mapping tombol tengah/samping ke Mission Control, Spaces, media, atau perintah shell.
- **Pindahan dari LinearMouse?**: buka tab **General** lalu klik **Import LinearMouse Config** untuk memindahkan semua skema dari `~/.config/linearmouse/linearmouse.json` dalam 1 klik.

---

## Troubleshooting

- **"Gliss is damaged and can't be opened" / diblokir macOS**  
  Jalankan `xattr -cr /Applications/Gliss.app` di Terminal, lalu buka lagi.
- **Scroll masih terasa patah-patah setelah update versi baru**  
  Buka **System Settings → Privacy & Security → Accessibility**, hapus **Gliss** lama dengan tombol **`–`**, lalu tambahkan lagi `/Applications/Gliss.app` dengan tombol **`+`** sampai pojok kiri bawah Gliss menyala **hijau (`Engine active`)**.
- **Apakah Trackpad bawaan MacBook ikut terpengaruh?**  
  Tidak. Opsi **Bypass trackpad completely** di tab **General** aktif secara default sehingga seluruh gesture, two-finger scroll, pinch-zoom, dan akselerasi Trackpad tetap 100% asli macOS.

---

## Build dari Source

Membutuhkan macOS 13+ dan Xcode / Swift 5.9+:

```zsh
git clone https://github.com/xs4n/gliss.git
cd gliss
./build-app.sh
cp -R build/Gliss.app /Applications/
open /Applications/Gliss.app
```

Konfigurasi disimpan sebagai JSON yang mudah dibaca di `~/.config/gliss/config.json`.

---

## Support / Dukung Pengembangan

Gliss gratis dan open-source. Jika aplikasi ini membantu membuat pengalaman mouse di Mac kamu jadi lebih nyaman, kamu bisa ikut mendukung pengembangannya lewat **Saweria**:

[![Support on Saweria](https://img.shields.io/badge/Dukung%20via%20Saweria-evnexe-F19D38?style=for-the-badge)](https://saweria.co/evnexe)

👉 **https://saweria.co/evnexe**

---

## License

MIT — lihat [LICENSE](LICENSE).
