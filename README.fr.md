# Max TV

[English](README.md) · [Historique](CHANGELOG.md) · [Contribution](CONTRIBUTING.md) · [Sécurité](SECURITY.md) · [Confidentialité](PRIVACY.md)

Max TV est un lecteur IPTV libre développé avec Flutter et Dart. Il organise le direct, les films et les séries issus de vos playlists M3U/M3U8 et de vos profils Xtream Codes. La bibliothèque démarre vide. Utilisez des sources auxquelles vous êtes autorisé à accéder.

<img src="docs/android-home.png" width="320" alt="Accueil de Max TV sur un émulateur Android">

[Windows en mode sombre](docs/windows-sombre.png) · [Windows en mode clair](docs/windows-clair.png)

## Fonctionnalités

- Import de playlists M3U/M3U8 par URL ou fichier local.
- Gestion de plusieurs profils Xtream Codes avec direct, films, séries, épisodes et programmes actuel et suivant du guide XMLTV.
- Recherche dans le catalogue, navigation par catégorie et favoris.
- Lecture en plein écran, sélection des pistes audio, des sous-titres et de la qualité disponibles, et import de sous-titres SRT ou VTT.
- Reprise des films et des épisodes et reconnexion automatique après une interruption.
- Thèmes clair et sombre. Profils, favoris et historique de lecture conservés dans un catalogue local chiffré.

## Plateformes

| Plateforme | Validation |
| --- | --- |
| Windows x64 | Testé sous Windows 11, avec lecture et cycle d’installation et de désinstallation Inno Setup |
| Android | Catalogue et lecture testés sur un émulateur API 37. L’APK signé reste à tester sur un appareil physique |
| Linux x64 | Cible de compilation configurée. La validation de la compilation et du bureau fait l’objet d’un suivi distinct |

[Rapport de validation](docs/validation-beta-1.md) · [GitHub Actions](https://github.com/max6nce/max-tv/actions/workflows/beta.yml)

## Installation

Ce dépôt fournit le code source. Lorsque les téléchargements de la bêta seront disponibles, utilisez `Max-TV-Setup.exe` sous Windows x64 ou l’APK signé sous Android. L’APK Release non signé issu d’une compilation locale doit être signé pour être installé. Pour essayer l’application dès maintenant, clonez le dépôt et lancez-la depuis les sources.

```sh
git clone https://github.com/max6nce/max-tv.git
cd max-tv
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
flutter run -d <identifiant-appareil>
```

Utilisez Flutter 3.50.4 avec Dart 3.14.4. Choisissez un identifiant affiché par Flutter. Sur ordinateur, utilisez `windows` ou `linux` sur l’hôte correspondant.

## Compilation et tests

| Cible | Prérequis | Commande |
| --- | --- | --- |
| Windows | Visual Studio avec la charge de travail Développement Desktop en C++, CMake et le SDK Windows | `flutter build windows --release` |
| Android | SDK Android 35 et 36, Build Tools 36.0.0, NDK 28.2.13676358 et CMake 3.22.1 | `flutter build apk --debug` |
| Linux | Clang, CMake, Ninja, GTK 3, libmpv, libepoxy, libsecret et un service de secrets actif | `flutter build linux --release` |

```sh
flutter analyze
flutter test
```

Le [guide détaillé](docs/guide.fr.md) documente les paquets Linux, les tests d’intégration et les commandes de lecture. Le [guide de distribution](docs/distribution.md) couvre la signature Android et l’installateur Windows.

## Licence

Max TV et ses illustrations originales sont sous licence GNU General Public License, version 3 uniquement. Les composants tiers conservent leurs licences. [GPLv3](LICENSE) · [Inventaire Dart](docs/licenses-dart.tsv) · [Inventaire Android](docs/licenses-android.tsv)
