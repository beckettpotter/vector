# Vector v2.1 plan (2026-11-30)

Read `HANDOFF.md`, `AGENTS.md`, `PROGRESS.md` and `docs/V2_PLAN.md` first. Tasks 01 to 18 are done. v2.1 adds the
real tracker and ground-node firmware (task 11 Part B) and colour themes. Rules that still apply: never edit the
contract (`protocol/`, `tools/`, `sim/`, `tests/`); Vector never controls the rocket; stale data is never shown as live;
no accounts, no cloud; explain to Beckett in plain words (he does not code). Add each item to `PROGRESS.md` as its own
task with a "Done when" line.

Build order: 19, 20, 21, then 22 and 23. **Firmware is on the critical path for the first real flight test (about
2026-12-12); themes and installers are not.** If other club members need the app before then, pull the Android APK and
Linux parts of task 23 forward.

---

## 19) Tracker firmware (task 11 Part B, tracker)

**Gate: do not start until `docs/HARDWARE_DECISIONS.md` has a named reviewer and the radio rows are filled in.** If any
radio setting (channel, spreading factor, bandwidth, coding rate, sync word, transmit power) is blank, stop and ask.
Never invent radio settings, pin numbers or battery-charging code.

Hardware (all decided, see `docs/HARDWARE_DECISIONS.md`): Seeed XIAO ESP32-S3 with the Wio-SX1262 on top, on the Vector
carrier PCB Rev A; SparkFun SAM-M8Q GPS (I2C 0x42) and BMP581 barometer (I2C 0x47) on the Qwiic socket; LiPo battery.
Pin map is in `docs/HARDWARE_DECISIONS.md` section "Carrier pin map". GPIO7, 8 and 9 (D8 to D10) are the radio's SPI and
must never be used for anything else. Confirm the radio control GPIOs against Seeed's XIAO ESP32-S3 schematic before
using them.

Design (layers, so the logic can be tested without hardware):
1. **Drivers:** GPS, barometer, radio (RadioLib), buzzer (4 kHz tone on a piezo, not DC), LED, battery voltage (ADC,
   half of the battery voltage through the divider). Each sits behind a small interface.
2. **Core logic (pure C++, native tests):** pad reference altitude, vertical speed, GPS-loss handling (repeat the last
   position with fix type 0, never a made-up one), battery percent, building the 34-byte packet with
   `firmware/lib/vector_packet`, and the existing `phase_detector`.
3. **Tasks:** one loop for sensors, one for radio at 1 Hz, one for LED and buzzer. Keep it simple.
4. **Settings:** one header file for rocket ID and the radio values read from the decisions page.

Behaviour: one 34-byte packet per second; the buzzer and LED show status (power on, GPS fix, armed, landed);
after landing keep transmitting at 1 Hz (ask the reviewer if the battery needs a slower rate); the tracker only
transmits, it never listens for commands, and it never touches anything except its own pins.

Add a PlatformIO environment for the XIAO ESP32-S3 next to `[env:native]` (the native tests must keep passing).
Libraries: RadioLib, SparkFun u-blox GNSS v3, a BMP581 library; say which and why.

Done when: all native tests pass (`pio test -e native`), the tracker environment builds, `PROGRESS.md` lists the
bench checks below as "not yet run", and Beckett gets the exact flashing command and what a good result looks like.

## 20) Ground-node firmware (task 11 Part B, ground)

Same kit, no carrier, USB-C power. It receives LoRa packets, checks the CRC (bad ones are counted and dropped), wraps
each good one in the 36-byte ground frame from `protocol/PROTOCOL.md` and serves it over its own Wi-Fi
(`ws://192.168.4.1:81`). The Wi-Fi name and password come from the decisions page (blank means stop and ask). Pick one
small, well-known WebSocket library and say which.

Done when: native tests cover the frame building (it must match `protocol/vectors.json`), the environment builds, and
the app connects to it with the existing "Ground node" quick-pick button.

## 21) Bench checks (Beckett runs these; Claude gives the steps)

Radio link between two boards a few feet apart, then across the room; GPS fix by a window; barometer altitude changes
when the board is raised one metre; buzzer sounds; LED works; battery reading matches a meter; the app shows packets
arriving from the ground node's Wi-Fi; then a walk test (see `docs/LAUNCH_DAY.md`). Record each result in `PROGRESS.md`.

## 22) Colour themes

Setting "Theme" next to the other settings on the Pre-flight tab, saved per device in `AppSettings`. **Twelve choices:**
Light, Dark, Catppuccin Latte, Catppuccin, Gruvbox Light, Nord, Ristretto, Rose Pine Dawn, Rose Pine Moon, Rose Pine,
Tokyo Night, Kanagawa Lotus Min. Today the app has one built-in dark look (`app/lib/theme.dart`, `buildVectorTheme()`
and the `VxColors` constants); keep it as "Dark". Build "Light" in code. The other ten come from Beckett's JSON files.

Copy the files to `app/assets/themes/` and list that folder under `assets:` in `app/pubspec.yaml`: `Catppuccin.json`,
`Catppuccin_Latte.json`, `Gruvbox_Light.json`, `Kanagawa_Lotus_Min.json`, `Nord.json`, `Ristretto.json`,
`Rose_Pine.json`, `Rose_Pine_Dawn.json`, `Rose_Pine_Moon.json`, `Tokyo_Night.json`. Never invent or "improve" colours.

### File format (checked 2026-11-30 against all ten files)

`{ "base": "light" | "dark", "colors": { ... } }`. Every file has these 14 keys, all `#RRGGBB`: `window`, `panel`,
`surface`, `surface_hover`, `surface_active`, `outline`, `text`, `secondary`, `dim`, `accent`, `accent_hover`,
`on_accent`, `danger`, `warning`. Only Kanagawa Lotus Min also has `overlay` (`#54546438`), `shadow` (`#3D3A3020`) and
`tint` (`#88769E12`): 8 digits in **RRGGBBAA** order (alpha last, CSS style), not Flutter's AARRGGBB, so convert on
reading. Treat extra keys as optional. `base` says whether to start from the light or dark Material theme. There is no key
for "ok/green" or for stale and lost.

### Where the code has to change

`VxColors` is a set of fixed constants used about 139 times in 11 files under `app/lib/screens/`, so a theme cannot
just replace `buildVectorTheme()`: make the colours come from the current theme (for example a Flutter `ThemeExtension`)
and update those files. `window` maps to the page background, `panel` and `surface` to cards, `text`, `secondary` and
`dim` to the three text levels, `accent` to buttons and highlights.

### Rules

- **Safety colours do not follow the theme.** The STALE and LOST banners, the "No link" chip, the "last known" greying
  of old numbers and the ABOVE/ON/BELOW PREDICTION chip keep the fixed colours in every theme (`VxColors.warning`,
  `danger`, `ok` today). Check each of the 30-odd uses and keep any that mean "stale", "lost" or "alert" fixed.
- Do not edit Beckett's colours. Never use `dim` or `warning` text for anything a pilot must read in flight; draw the
  big HUD numbers in `text`.
- A missing or malformed theme file is skipped with a one-line note; the app falls back to Dark and never crashes.
- Switching themes changes the whole app at once, no restart; the choice survives a restart.
- No change to the contract files or the CSV export.

### Contrast measured from the real files (colour on `window`; WCAG ratio, higher is better)

| Theme | text | secondary | dim | on_accent on accent | danger | warning |
| --- | --- | --- | --- | --- | --- | --- |
| Catppuccin | 11.3 | 6.3 | 3.9 | 7.8 | 7.1 | 12.9 |
| Catppuccin Latte | 7.1 | 3.5 | 2.3 | 4.3 | 4.8 | 2.3 |
| Gruvbox Light | 13.0 | 7.8 | 4.3 | 2.7 | 4.8 | 2.2 |
| Kanagawa Lotus Min | 6.3 | 4.2 | 2.7 | 3.9 | 3.3 | 2.8 |
| Nord | 9.2 | 5.4 | 3.6 | 4.6 | 3.1 | 8.0 |
| Ristretto | 10.9 | 6.1 | 3.9 | 6.3 | 5.4 | 9.9 |
| Rose Pine | 13.4 | 5.5 | 3.4 | 8.4 | 6.1 | 10.8 |
| Rose Pine Dawn | 6.7 | 4.0 | 2.7 | 3.5 | 3.8 | 2.1 |
| Rose Pine Moon | 11.9 | 4.9 | 3.0 | 7.5 | 5.4 | 9.5 |
| Tokyo Night | 8.1 | 4.6 | 3.0 | 6.8 | 6.5 | 8.5 |

Tell Beckett in plain words: body text is fine in every theme. The pale light themes (Catppuccin Latte, Gruvbox Light,
Kanagawa Lotus Min, Rose Pine Dawn) are weak in direct sunlight: their `warning` colour is only about 2:1, `dim` text is
2.3 to 2.7 in four themes, and Gruvbox Light's button text is only 2.7 on its accent.

Done when: all twelve themes can be picked, the choice survives a restart, the stale and lost warnings look identical
in every theme, a test builds the app with each theme file and reads every colour (including the RRGGBBAA values) and a
widget test checks the STALE banner colour does not change between themes.

---

## 23) Easy installs (free options only)

Goal: club members install Vector by downloading one file, without Flutter, a terminal or an account. Everything below is
free. Anything that costs money is listed at the end and is **not** part of this task.

Build everything with a GitHub Actions workflow that runs when Beckett pushes a version tag (free for public
repositories; check the current limits). It builds each file below and attaches them to a GitHub Release, plus a plain
`docs/INSTALL.md` for non-programmers: one section per platform, the exact click path, and the warning the person will
see and why it is expected. **No secrets in git:** the Android signing key lives in GitHub's encrypted secrets, and
Beckett also keeps an offline copy. The app itself still makes no network calls except to the ground node or simulator.

| Platform | Free file | What the user sees | Notes |
| --- | --- | --- | --- |
| Linux (Beckett's Fedora) | Flatpak bundle (`.flatpak`), plus a plain `tar.gz` | Double-click or `flatpak install --user Vector.flatpak` | Publishing on Flathub is free but needs a review; start with the file on the Release |
| Windows | Installer `.exe` (Inno Setup, free) and a portable `.zip` | Windows SmartScreen "unknown publisher" warning (More info, then Run anyway) | Unsigned. A certificate costs hundreds per year; a free open-source signing programme exists (SignPath Foundation), check eligibility later |
| Android | Signed `.apk` | "Install unknown apps" must be allowed once | Sideloading still works. Google is rolling out developer verification: it took effect 2026-09-30 in Brazil, Indonesia, Singapore and Thailand and expands globally in 2027, with a free limited account for hobbyists (up to 20 devices, email only). Register Vector in Google's free Android Developer Console before it reaches the US. F-Droid is a free store, but it builds from source and has its own rules |
| macOS | Unsigned `.dmg` or `.zip` | Gatekeeper blocks it once; right-click, Open | Needs a macOS build machine; GitHub provides one free for public repos. Notarization (no warning) is $99 per year |
| Web | A web build | Open a link, nothing to install | See "Web app" below; this one needs a decision first |
| iPhone and iPad | None that is free for others | | See "Not free" below |

### Web app: read this before building

A page loaded from a secure `https` address (GitHub Pages, for example) is not allowed to open the ground node's plain
`ws://192.168.4.1:81` connection, so a normally hosted web app would not work at the field. Location and file saving
also need a secure page, and the app saves flights with `dart:io`, which the web does not have. Two ways forward, both
need a short research step first, then a decision from Beckett: (1) a read-only live view served by the ground node itself
over plain `http` on its own Wi-Fi, so any phone can open it with no install (matches the brief's "read-only viewers on
the same Wi-Fi"; check that the web build fits in the XIAO's 8 MB flash next to the firmware); (2) skip the web app.
Do not build a hosted web app that cannot reach the ground node.

### Not free (listed, not built)

iPhone and iPad: the free Apple account only lets the owner run a self-built app from Xcode for 7 days, on at most 3
apps; TestFlight and the App Store need the $99 per year Apple developer programme. Google Play needs a one-time fee.
macOS notarization and a Windows certificate cost money (above). Tell Beckett these in plain words and do not work
around them.

Done when: pushing a tag like `v2.1.0` produces a GitHub Release with the Linux, Windows, Android and macOS files,
`docs/INSTALL.md` explains each in plain words with the expected warnings, Beckett installs the Flatpak on his Fedora
machine and the APK on a phone and reports what he saw, and the web-app question has a written answer from the research.

---

## Parked ideas (not v2.1)

- 3D flight view: a rotatable 3D path with a replay slider. The packet has position and altitude only, so no
  orientation; the GPS drops out during boost, so that part comes from the barometer. Orientation would need an IMU
  on the Qwiic bus and a bigger, faster packet (a new protocol version).
- Onboard high-rate logging to the tracker's flash, downloaded after recovery, for a smoother replay.
