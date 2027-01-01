# Dynamic Island Pro for KDE Plasma 6 (Wayland)

![Platform](https://img.shields.io/badge/KDE-Plasma%206%20(Wayland)-0284c7?style=flat-square) ![Language](https://img.shields.io/badge/QML-Kirigami-0f766e?style=flat-square) ![Ecosystem](https://img.shields.io/badge/AppleBridge-Continuity-1f2937?style=flat-square)


<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/architecture-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/architecture-light.svg" />
    <img src="docs/assets/architecture-dark.svg" width="900" alt="Dynamic Island Pro for KDE Plasma 6 (Wayland) unifies music, alerts, hardware HUD, audio mixer, and iOS Continuity over session D-Bus." />
  </picture>
  <br />
  <sub>Generated from <a href="diagrams/architecture.motion"><code>diagrams/architecture.motion</code></a> using <a href="https://github.com/Ekonop/readme-motion">readme-motion</a>.</sub>
</p>

A modern, fluid Dynamic Island and Continuity hub at the top of the screen for KDE Plasma 6 on Wayland. It shows what's playing, takes over volume and notification popups, and expands into a feature-packed panel with an iPhone Continuity suite, hardware monitor, audio master, tools, and widgets.

---

## ✨ What's New in Dynamic Island Pro

### 📱 1. iPhone Continuity Hub (PhoneTab)
Integrates directly with [AppleBridge](https://github.com/Ekonop/apple-bridge) over session D-Bus:
- **Live Device Telemetry**: Real-time battery indicator with charging bolt (`⚡`), device model name, iOS version, and connection transport (`WI-FI`, `USB`, `BOTH`, or `TETHER`).
- **Independent AirPlay Toggles**:
  - 🎵 **AirPlay Hi-Fi Audio**: 1-click toggle to broadcast an AirTunes PipeWire speaker for Apple Music and Spotify on port 5000 (`shairport-sync`).
  - 📺 **Screen Mirroring**: 1-click toggle for 60fps hardware-accelerated Wayland screen mirroring on port 7000 (`uxplay`).
- **6 Quick Action Tiles**:
  - 🔔 **Find My iPhone**: Ring phone loudly even if muted.
  - 📋 **Sync Clipboard**: Send desktop clipboard text or links to iPhone.
  - 💬 **iMessage & Calls**: Integrated with Tether client.
  - 📡 **AirDrop / LocalSend**: Fast peer-to-peer file transfer.
  - 📸 **Camera Roll**: Browse photos in Dolphin (`camera:/`).
  - ⚙️ **AppleBridge Hub**: Launch the full AppleBridge dashboard.
- **Spring Alerts**: Automatic notch alerts when iPhone connects or AirPlay starts.

### 💬 2. ZapFast Notch Cloud & Bubble Notifications
- Procedural cloud puff animation (`PuffTexture`, `ZapfastBubble`) popping smoothly out of the island notch when incoming chat messages arrive.
- Interactive click-to-activate bringing the chat conversation forward.

### ⚡ 3. Hardware HUD
- Real-time CPU, GPU, RAM, temperature, and fan speed graphs right in the panel.

### 🎛️ 4. Audio Master
- Per-application PipeWire volume sliders and output stream rerouting.

### 🖥️ 5. Display Tools & Utilities
- SpotCalc instant inline calculator, Pomodoro focus timer, and custom Script Tiles.

---

### 🔐 6. SSH Sessions section (with the independent SSH Monitor tray app)
- The system-tray icon lives in the independent [sshd-monitor](https://github.com/Ekonop/sshd-monitor) tool (`>_`, green count badge while anyone is logged in over SSH); clicking it opens this island's SSH Sessions section.
- The tray menu and the dedicated SSH Sessions section (in the ⋯ menu, beside Dev Dashboard) show the same model: sessions active now (who, from where, how long), recent history from the last 7 days grouped per identity so an agent's burst of short sessions reads as one line, and a raw session log.
- Identities are resolved from the key fingerprint in the sshd journal, matched against `~/.ssh/authorized_keys` comments and Tailscale peer hostnames. Name your agents in `~/.config/sshd-monitor/agents.json`:
  ```json
  { "keys": { "hatch": "Tan (Muse)" },
    "fingerprints": { "SHA256:...": "Codex" },
    "ips": { "100.80.151.94": "muse" } }
  ```
- A desktop notification fires on a new SSH login (coalesced to once per identity per 15 minutes) and on failed logins.
- For scripts and other agents: `dynamic-island-pro --ssh-status` prints the live sessions as JSON, and `dynamic-island-pro --ssh-sessions` opens the SSH section and `--dev-dashboard` opens the dashboard. The same data is on D-Bus as `sshStatus()` / `openSshSessions()` / `openDevDashboard()` on `io.github.alnyz.DynamicIslandPro`.
- Reads `journalctl -u sshd`, `ss` and `tailscale status` unprivileged; no root or extra daemon needed.

---

## What it does

### Closed pill

- Cover art and a small level meter that follows the sound while music plays, or the countdown while a timer runs. With both, it switches between them, and a touchpad swipe switches by hand.
- Point at the battery ring for the charge, whether it's charging, and the time until full or empty.
- When nothing is going on, it shows a glance (an event starting soon, low battery on the laptop or a Bluetooth device, your next To-Do task with a circle to tick it off, the time, the weather, how many system updates are waiting, off by default; click the count to see the packages and update them in a terminal) or an animation: aurora, wave, fireflies, a pixel cat, or your own GIF or WebP.
- While a download, copy or extraction runs, it takes a turn too: the file name or "3 jobs", the combined percent and a thin line filling along the bottom. Point at it to see each job and its time left. On the music and timer turns, a small blue chip shows jobs are running.
- Scroll up or down on it to change the volume, or the minutes left while the timer shows. Middle-click plays or pauses.
- Point at it to see the song title and a seek bar you can drag. Click it, or press Meta+N from anywhere, to open the panel. Meta+N again or Esc closes it. With the panel open from the keyboard, 1–9 or Tab switch tabs, Space plays or pauses and ←/→ seek 5 seconds. Meta+Shift+V opens clipboard history with the search box ready. Both keys can be changed in System Settings → Shortcuts → Dynamic Island; to use Meta+V for clipboard history, first take it off Plasma's own clipboard popup there.
- Right-click it for a quick menu: pause notifications for an hour, start a 5, 10 or 25 minute timer, hide the island for an hour (Meta+N brings it back), or open Settings.
- Choose between a notch joined to the top edge or a floating pill. Switching animates.
- Dark or light colours (or follow Plasma's colour scheme), or any colour of your own; text turns dark or light to stay readable. An opacity slider makes it see-through, with KWin's blur behind it if you like. The blur strength slider changes KWin's own setting, so it applies to every blurred window.

### Short alerts in the pill

- Volume and brightness levels, and Caps Lock or Num Lock turning on or off, replacing Plasma's on-screen box.
- Notifications, replacing Plasma's popups. Click one to open it in its app, and use the app's own buttons (Mark as read, Accept, ...) right on the alert. Typed replies stay in Plasma's own popup: only Plasma can deliver them to the app.
- Every notification is also saved, even ones that never popped up (do not disturb, a locked screen, the panel open). On the idle pill, an amber bell chip counts the ones you haven't looked at yet; click it to open them.
- Downloads and copies finishing or failing. Click a finished one to open its folder.
- An app starting to use the microphone or camera, Bluetooth devices connecting, and the charger being plugged in or out.
- Over a full-screen game or film, alerts still come to the front for a moment. Notifications only do when their app is on your urgent list (or marked critical), unless "Show all notifications" is on. Each kind can be turned off under Settings → Alerts → Over full-screen apps.

### Panel tabs

- Home: music, the month calendar (click a day to see its events; public holidays in orange, festivals with an orange dot), weather for the next few hours (click it for the full forecast on weather.com), upcoming events with a Join button for Meet, Zoom and Teams links, and the timer.
- Music: cover with a soft colour glow, seeking, shuffle, repeat and player volume. With more than one player open, chips pick which one the island follows. The level bars, seek bars and a thin edge on the pill take the cover's main colour (Settings → Look). The lyrics button shows synced lyrics from LRCLIB; click a line to jump to it.
- Timer: drag the minute tape or pick a preset, or start a Pomodoro (25 minutes of focus, 5 minute breaks, a long one every fourth). The pill's countdown turns red while focusing and green on a break.
- Sound mixer: output and input devices, mic level, and per-app volume.
- Notifications: the saved ones from the last 7 days, grouped by app, with the new ones marked. Click one to open its app. Settings choose how long they're kept and which kinds and apps are saved.
- To-Do: add tasks, tick them off and clear the done ones.
- Deleting a note, clipboard item or task shows Undo for a few seconds.
- From the `⋯` menu: clipboard history, notes, a shelf for dragged files, quick links to sites and folders, and a colour picker.

### Quick buttons

The panel has buttons for battery, volume, Wi-Fi, Bluetooth (with a badge for a connected device's battery), do not disturb, keeping the screen awake, screenshot and lock.

## Requirements

- KDE Plasma 6 on Wayland. The island is a layer-shell surface and uses KWin and Plasma services, so it won't work on X11 or other desktops.
- Browser downloads show only with Plasma's browser integration add-on installed in the browser.
- It imports Plasma's private MPRIS and volume QML modules. A Plasma update can change those and break the music or mixer parts.

Packages on Arch:

```sh
sudo pacman -S --needed cmake ninja qt6-base qt6-declarative qt6-shadertools \
    layer-shell-qt kirigami kcalendarcore kguiaddons kconfig kidletime kglobalaccel kwindowsystem \
    plasma-workspace plasma-pa wireplumber networkmanager bluez-utils spectacle
```

The quick buttons call `wpctl`, `nmcli`, `bluetoothctl`, `spectacle` and `loginctl`.

## Build and run

```sh
cmake -S . -B build -G Ninja -DCMAKE_INSTALL_PREFIX="$HOME/.local"
cmake --build build
./build/dynamic-island
```

To install it and add it to the app menu:

```sh
cmake --install build
```

Start at login is a switch in Settings → General.

Run the tests with:

```sh
cd build && ctest
```

## Settings

Open Settings with the gear button in the panel. It covers the style and accent colour, sizes, behaviour, which alerts to show, the idle pill, calendars, weather, quick buttons and quick links.

Public holidays and festivals come from Google's public holiday calendar for your country, picked from your system language (for example en_IN gives India). Choose another country, turn festivals off, or turn holidays off in Settings → Calendar.

For calendar events, paste a calendar's secret iCal address (Google Calendar → Settings → your calendar → Integrate calendar → Secret address in iCal format). The address is kept in the config file and never shown or logged.

Browsers often leave out the cover of a song you skip to. When one is missing, the island looks the song up on the iTunes Search API, sending only the artist and title. Turn this off in Settings → Behaviour.

Lyrics come from [LRCLIB](https://lrclib.net), only while the lyrics view is open; the artist, title, album and length are sent. Turn them off in Settings → Behaviour.

Weather comes from [Open-Meteo](https://open-meteo.com). The location is found from your IP address through geojs.io, or you can set a city in Settings. When the IP lookup has no city name, the place is named from its coordinates through BigDataCloud.

## Where things are stored

- Settings: `~/.config/dynamic-island.conf` (only readable by you, since it can hold calendar addresses)
- Clipboard history: `~/.local/share/dynamic-island/clipboard`
- Notes: `~/.local/share/dynamic-island/notes`, one text file per note
- To-Do list: `~/.local/share/dynamic-island/todo.json`
- Saved notifications: `~/.local/share/dynamic-island/notifications.json` (only readable by you, since it holds message text)

## License

MIT, see [LICENSE](LICENSE).
