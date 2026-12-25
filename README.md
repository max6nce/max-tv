# Max TV

[Français](README.fr.md) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Privacy](PRIVACY.md)

Max TV is an open-source IPTV player built with Flutter and Dart. It organizes live channels, films, and series from your own M3U/M3U8 playlists and Xtream Codes profiles. The library starts empty. Use sources you are authorized to access.

![Max TV home screen on Windows 11 in dark mode](docs/windows-sombre.png)

[Windows light mode](docs/windows-clair.png) · [Android home screen](docs/android-home.png)

## Features

- Import M3U/M3U8 playlists from a URL or a local file.
- Manage multiple Xtream Codes profiles with live TV, films, series, episodes, and the XMLTV now-and-next guide.
- Search the catalog, browse categories, and save favorites.
- Play video in full screen, choose the available audio, subtitle, and quality tracks, and load local SRT or VTT subtitles.
- Resume films and episodes and reconnect automatically after playback interruptions.
- Use light and dark themes. Profiles, favorites, and playback history are stored in an encrypted local catalog.

## Platforms

| Platform | Validation |
| --- | --- |
| Windows x64 | Tested on Windows 11, including playback and the Inno Setup install and uninstall cycle |
| Android | Catalog and playback tested on an API 37 emulator. The signed build still needs a physical-device test |
| Linux x64 | Release build and catalog integration tests passed on Ubuntu 24.04 in CI |

[Validation report](docs/validation-beta-1.md) · [GitHub Actions](https://github.com/max6nce/max-tv/actions/workflows/beta.yml)

## Download

Use the `v0.1.0-beta.1` prerelease for testing on Windows and Android.

| Platform | Download | Installation |
| --- | --- | --- |
| Windows x64 | [Max-TV-Setup.exe](https://github.com/max6nce/max-tv/releases/download/v0.1.0-beta.1/Max-TV-Setup.exe) | Run the installer and open Max TV from the Start menu. |
| Android | [Signed Release APK](https://github.com/max6nce/max-tv/releases/download/v0.1.0-beta.1/Max-TV-0.1.0-beta.1-android-signed.apk) | Open the APK on your device. If a debug version is installed, save your provider settings before removing it. Android requires the same signing certificate for an update. |

Linux remains available to build from source. Max TV uses FFmpeg under LGPLv3 or later. [Video sources](https://github.com/max6nce/max-tv/releases/download/v0.1.0-beta.1/Max-TV-native-sources.zip) · [Licenses and library replacement](docs/native-video.md)

[Release notes](https://github.com/max6nce/max-tv/releases/tag/v0.1.0-beta.1) · [SHA-256 checksums](https://github.com/max6nce/max-tv/releases/download/v0.1.0-beta.1/SHA256SUMS.txt) · [Platform setup and prerequisites](docs/guide.fr.md#préparation)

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
