<div align="center">

# Morpheus Updater

**Native Dart installer and updater for Morpheus Launcher.**

![Language](https://img.shields.io/badge/language-Dart-0175C2?logo=dart\&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20Linux%20%7C%20macOS-4B5563)
![Engineering Confidence: 5/10](https://img.shields.io/badge/Engineering%20Confidence-5%2F10-F9A825)

</div>

---

## 📦 About

**Morpheus Updater** is the native installer and update manager for Morpheus Launcher.

Written in Dart and compiled ahead-of-time to a single native executable, it provides a lightweight bootstrap process for Windows, Linux and macOS that can install the launcher, check for updates and start the local installation automatically.

Its graphical log window is drawn with **Dear ImGui** through a small native library embedded inside the executable, so no runtime or framework has to be installed on the user's machine.

Its main goal is to keep the Morpheus Launcher installation process as simple as possible:

```text
Start Morpheus Updater
        ↓
Relocate / self-update the updater
        ↓
Check local installation
        ↓
Check remote version
        ↓
┌──────────────────────────┐
│ Up to date               │ → Launch Morpheus
│ Update available         │ → Download update
│ First installation       │ → Install everything
│ Offline / server error   │ → Launch local version
└──────────────────────────┘
```

## ⚡ Features

* ✅ **Native AOT-compiled Dart application**
* ✅ **Windows support** (x64, ARM64 and a legacy package for Windows 7 / 8.x)
* ✅ **Linux support** (x64, ARM64 and RISC-V)
* ✅ **macOS support** (Intel and Apple Silicon)
* ✅ **Automatic first-time installation**
* ✅ **Automatic update checking**
* ✅ **Stable and beta release channels**
* ✅ **Offline fallback to the installed launcher**
* ✅ **Parallel file downloads**
* ✅ **Temporary `.part` files during downloads**
* ✅ **Automatic ZIP extraction and DMG installation**
* ✅ **Automatic launcher startup**
* ✅ **Self-relocation into the Morpheus installation directory**
* ✅ **Self-update of the updater binary**
* ✅ **Automatic shortcut / application entry creation**
* ✅ **Basic Linux dependency management**
* ✅ **Native ImGui installation log**, with console fallback

## 🔄 Update process

When Morpheus Updater starts, it checks whether a valid local installation and version file already exist.

If they do, the updater contacts the Morpheus server and compares the installed version against the latest version published for its release channel.

### Up to date

If both versions match, Morpheus Launcher is started immediately.

### Update available

If the remote version is different, the required files are downloaded and installed before starting the launcher.

### First installation

If no valid local installation exists, the updater automatically performs the initial installation.

### Offline mode

If the update server cannot be reached but a local installation is already available, the updater skips the update and starts the installed launcher instead.

This prevents a temporary network or server problem from making an existing Morpheus installation unusable.

## 📥 Installed files

The updater downloads the platform-specific Morpheus package together with the launcher components (`Launcher.jar` and `authlib-injector.jar`).

| Platform                        | Package                      |
| ------------------------------- | ---------------------------- |
| Windows x64                     | `morpheus_win_x64.zip`       |
| Windows ARM64                   | `morpheus_win_aarch64.zip`   |
| Windows 7 / 8.x                 | `morpheus_win_legacy.zip`    |
| Linux x64                       | `morpheus_tux_x64.zip`       |
| Linux ARM64                     | `morpheus_tux_aarch64.zip`   |
| macOS (Intel and Apple Silicon) | `morpheus_osx_universal.dmg` |
| Linux RISC-V                    | launcher components only     |

ZIP archives are extracted directly into the Morpheus installation directory. On macOS the DMG is mounted, the application bundle is copied with `ditto` and the quarantine attribute is removed.

Files are initially written using a temporary `.part` extension and renamed after the download has completed, only if their SHA-256 matches the one published in `/api/hashes`. A file that does not match, or that the server does not list, is deleted and the update fails: the installed version, if any, is launched instead.

> [!NOTE]
> RISC-V has no graphical frontend build: the updater installs the launcher components and runs without a window, logging to the console.

## 🧪 Release channels

Each build targets one release channel, shown in the window title:

* **Stable** — launcher packages from `/downloads/launcher/stable/`, updater from `/downloads/updater/stable/`;
* **Beta** — launcher packages from `/downloads/launcher/beta/`, updater from `/downloads/updater/beta/`.

The latest version of each channel is read from `/api/versions` (`{"stable": "…", "beta": "…"}`).

The files of each channel and their SHA-256 are read from `/api/hashes`:

```json
{
  "stable": {
    "updater":  { "windows-x64": { "url": "…", "sha256": "…" }, "windows-legacy": { … }, "linux-arm64": { … }, "macos": { … } },
    "launcher": { "Launcher.jar": { "url": "…", "sha256": "…" }, "morpheus_win_x64.zip": { … } }
  },
  "beta": { … }
}
```

The updater updates itself from the `updater` entry of its platform (`windows-<arch>`, `linux-<arch>`, or `macos` for the universal DMG). Platforms with no entry are relocated into the installation directory but do not update themselves.

The channel is chosen at compile time with the `MORPHEUS_BETA` define (see **Compiling from source** below).

## 📁 Installation directory

Morpheus Updater keeps the launcher installation inside the user's home environment.

### Windows

```text
%APPDATA%\.morpheus
```

### Linux

```text
~/.morpheus
```

### macOS

```text
~/Library/Application Support/morpheus
```

The updater copies itself into this directory and restarts from there, so subsequent launches use the installed copy.

On every start, the installed copy also checks the server for a newer updater binary (using HTTP `ETag`s, so nothing is downloaded when it has not changed), swaps it in and restarts.

## 🖥️ Desktop integration

### Windows

The updater creates a **Morpheus Launcher** shortcut on the user's desktop.

### Linux

A `.desktop` application entry is created under:

```text
~/.local/share/applications/
```

This allows Morpheus Launcher to appear in compatible desktop application menus.

A copy is placed in the user's desktop folder (`xdg-user-dir DESKTOP`, else `~/Desktop`) when it exists, marked executable and, on GNOME, trusted.

### Created once

The shortcut is created the first time the installed updater starts; a `shortcut.created` file in the installation directory records it, so a shortcut the user deletes is not brought back. Delete that file to have it created again.

### macOS

Morpheus Launcher is installed as a regular `.app` bundle and started through `open`.

The updater itself is distributed as `Morpheus-<Channel>.dmg`, holding one `Morpheus <Channel>.app` for Intel and Apple Silicon. Dart executables cannot be merged with `lipo` (the runtime locates its snapshot by file offset, which moves inside a fat binary), so `Contents/MacOS` holds both thin updaters, `morpheus_updater-x64` and `morpheus_updater-arm64`, plus a small universal launcher, `morpheus_updater` (`native/macos_launcher`), that runs the one matching the CPU. When started from the DMG, or from wherever the user copied it, the updater installs itself as a bare `morpheus_updater` binary in the installation directory, like on Linux; self-updates download the DMG again and copy out the binary for the host architecture. The `morpheus_updater.app` bundle older versions installed there is removed.

CI signs the binaries, the bundle and the DMG with a Developer ID certificate and notarizes the DMG when the repository has the `MACOS_CERTIFICATE_P12`, `MACOS_CERTIFICATE_PASSWORD`, `MACOS_SIGNING_IDENTITY`, `APPSTORE_API_KEY_P8`, `APPSTORE_API_KEY_ID` and `APPSTORE_API_ISSUER_ID` secrets; without them (for example in pull requests from forks) it falls back to an ad-hoc signature, and Gatekeeper asks users to confirm on first launch.

CI builds it with the scripts in `scripts/macos/`, which also run locally on a Mac with Xcode 26. `dart compile exe` cannot cross-compile to macOS, so each slice is built by a Dart SDK of its architecture: on a Mac of that architecture, or on Apple Silicon with an x64 Dart SDK under Rosetta (`DART=<x64 sdk>/bin/dart`):

```bash
scripts/macos/build_slice.sh [--beta]    # dist/morpheus_updater_osx_<arch>, once per architecture
scripts/macos/package_app.sh [--beta]    # build/macos/Morpheus-<Channel>.dmg
```

Locally `package_app.sh` signs with the first Developer ID Application identity of the keychain and notarizes with the notarytool keychain profile `morpheus-notary`, stored once with `xcrun notarytool store-credentials morpheus-notary`; `--no-notarize` and `--adhoc` skip those steps (`--help` for the rest).

## 🐧 Linux dependency handling

On Linux, Morpheus Updater performs basic checks for native libraries required by the launcher.

Supported package-manager families include:

* Debian / Ubuntu
* Fedora / RHEL / CentOS
* Arch / Manjaro
* openSUSE

When dependencies are missing, the updater can request elevated privileges through `pkexec` and invoke the appropriate package manager.

It also contains compatibility handling for different `libjsoncpp` versions when required by the launcher runtime.

> [!IMPORTANT]
> Automatic dependency handling is best-effort.
>
> Unsupported distributions or unusual system configurations may require manual intervention.

## 🪟 Windows behavior

On Windows, Morpheus Launcher is started independently from the updater so the installer can close without terminating the launcher.

The executable is marked as a Windows GUI application, so no additional console window is opened.

## 🎨 Interface

The installation log is rendered by a small C++ library built on **Dear ImGui**:

| Platform | Backend          |
| -------- | ---------------- |
| Windows  | Win32 + Direct3D 11 |
| Linux    | SDL3 + OpenGL    |
| macOS    | SDL3 + Metal     |

The library is embedded into the executable at build time, extracted on first start into the installation's `lib` folder and loaded through Dart FFI.

If the library is not available or cannot be loaded, the updater keeps working and writes its log to the console instead.

## 🧠 Engineering confidence

**5/10 — Thoroughly tested AI-written utility**

Morpheus Updater was implemented entirely with AI assistance.

The application has been tested across its intended installation and update workflow and is covered by an automated test suite, but it is still software that has to deal with many environments that cannot all be reproduced.

An updater interacts with the filesystem, network, operating-system APIs, package managers, native graphics backends and external launcher components. Because of this, unexpected environments or edge cases can still produce bugs or incorrect behavior even when the normal workflow has been validated.

The score therefore reflects the **engineering process, code ownership, platform complexity and remaining uncertainty around uncommon failure cases**.

It does not mean that the updater is known to be unreliable; it means that the project does not claim complete absence of bugs or platform-specific malfunctions.

## ⚠️ Reliability and limitations

Morpheus Updater is designed to fail gracefully where possible, but no installer or updater can guarantee compatibility with every system configuration.

Potential issues can include:

* interrupted or corrupted downloads;
* filesystem permission problems;
* antivirus or security software interference;
* unsupported Linux distributions;
* missing system utilities;
* unusual home-directory configurations;
* package-manager failures;
* incompatible native libraries or graphics drivers;
* desktop environments that do not use standard `.desktop` entries;
* server-side availability problems.

Existing installations can still be launched when the remote version check fails, provided the local launcher installation remains valid.

## 🔐 Privileges

The updater itself does not normally need to run as administrator or root.

On Linux, elevated privileges can be requested through `pkexec` when system packages or compatibility symlinks need to be installed.

Users should review privilege prompts before accepting them.

## ⚙️ Compiling from source

### Requirements

* **Dart SDK 3.14** or newer (the Windows 7 / 8.x updater is the exception, see below);
* **CMake 3.24** or newer;
* a **C++20 compiler**:

  * Visual Studio 2022 (MSVC) on Windows;
  * GCC or Clang on Linux;
  * Xcode command-line tools on macOS;
* on Linux, the SDL3 build dependencies:

```bash
sudo apt-get install libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev libxtst-dev \
  libxkbcommon-dev libwayland-dev wayland-protocols libegl1-mesa-dev libgl1-mesa-dev libgles2-mesa-dev libdrm-dev libgbm-dev libdbus-1-dev libudev-dev
```

Dear ImGui and SDL3 are downloaded automatically by CMake.

### Build

```bash
git clone https://github.com/MorpheusLauncher/Morpheus-Updater-Dart.git
cd Morpheus-Updater-Dart
dart pub get

# Build the native UI library and embed it into the Dart sources
dart run tool/build_ui.dart --embed

# Compile the updater (add -DMORPHEUS_BETA=false for the stable channel)
dart compile exe bin/morpheus_updater.dart -o morpheus_updater

# Windows only: hide the console window
dart run tool/windows_gui_subsystem.dart morpheus_updater.exe
```

> [!WARNING]
> `--embed` writes the whole native library into `lib/src/generated/ui_library.g.dart`.
>
> Do not commit it: run `dart run tool/embed_assets.dart` to restore the stub before committing. The test suite fails if the stub is missing.

### Windows 7 / 8.x

Dart 3.3 is the last SDK whose programs run on Windows 7 and 8.x, so CI builds one more updater, `morpheus_updater_win_legacy.exe`, from the same sources with Dart 3.3.4 (`LEGACY_DART_SDK` in `.github/workflows/build.yml`); the server publishes it under the `windows-legacy` key of `/api/hashes`, which is the one an updater running on those systems asks for. Every other updater is built with the current stable SDK.

That job rewrites `pubspec.yaml` to accept the old SDK and lets pub pick older packages. The sources are then compiled as Dart 3.3, so they must not use newer syntax (null-aware elements, wildcard variables, dot shorthands, digit separators): the job fails if they do.

### Tools

| Command                                        | Purpose                                                        |
| ---------------------------------------------- | -------------------------------------------------------------- |
| `dart run tool/build_ui.dart`                  | Builds `native/` into `build/native/out` (`--help` for options) |
| `dart run tool/embed_assets.dart`              | Regenerates `lib/src/generated/` from `assets/`                |
| `dart run tool/windows_gui_subsystem.dart`     | Marks a Windows executable as a GUI application                |

### Development

Running the updater with `dart run` uses the library built in `build/native/out` when the `MORPHEUS_UI_LIBRARY` environment variable points at it, so the native code can be changed without re-embedding it:

```bash
dart run tool/build_ui.dart
MORPHEUS_UI_LIBRARY=build/native/out dart run bin/morpheus_updater.dart
```

IntelliJ IDEA users can use the shared **Morpheus Updater** run configuration, which does both steps.

> [!CAUTION]
> Running the updater from source performs a real installation and update in the Morpheus installation directory.

### Tests

```bash
dart test                # full suite
dart test -x process     # skip the slower tests that spawn the tools
```

## 🗂️ Project structure

```text
bin/morpheus_updater.dart   entry point: relocation → GUI → update → launch
lib/src/core/               shared by every OS: host, installation directory, build config, log
lib/src/net/                server: HTTP downloads with SHA-256 check, /api/versions, /api/hashes
lib/src/update/             update flow: version check, downloads, install, self-update, launch
lib/src/ui/                 GUI entry point (gui.dart) and FFI bindings
lib/src/platforms/windows/  Win32 bindings, hidden processes, desktop .lnk
lib/src/platforms/linux/    distro detection, dependencies, libjsoncpp symlinks, .desktop entry
lib/src/platforms/macos/    DMG mounting, UI helper process
native/                     ImGui window: layout and theme in src/ui.cpp
tool/                       build, embedding and packaging tools
scripts/macos/              macOS updater slices and the signed, notarized DMG
test/                       test suite
```

## 🛠️ Built with

Morpheus Updater uses Dart together with:

* **Dear ImGui** — native graphical interface;
* **Direct3D 11 / SDL3 + OpenGL / SDL3 + Metal** — platform rendering backends;
* **dart:ffi** and **package:ffi** — bridge between Dart and the native UI;
* **archive** — launcher archive extraction;
* **path** — cross-platform path handling.

## 🔗 Morpheus Launcher

Morpheus Updater exists as part of the wider **Morpheus Launcher** ecosystem.

Its responsibility is limited to installation, updating and starting the launcher.

The Minecraft launch logic itself remains in Morpheus Launcher and its graphical frontend.

## 🧪 Project status

The updater has been tested for its intended workflow, but should still be treated as software that can encounter unforeseen system-specific bugs.

If an update fails unexpectedly, keep a copy of important local data and report the environment, operating system and error shown by the updater.

## Warranty

> [!CAUTION]
> This software is provided **as-is**, without warranty of any kind.
>
> Although the updater has been tested, complete absence of bugs, installation failures or platform-specific problems is not guaranteed.

---

<div align="center">

**Install. Update. Launch.**

</div>
