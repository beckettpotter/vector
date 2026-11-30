# Installing Vector

Vector is free. You download one file for your device; there is no account, no store, and nothing to sign up for.

**Where to download:** <https://github.com/beckettpotter/vector/releases>. Open the newest release and, under
"Assets", tap the file for your device:

| Device | File to download |
| --- | --- |
| Linux (Fedora and others) | `Vector-…-linux-x64.flatpak` (or the `.tar.gz`) |
| Windows | `Vector-…-windows-setup.exe` (or the `-portable.zip`) |
| Android phone or tablet | `Vector-…-android.apk` |
| Mac | `Vector-…-macos.dmg` |
| iPhone or iPad | Not available yet (see the end of this page) |

Every warning described below is **expected**. Vector is not "signed" by a company that paid Microsoft, Apple or
Google, so each system says it does not know who made it. That is the only reason for the warning.

---

## Linux (Flatpak), for example Beckett's Fedora

1. Download `Vector-…-linux-x64.flatpak`.
2. Double-click it. GNOME Software opens; click **Install**.
   Or in a terminal: `flatpak install --user ~/Downloads/Vector-*-linux-x64.flatpak`
3. Open **Vector** from the app menu (or `flatpak run club.vector.vector`).

The first install also downloads the GNOME 50 runtime from Flathub (a few hundred MB, once), so do it at home with
internet. If it says Flathub is missing: in GNOME Software, menu, Software Repositories, turn on Flathub (Fedora calls
it "third-party repositories"). Flights are saved in `Documents/Vector`. To remove it:
`flatpak uninstall --user club.vector.vector`.

**Plain folder instead:** download the `.tar.gz`, right-click, Extract, then open the `Vector` folder and double-click
`vector`. Needs GTK 3, which Fedora, Ubuntu and most desktops already have.

## Windows

1. Download `Vector-…-windows-setup.exe` and open it.
2. Windows shows **"Windows protected your PC"** (SmartScreen, "unknown publisher"). Click **More info**, then
   **Run anyway**.
3. Click through the installer. It installs only for you, so it does not ask for an administrator password.
4. Start **Vector** from the Start menu.

**No installer:** download the `-portable.zip`, right-click, **Extract All**, open the folder and double-click
`vector.exe` (SmartScreen may show the same warning). Keep the whole folder together.

## Android

1. On the phone, download `Vector-…-android.apk` (open this page in the phone's browser).
2. Tap the downloaded file. Android says your phone **is not allowed to install unknown apps from this source**.
   Tap **Settings**, turn on **Allow from this source**, then go back and tap **Install**. This is asked once per
   browser.
3. Google Play Protect may say it **doesn't recognise the developer** or offer to **scan the app**. Tap
   **More details**, then **Install anyway** (or let it scan; it finds nothing).

If the file name ends in `-TEST-debug-signed.apk`, it is a test build: it works, but a later real release cannot
update it in place (uninstall it first).

Google is rolling out "developer verification" for apps installed this way: it started on 2026-09-30 in Brazil,
Indonesia, Singapore and Thailand and expands worldwide in 2027. Before it reaches the US, Vector will be registered
in Google's free Android Developer Console (the free hobbyist account allows up to 20 devices), so these files keep
installing.

## Mac

1. Download `Vector-…-macos.dmg` and open it. Drag **Vector** onto **Applications**.
2. Open Vector from Applications. macOS says **Apple could not verify "Vector" is free of malware** (older macOS:
   **"Vector" can't be opened because Apple cannot check it for malicious software**). Click **Done** or **OK**
   (not "Move to Bin").
3. Open **System Settings**, then **Privacy & Security**, scroll down to the line about Vector and click
   **Open Anyway**, then confirm with your password. After that it opens normally.

The same file and steps work on Apple-chip and Intel Macs (macOS 12 or newer). If the Mac instead says **"Vector
is damaged and can't be opened"**, the file is fine; open the Terminal app, paste
`xattr -dr com.apple.quarantine /Applications/Vector.app`, press Return, and open Vector again.

(On macOS 14 or older the quickest way: in Applications, right-click Vector, choose **Open**, then click **Open**
in the message. That message only offers "Show in Finder" and "OK" when Vector is opened by double-click.) Removing the warning
completely needs Apple notarization, which costs $99 a year (see below).

## iPhone and iPad

Not available as a free download. See "What costs money".

---

## Making a new release (Beckett)

From the `vector` folder, on the `main` branch, with everything merged:

```
git tag v2.1.0
git push origin v2.1.0
```

GitHub then builds every file (about 20 to 30 minutes; watch the **Actions** tab) and publishes a release with them.
Use a new, higher number each time (`v2.1.1`, `v2.2.0`, ...). Every pull request also builds all the files as a test,
without publishing them: open the run in the Actions tab and download them under "Artifacts".

### The Android release key

Android only updates an app if the new APK is signed with the **same key** as the old one, so the key must never be
lost or shared. It is kept in two places, never in git:

1. GitHub's encrypted secrets for this repository: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
   `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` (Settings, Secrets and variables, Actions).
2. An offline copy that Beckett keeps (a USB stick or a password manager): the `.jks` file and its passwords.

Without the secrets the build still works, but the APK is signed with a throwaway test key and named
`-TEST-debug-signed.apk`.

---

## A web app? (research, 2026-11-30)

The plan asked whether club members could open Vector in a browser with nothing to install. Short answer:
**not with this app. Skip the web app for now; a tiny viewer page on the ground node is the better idea later.**

- **A normal hosted web app (GitHub Pages) cannot work at the field.** A page from a secure `https://` address is not
  allowed to open the ground node's plain `ws://192.168.4.1:81` connection, and there is no internet at the field
  anyway.
- **Serving the Flutter app from the ground node itself** (plain `http://` on its own Wi-Fi, so `ws://` is allowed)
  was measured on 2026-11-30: `flutter build web` succeeds, but a phone must load about **4.5 MB compressed** before
  anything shows (1.5 MB app code, 2.9 MB CanvasKit drawing engine), plus fonts that Flutter fetches from Google's
  servers by default (they would have to be bundled). The XIAO ESP32-S3 has 8 MB of flash shared with its firmware,
  so it would just about fit, but a small board's Wi-Fi sending 4.5 MB to several phones at once would take tens of
  seconds each. And in a browser the app cannot save flights (it uses files), and "Use my location" needs a secure
  page, so both would have to be switched off for a web version.
- **Better later:** after the ground-node firmware (task 20) works, add a small hand-written viewer page to it (tens
  of KB): live altitude, speed, phase, the STALE/LOST warning and distance and bearing to the rocket. That matches the
  brief's "read-only viewers on the same Wi-Fi", loads in a second on any phone, and needs the club reviewer's OK like
  the rest of the firmware. **Decision (Beckett, 2026-11-30): skip the web app for now.** The viewer page can be
  looked at again after task 20.

## What costs money (listed, not done)

- **iPhone and iPad:** a free Apple account only lets the owner run a self-built app from Xcode, for 7 days at a time,
  on at most 3 apps. TestFlight and the App Store need the Apple Developer Program, $99 a year.
- **Google Play:** a one-time registration fee. (The APK above is free and works without Play.)
- **Mac without the warning:** Apple notarization, part of the same $99 a year programme.
- **Windows without the SmartScreen warning:** a code-signing certificate, hundreds of dollars a year. The SignPath
  Foundation signs open-source projects for free; Vector's eligibility has not been checked yet.
- **Flathub** (Vector in GNOME Software's catalogue) is free but needs a review; the `.flatpak` file works meanwhile.
