# Max TV

[English](README.md) · [Historique](CHANGELOG.md) · [Contribution](CONTRIBUTING.md) · [Sécurité](SECURITY.md) · [Confidentialité](PRIVACY.md)

Max TV est un lecteur IPTV libre développé avec Flutter et Dart. Il organise le direct, les films et les séries issus de vos playlists M3U/M3U8 et de vos profils Xtream Codes. La bibliothèque démarre vide. Utilisez des sources auxquelles vous êtes autorisé à accéder.

<img src="docs/android-home.png" width="320" alt="Accueil de Max TV sur un émulateur Android">

[Windows en mode sombre](docs/windows-sombre.png) · [Windows en mode clair](docs/windows-clair.png)

## Fonctionnalités

- Import de playlists M3U/M3U8 par URL ou fichier local.
- Gestion de plusieurs profils Xtream Codes avec direct, films, séries, épisodes et programmes actuel et suivant du guide XMLTV.
- Recherche globale parmi les chaînes, films et séries, navigation par catégorie et favoris.
- Lecture en plein écran ou en incrustation Picture-in-Picture, sélection des pistes audio, des sous-titres et de la qualité disponibles, et import de sous-titres SRT ou VTT.
- Reprise exacte des films et des épisodes, enchaînement automatique de l’épisode suivant et reconnexion après une interruption.
- Onglet « En cours de visionnage » avec affiches, barres de progression et retrait d’un contenu.
- Plusieurs profils utilisateurs avec favoris et historiques indépendants.
- Thèmes clair, sombre et système, avec couleurs d’accent personnalisables.
- Français et anglais intégrés, ou langue du système détectée automatiquement.
- Un seul APK pour Android mobile, Android TV et Google TV, avec une navigation complète à la télécommande.
- Profils, favoris et historique de lecture conservés dans un catalogue local chiffré. Aucune publicité et aucune télémétrie.

## Plateformes

| Plateforme | Validation |
| --- | --- |
| Windows x64 | Testé sous Windows 11, avec lecture et cycle d’installation et de désinstallation Inno Setup |
| Android, Android TV, Google TV | Catalogue et lecture testés sur un émulateur API 37. Le même APK couvre le mobile et la TV. L’APK signé reste à tester sur un appareil physique |
| Linux x64 | Compilation Release et tests d’intégration du catalogue réussis en CI sur Ubuntu 24.04 |

[Rapport de validation](docs/validation-beta-1.md) · [GitHub Actions](https://github.com/max6nce/max-tv/actions/workflows/beta.yml)

## Téléchargement

La préversion `v0.2.0-beta.1` est destinée aux essais sous Windows et Android.

| Plateforme | Téléchargement | Installation |
| --- | --- | --- |
| Windows x64 | [Max-TV-Setup.exe](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-Setup.exe) | Lancez l’installateur, puis ouvrez Max TV depuis le menu Démarrer. |
| Android, Android TV, Google TV | [APK Release signé](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-0.2.0-beta.1+3-android-signed.apk) | Ouvrez l’APK sur l’appareil. Si une version de débogage est installée, conservez vos paramètres fournisseur avant de la retirer. Android exige le même certificat pour une mise à jour. |
| Linux x64 | [Archive TAR](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-0.2.0-beta.1+3-linux-x64.tar.gz) | Extrayez en conservant les permissions puis lancez `./max_tv`. La session doit disposer de libmpv, GTK et d’un service de secrets. |

Les données de la v0.1.0-beta.1 sont migrées automatiquement : playlists, favoris et reprises passent dans le profil principal.

Max TV utilise FFmpeg sous LGPLv3 ou ultérieure. [Sources vidéo](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/Max-TV-native-sources.zip) · [Licences et remplacement des bibliothèques](docs/native-video.md)

[Notes de version](https://github.com/max6nce/max-tv/releases/tag/v0.2.0-beta.1) · [Sommes SHA-256](https://github.com/max6nce/max-tv/releases/download/v0.2.0-beta.1/SHA256SUMS.txt) · [Préparation et prérequis](docs/guide.fr.md#préparation)

## Lancement depuis les sources

```sh
git clone https://github.com/max6nce/max-tv.git
cd max-tv
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
# Windows x64 uniquement, une fois par dossier de travail propre
python tool/windows_video.py  # Windows uniquement
flutter run -d <identifiant-appareil>
```

Utilisez Flutter 3.50.4 avec Dart 3.14.4. Choisissez un identifiant affiché par Flutter. Sur ordinateur, utilisez `windows` ou `linux` sur l’hôte correspondant.

## Compilation et tests

| Cible | Prérequis | Commande |
| --- | --- | --- |
| Windows | Python 3.12+, pip, Git for Windows, Visual Studio avec la charge de travail Développement Desktop en C++, CMake et le SDK Windows | `flutter build windows --release` |
| Android | SDK Android 35 et 36, Build Tools 36.0.0, NDK 28.2.13676358 et CMake 3.22.1 | `flutter build apk --debug` |
| Linux | Clang, CMake, Ninja, GTK 3, libmpv, libepoxy, libsecret et un service de secrets actif | `flutter build linux --release` |

```sh
flutter analyze
flutter test
```

Le [guide détaillé](docs/guide.fr.md) documente les paquets Linux, les tests d’intégration et les commandes de lecture. Le [guide de distribution](docs/distribution.md) couvre la signature Android et l’installateur Windows.

## Licence

Max TV et ses illustrations originales sont sous licence GNU General Public License, version 3 uniquement. Les composants tiers conservent leurs licences. [GPLv3](LICENSE) · [Inventaire Dart](docs/licenses-dart.tsv) · [Inventaire Android](docs/licenses-android.tsv)
