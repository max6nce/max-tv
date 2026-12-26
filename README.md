# Max TV

[Français](README.fr.md) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Privacy](PRIVACY.md)

Max TV is an open-source IPTV player built with Flutter and Dart. It organizes live channels, films, and series from your own M3U/M3U8 playlists and Xtream Codes profiles. The library starts empty. Use sources you are authorized to access.

![Max TV home screen on Windows 11 in dark mode](docs/windows-sombre.png)

[Windows light mode](docs/windows-clair.png) · [Android home screen](docs/android-home.png)

## Features

- Import M3U/M3U8 playlists from a URL or a local file.
- Manage multiple Xtream Codes profiles with live TV, films, series, episodes, and the XMLTV now-and-next guide.
- Search the catalog globally across channels, films, and series, browse categories, and save favorites.
- Play video in full screen or Picture-in-Picture, choose the available audio, subtitle, and quality tracks, and load local SRT or VTT subtitles.
- Resume films and episodes exactly, continue to the next episode automatically, and reconnect after playback interruptions.
- Follow the current playback in the "Continue watching" tab with posters and progress bars.
- Create several user profiles, each with its own favorites and watch history.
- Use light, dark, and system themes with customizable accent colors.
- Switch between French and English, or follow the system language.
- Use the same APK on Android mobile, Android TV, and Google TV, with full remote-control navigation.
- Profiles, favorites, and playback history are stored in an encrypted local catalog. No ads and no telemetry.

## Platforms

| Platform | Validation |
| --- | --- |
| Windows x64 | Tested on Windows 11, including playback and the Inno Setup install and uninstall cycle |
| Android, Android TV, Google TV | Catalog and playback tested on an API 37 emulator. The same APK covers mobile and TV. The signed build still needs a physical-device test |
| Linux x64 | Release build and catalog integration tests passed on Ubuntu 24.04 in CI |

[Validation report](docs/validation-beta-1.md) · [GitHub Actions](https://github.com/max6nce/max-tv/actions/workflows/beta.yml)

## Download

Use the `v0.2.0-beta.1` prerelease for testing on Windows and Android.

| Platform | Download | Installation |
| --- | --- | --- |
| Windows x64 | [Max-TV-Setup.exe](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-Setup.exe) | Run the installer and open Max TV from the Start menu. |
| Android, Android TV, Google TV | [Signed Release APK](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-0.2.0-beta.1+3-android-signed.apk) | Open the APK on your device. If a debug version is installed, save your provider settings before removing it. Android requires the same signing certificate for an update. |
| Linux x64 | [TAR archive](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-0.2.0-beta.1+3-linux-x64.tar.gz) | Extract with permissions preserved and run `./max_tv`. The session needs libmpv, GTK, and a secrets service. |

Data from v0.1.0-beta.1 is migrated automatically: playlists, favorites, and resume positions move to the main profile.

Max TV uses FFmpeg under LGPLv3 or later. [Video sources](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-native-sources.zip) · [Licenses and library replacement](docs/native-video.md)

[Release notes](https://github.com/max6nce/max-tv/releases/tag/v0.2.0-beta.1) · [SHA-256 checksums](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/SHA256SUMS.txt) · [Platform setup and prerequisites](docs/guide.fr.md#préparation)

## Run from source

```sh
git clone https://github.com/max6nce/max-tv.git
cd max-tv
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
# Windows x64 only, once per clean checkout
python tool/windows_video.py  # Windows only
flutter run -d <device-id>
```

Use Flutter 3.50.4 with Dart 3.14.4. Choose the device ID listed by Flutter. Use `windows` or `linux` on the corresponding desktop host.

## Build and test

| Target | Requirements | Command |
| --- | --- | --- |
| Windows | Python 3.12+, pip, Git for Windows, Visual Studio with Desktop development with C++, CMake, and the Windows SDK | `flutter build windows --release` |
| Android | Android SDK Platforms 35 and 36, Build Tools 36.0.0, NDK 28.2.13676358, and CMake 3.22.1 | `flutter build apk --debug` |
| Linux | Clang, CMake, Ninja, GTK 3, libmpv, libepoxy, libsecret, and a Secret Service session | `flutter build linux --release` |

```sh
flutter analyze
flutter test
```

See the [detailed setup and usage guide in French](docs/guide.fr.md) for Linux packages, integration tests, and playback controls. The [distribution guide](docs/distribution.md) covers the signed Android Release APK and the Windows installer.

## License

Max TV and its original artwork are licensed under the GNU General Public License, version 3 only. Third-party components retain their own licenses. [GPLv3](LICENSE) · [Dart dependency inventory](docs/licenses-dart.tsv) · [Android dependency inventory](docs/licenses-android.tsv)
