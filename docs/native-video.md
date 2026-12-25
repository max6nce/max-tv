# Max TV v0.2.0-beta.1 · Native video sources and replacement

Max TV is GPL-3.0-only. This software uses FFmpeg under LGPL-3.0-or-later.
The [release page](https://github.com/max6nce/max-tv/releases/tag/v0.2.0-beta.1)
offers the application source, the native sources, build scripts and notices
alongside the Windows and Android binaries, free of charge. Keep those
downloads available together. The Linux build uses system libmpv.

[Source URLs and SHA-256 lock](../tool/video-lock.json) ·
[Component notices](third-party/native-video.txt) ·
[GPLv3](../LICENSE) · [LGPLv3](third-party/LGPL-3.0.txt) ·
[LGPLv2.1](third-party/LGPL-2.1.txt)

## Scope and license choices

The table describes the reviewed builds. The lock identifies each archive and
the individual Android and ANGLE binaries. Windows DLLs built locally have
per-build hashes in `.dart_tool/video/runtime.json`. The separately linked
libraries keep their licenses. We use the later-version option for LGPL-2.1+
components in the GPLv3 combination. The permissive licenses below allow
this distribution with their notices and conditions preserved.

| Component | Windows x64 | Android arm64-v8a, armeabi-v7a and x86_64 | License used |
| --- | --- | --- | --- |
| mpv | [0.42.0](https://github.com/mpv-player/mpv/tree/b0841e8c4d156b8403dc1876c4cbd9011eb583f3), `libmpv-2.dll`, `-Dgpl=true` | [78d43740](https://github.com/mpv-player/mpv/tree/78d43740f52db817d98bcf24fb30a76ab6fa13ff), `libmpv.so`, `-Dgpl=false` | Windows GPL-2.0-or-later under GPLv3, Android LGPL-2.1-or-later |
| FFmpeg | [8.1.4](https://ffmpeg.org/releases/ffmpeg-8.1.4.tar.xz), avcodec 62, avformat 62, avfilter 11, avutil 60, swscale 9, swresample 6 | [6.0](https://ffmpeg.org/releases/ffmpeg-6.0.tar.xz) with upstream Android DASH and HLS patches | LGPL-3.0-or-later for both, `--disable-gpl --disable-nonfree --enable-version3` |
| libass | 0.17.4 | 0.17.1 | ISC |
| FreeType | 2.13.0 | 2.13.0 | FreeType License, with bundled zlib 1.2.13 under zlib terms |
| FriBidi | 1.0.12 | 1.0.12 | LGPL-2.1-or-later |
| HarfBuzz | 7.2.0 | 7.2.0 | MIT-style, see component notices |
| libplacebo | 7.387.0, `275f7dea`, fast_float `97b54ca9`, Vulkan-Headers `74d8a6cb` | — | LGPL-2.1-or-later, fast_float MIT, Khronos Apache-2.0, json.h public domain |
| ANGLE | 2.1.18844, [2693b03eba82](https://github.com/google/angle/tree/2693b03eba82a424a19febaacaab4115a45b7682), libEGL and libGLESv2 | — | [BSD-style](third-party/angle.txt) |
| dav1d | — | 1.2.0 | BSD-2-Clause |
| libxml2 | — | 2.10.3 | MIT-style |
| Mbed TLS | — | 3.4.0 | Apache-2.0 |
| Media Kit Android helper | — | [42054e5d](https://github.com/media-kit/media-kit-android-helper/tree/42054e5d479f39ccbb0ae604862e2bcaf59b74c2) | MIT |

Portions of this software are copyright © 2023 The FreeType Project
(www.freetype.org). All rights reserved. See the [FreeType terms](third-party/native-video.txt).
The Flutter plugins media_kit, media_kit_video and the platform packages use
the MIT license. Their exact versions and source notice hashes are in the
[Dart inventory](licenses-dart.tsv) and `pubspec.lock`. See also the
[LLVM](third-party/llvm.txt) and [MinGW runtime](third-party/mingw.txt)
notices for compiler support code, the [mpv Windows](third-party/windows-mpv.txt)
and [mpv Android](third-party/android-mpv.txt) exceptions, and the FFmpeg
[Windows](third-party/ffmpeg-windows.txt) and [Android](third-party/ffmpeg-android.txt)
license inventories. The switches and dependency closure matter for FFmpeg.
The build excludes GPL and nonfree codecs from FFmpeg.

## Replacing or modifying the libraries

You may modify and relink the libraries, and reverse engineer the combined
work to debug your modifications. Max TV adds no restriction on these
activities. Keep copyright and license texts, identify your modifications
and dates, and supply corresponding source, build scripts and installation
instructions with any binary redistribution. The checks in the packaging
tools protect the official artifact inventory. The application does not
enforce those hashes at runtime.

We supply application and library source for rebuilding and relinking under
[LGPLv3 §4(d)(0)](https://spdx.org/licenses/LGPL-3.0-only.html) and
[GPLv3 §6(d)](https://spdx.org/licenses/GPL-3.0-only.html). This also covers
the static parts inside Android libmpv. Merely replacing libmpv without
the source for the code inside it would not allow modification of those
parts. See [FFmpeg distribution guidance](https://ffmpeg.org/legal.html).

### Windows

1. Run `flutter pub get --enforce-lockfile` in the application source.
   Use a short Windows x64 path without spaces, Python 3.12 or later and
   Git for Windows installed under Program Files. Run
   `python tool/windows_video.py` once in a clean checkout. For offline
   source reuse, copy the corresponding source archives from the native ZIP
   to `.dart_tool/video/` first. The tool fetches the pinned build tools
   separately and uses pip for the Meson toolchain.
2. The script compiles shared libraries and uses a static C++ runtime for
   libplacebo and avfilter. FFmpeg's VERSION is renamed to avoid a Windows
   C++ header collision, the version is supplied to make and the generated
   configuration omits personal paths. Max TV changed the default of
   `flatten-editions` in mpv's `options/options.c` to true on 2026-12-24 so
   media_kit sees every HLS variant. The complete change is applied by
   `configure_mpv()` in the included script. Source edits can be made in the
   extracted trees. Rebuild that component with the commands in
   [windows_video.py](../tool/windows_video.py) using the same environment.
3. Close Max TV. Copy the application directory, then replace the matching
   DLLs beside `max_tv.exe` with ABI-compatible x64 builds. Keep the DLL
   names, mpv client API 2, rendering API and required exports. Replace the
   matching dependency set together if ABI versions change. Run the copy
   and test playback. No signature or installer is needed to run it.
4. To rebuild the whole application, put the DLLs in `.dart_tool/video/runtime`
   and run `flutter build windows --release`. The stock media_kit plugin
   downloads its SDK for import libraries and headers. Its old mpv runtime,
   SwiftShader, Vulkan loader, standalone zlib and D3D compiler are excluded.
   The two ANGLE DLLs from the [v1.0.1 archive](https://github.com/alexmercerind/flutter-windows-ANGLE-OpenGL-ES/releases/tag/v1.0.1)
   are identified by their embedded revision and locked hashes. Windows
   provides Direct3D and SChannel. No claim is made about unused DLLs.

### Android

1. In the application source build an unsigned APK using the commands in
   [distribution.md](distribution.md). Keep your own copy of this build.
   The published APK uses the [default v1.1.7 recipe](https://github.com/media-kit/libmpv-android-video-build/tree/fe8c3ac1a91c09aa6fb1deccbc833f1bafa54768).
   Each ABI's two native video files match the corresponding default JAR.
2. To rebuild libmpv, unpack `Max-TV-native-sources.zip` in a new directory
   on a Linux build host. Install the Android SDK, NDK 25.2.9519653, Java 17,
   build-essential, autoconf, automake, libtool, pkg-config, Meson, Ninja,
   NASM, Python 3.12 or later and patch. Set `ANDROID_HOME`. Run
   `bash tool/android_video.sh prepare`. Edit the sources under
   `android-work/buildscripts/deps`, then run `bash tool/android_video.sh build`.
   The helper applies the upstream patches for the default flavor, avoids
   unused downloads and builds only the Mbed TLS libraries. The archive
   omits Mbed TLS test credentials. To replace the JNI helper too, build
   its included CMake project under `deps/media-kit-android-helper/app/src/main/cpp`
   with the Android NDK and place its shared object in the same ABI folders.
3. Supply `replacement/<abi>/libmpv.so` for all three ABIs. The helper
   `libmediakitandroidhelper.so` is optional per ABI. In the Max TV source
   directory run the following with Android Build Tools 36.0.0 on PATH.

```sh
python tool/relink_android.py build/app/outputs/flutter-apk/app-release.apk /path/to/replacement modified-unsigned.apk
apksigner sign --ks /path/outside/repository/your-keystore.p12 --out modified.apk modified-unsigned.apk
apksigner verify --verbose modified.apk
adb install modified.apk
```

Use your own signing identity and an isolated device or emulator. Android
does not permit an update signed by a different identity. Removing an
existing installation erases local data. The Max TV private key is never
needed for a personal rebuild. ARM libraries were checked for packaging,
not run on physical devices.

### Linux

The Ubuntu 24.04 x64 package uses the system libmpv and FFmpeg. Install
libmpv2 and its dependencies through the OS package manager. The player
loads the installed shared libraries at runtime. Replace them with compatible
builds through the package manager and restart Max TV. The archive includes
the app, Flutter, plugins, SQLite, their notices and the D-Bus plugin sources.
