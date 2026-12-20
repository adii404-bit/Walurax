<div align="center">

# Walurax

**Free & Open Source Live 4K Wallpapers, 16 Free-Drag Glass Widgets & Borderless Music Visualizers for macOS.**

[![Download Free](https://img.shields.io/badge/Download_Free-walurax.dpdns.org-22d3ee?style=for-the-badge&logo=apple&logoColor=080a0f)](https://walurax.dpdns.org)
[![Watch Demo](https://img.shields.io/badge/Watch_Demo-YouTube-ef4444?style=for-the-badge&logo=youtube&logoColor=white)](https://youtu.be/Hi9tiMItFLc)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-0f172a?style=for-the-badge&logo=apple&logoColor=white)](https://walurax.dpdns.org)

<br />

<a href="https://youtu.be/Hi9tiMItFLc">
  <img src="assets/Walurax-Preview-Thumbnail.png" alt="Walurax — Cleanest Mac Setup" width="100%" />
</a>

*Click the preview above to watch the showcase video on YouTube (or view [`assets/Walurax-Promo-Landscape.mp4`](assets/Walurax-Promo-Landscape.mp4)), and download free at **[walurax.dpdns.org](https://walurax.dpdns.org)**.*

</div>

---

## Why Walurax?

| | Walurax |
|---|---|
| Platform | Native macOS (Swift), no Electron or web wrapper |
| Price | Free and open source |
| Performance | ~1% CPU at 4K / 60 FPS on M-series devices |
| Extras | 16 free-drag glass widgets and borderless music visualizers built in |

Most live wallpaper tools are either Windows-only, paid, or limit you to one wallpaper
with no desktop widgets. Walurax is a single free app that covers all three.

---

## Features (100% Free & Unlocked)

- **Import Any Custom 4K Video:** Drop your own `.mp4` or `.mov` live wallpapers with zero limits.
- **6 Built-in GPU Scenes + Web Scenes:** Aurora Borealis, Digital Rain, Cyber Horizon, Quantum Core, Bioluminescent, and Gargantua—plus any interactive HTML/WebGL URL.
- **16 Free-Drag Interactive Desktop Widgets:** Drag anywhere on your desktop, lock/unlock placement, customize opacity, choose **7 glass themes**, and pick **5 sizes (S to 2XL)**:
  - **Music & Browser Player** (Spotify, Apple Music, YouTube Music, Chrome, Brave, Arc, Safari with album cover art & live scrubber)
  - **Live Regional Weather** (auto-detects city & timezone via Open-Meteo)
  - **Pomodoro Focus Timer**, **Quick To-Do**, **Daily Schedule**, **Habit Streak Tracker**, **Event Countdown**
  - **Mac Vitals HUD** (CPU / RAM / Battery), **Disk & Uptime**, **Live Network Speed**, **Custom App Launcher**, **World Clock**, **Mini Calendar**, **Day/Year Progress**, **Sticky Note**, and **Mantra Pill**
- **5 Borderless Real-Time FFT Music Visualizers:** Bars, Halo, Wave, Mirror, and Orb reacting live to system audio or microphone input.
- **Ambient Standby Mode & Lock Screen Sync:** Fullscreen ambient idle clock & wallpaper mode, plus macOS Lock Screen frame sync.
- **Multi-Monitor, Auto-Scheduler & Filters:** Independent per-display wallpapers, Day/Night or shuffle playlists, dimming, ambient blur, tint, and smart fullscreen auto-pause.

---

## How to Install on macOS

1. Download **`Walurax-macOS.zip`** from **[walurax.dpdns.org](https://walurax.dpdns.org)** (or the Releases tab).
2. Unzip and drag **`Walurax.app`** into your **`Applications`** folder.
3. Open **`Walurax.app`**. Because Walurax is distributed directly outside the Mac App Store, macOS shows a one-time Gatekeeper notice:
   - Click **Done** (or **OK**).
   - Open **System Settings → Privacy & Security**, scroll down to **Security**, and click **Open Anyway** next to *"Walurax was blocked"*.
   - Confirm with Touch ID or your Mac password. *(Only needed once on first launch.)*

---

## Build from Source

Requires macOS 14+ and Xcode Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/adii404-bit/Walurax.git
cd Walurax
./mac-app/scripts/build-app.sh
open mac-app/dist/Walurax.app
```

---

## Contributing & Feedback

Found a bug or have an idea for a new widget, wallpaper scene, or visualizer? Open an **Issue** or submit a **Pull Request**!
