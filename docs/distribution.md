# Préparer une bêta Max TV

## Périmètre et CI

Le workflow `.github/workflows/beta.yml` s’exécute sur demande, sur les
pull requests et sur les push vers `main` ou `master`. Aucun droit d’écriture
sur le dépôt, secret de publication, tag, déploiement ou GitHub Release
n’est prévu. Rien ne part de cet espace local automatiquement.

Les trois jobs utilisent Flutter 3.50.4, Python 3.12 et le verrou
`pubspec.lock`. Chacun contrôle les licences, la mise en forme, l’analyse
statique, les tests Flutter et le parcours M3U/Xtream simulé avant de compiler
la version Release. Les tests de lecture nécessitant des flux externes restent
séparés de la CI. Le README donne les commandes pour les rejouer.

| Cible | Environnement et contrôles spécifiques | Fichiers dans `dist/` |
| --- | --- | --- |
| Android | Ubuntu 24.04, JDK 21, émulateur API 35 x86_64, signature jetable | APK universel non signé et ZIP des notices |
| Windows | Windows Server 2022 x64, compilation et essai de l’installateur Inno Setup | `Max-TV-Setup.exe` et ZIP portable |
| Linux | Ubuntu 24.04 x64, Xvfb, D-Bus et trousseau temporaire | TAR.GZ exécutable et ZIP des sources Max TV |

Les jobs créent les fichiers sur le runner. Seul un lancement manuel avec
`keep_artifacts` activé les conserve sept jours dans
[GitHub Actions](https://docs.github.com/en/actions/concepts/workflows-and-actions/workflow-artifacts).
Vérifier qui peut y accéder avant de cocher cette option. Le workflow
ne signe jamais avec une identité de publication.

## Construction locale

Utiliser un dossier de travail propre avec un chemin neutre, par exemple
`C:\src\max-tv`. Flutter peut intégrer l’URI du fichier généré
`dart_plugin_registrant.dart` dans le code compilé. Contrôler les binaires
avant diffusion si la compilation est effectuée dans un dossier personnel.
Le numéro et le code de version
proviennent de `pubspec.yaml`. Les scripts demandent Python 3.12 ou ultérieur
et utilisent uniquement sa bibliothèque standard. Lancer depuis la racine.

```sh
flutter pub get --enforce-lockfile
python tool/licenses.py
python -m unittest discover -s tool -p "test_*.py"
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze --no-pub
flutter test --no-pub
```

Compiler sur la plateforme correspondante. Conserver la résolution des
plugins pendant chaque build Release pour éliminer les plugins de test.

```sh
flutter build windows --release
python tool/distribute.py windows
python tool/windows_setup.py
pwsh -NoProfile -File tool/test_windows_setup.ps1
```

Le script Windows vérifie les empreintes des versions épinglées d’Inno
Setup et d’Inno Unpacker. Il extrait le compilateur dans le cache du projet.
L’installateur reprend le ZIP portable
vérifié, avec les DLL, les ressources et les notices. Il ajoute les trois
DLL du runtime Visual C++ x64 issues du dossier redistribuable de Visual
Studio. [Distribution Windows avec Flutter](https://docs.flutter.dev/platform-integration/windows/building)

`dist/Max-TV-Setup.exe` installe Max TV dans le dossier du compte courant.
Le menu Démarrer reçoit un raccourci. L’option de raccourci sur le Bureau
est proposée à l’installation. Pour retirer l’application, ouvrir
**Paramètres → Applications → Applications installées → Max TV**.
La désinstallation préserve le catalogue et les réglages de l’utilisateur.

Le script de test demande un profil Windows sans installation de Max TV.
Il utilise un dossier temporaire, contrôle l’entrée de désinstallation,
le raccourci et le chargement des DLL, puis désinstalle la copie de test.
Pour vérifier l’installation sur une image Windows vierge, exécuter ce
script avec `-SetupPath` dans une VM ou Windows Sandbox. Les journaux du
test sont conservés dans le dossier temporaire indiqué par le script.
L’installateur de cette bêta ne porte pas de signature Authenticode.

```sh
flutter build linux --release
python tool/distribute.py linux
```

Pour Android, définir `ANDROID_HOME` sur le SDK et `JAVA_HOME` sur le JDK.
Installer les Build Tools 36.0.0. Sous Windows, remplacer `android/gradlew`
par `.\android\gradlew.bat`.

```sh
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
android/gradlew -p android :app:releaseModules
python tool/licenses.py --android
python tool/distribute.py android
python tool/sign_android.py --self-test
```

Le test de signature crée un coffre jetable dans le répertoire temporaire
du système. Il vérifie l’empreinte publique et la signature v2 avant de
supprimer le coffre et la copie signée. Il ne touche pas au coffre personnel.

Depuis un dépôt Git, `python tool/distribute.py source` prépare les sources
Max TV à partir des répertoires autorisés. La commande inclut les changements
locaux et les nouveaux fichiers non ignorés. Relire le contenu du ZIP et le
régénérer depuis le commit approuvé avant diffusion. Chaque fichier porte le
numéro de version et possède un fichier `.sha256`. Comparer la somme à une
référence de confiance, par exemple avec `Get-FileHash -Algorithm SHA256` ou
`sha256sum -c nom-du-fichier.sha256`. Une somme seule ne prouve pas l’origine.

## Signature Android locale

Aucun secret n’est requis pour construire la bêta. Le projet ne transmet
aucune clé de publication à Gradle. L’APK `-android-unsigned.apk` est une entrée de signature
et ne doit jamais être proposé à l’installation.

1. Si l’application a déjà été distribuée, retrouver sa clé d’origine.
   Pour une première identité, créer une seule fois un coffre PKCS12 dans
   un dossier privé hors dépôt, hors synchronisation et hors `dist/`.
   Conserver une sauvegarde chiffrée hors ligne et le mot de passe dans
   un gestionnaire séparé. La procédure ci-dessous concerne une distribution
   directe. Pour Play App Signing, distinguer la clé d’importation de la clé
   de signature de l’application. [Guide Android](https://developer.android.com/studio/publish/app-signing)
2. Dans un terminal privé, utiliser les commandes ci-dessous. Omettre la
   génération si une clé existe. `keytool` demande le mot de passe de manière
   interactive. Utiliser un mot de passe commun au coffre et à sa clé.
   Ne le mettre ni dans la commande, ni dans un fichier du projet.
3. Relever l’empreinte SHA-256 du **certificat public** et la comparer à
   une copie de référence. Remplacer la valeur indiquée dans la dernière
   commande. Le script demande le mot de passe sans écho et le transmet
   à [apksigner](https://developer.android.com/tools/apksigner) sur son entrée
   standard. Aucune valeur privée n’est placée dans les arguments.

```powershell
$store = Join-Path $HOME 'MaxTV-private/max-tv.p12'
New-Item -ItemType Directory -Force (Split-Path $store)
keytool -genkeypair -storetype PKCS12 -keystore $store -alias max-tv -keyalg RSA -keysize 4096 -validity 10000
keytool -list -v -keystore $store -alias max-tv
python tool/sign_android.py --keystore $store --alias max-tv --certificate-sha256 EMPREINTE_PUBLIQUE
```

Signer uniquement un build de confiance après contrôle du code et de sa
somme. Le script refuse les coffres situés dans le dépôt, les certificats
de débogage, les versions incohérentes et les empreintes inattendues.
Le fichier `-android-signed.apk` et sa somme ne sont conservés qu’après
vérification. Une version signée existante n’est jamais écrasée.
Tester installation, mise à jour et lecture avec la signature définitive.
Pour les mises à jour, conserver le certificat et augmenter le code de version.

## Revue des licences

Le projet est sous GPL-3.0-only. Le fichier `LICENSE` contient son texte.
La vérification porte sur les versions locales résolues et complète les
notifications intégrées à Flutter.

- [Inventaire Dart](licenses-dart.tsv) de 111 paquets, dont 93 accessibles
  depuis les dépendances applicatives et 18 réservés au développement.
  La portée `app` inclut les implémentations de plateformes même lorsqu’une
  cible ne les embarque pas. Les notices regroupent 84 BSD-3-Clause, 20 MIT,
  4 Apache-2.0, une combinaison BSD et Apache pour `file_selector_android`,
  une MPL-2.0 et les notices composites du moteur Flutter. Les paquets du
  SDK dépourvus de fichier individuel utilisent la licence du SDK 3.50.4.
- `dbus` 0.8.1 est sous MPL-2.0. Aucun marquage d’incompatibilité avec les
  licences secondaires n’a été trouvé dans ses sources Dart. Ses sources Dart
  inchangées et sa licence sont jointes dans `sources/dbus`. Conserver cette
  licence et appliquer les conditions de combinaison décrites par
  [Mozilla, question 14](https://www.mozilla.org/en-US/MPL/2.0/FAQ/#q14).
- [Inventaire Android](licenses-android.tsv) de 53 modules de la configuration
  Release. 48 déclarent Apache-2.0 dans leur POM. `listenablefuture` 1.0 utilise
  la [licence de Guava](https://github.com/google/guava/blob/master/LICENSE).
  Les quatre modules Flutter relèvent du SDK et des notices du moteur.
  Cet inventaire Maven exclut les bibliothèques copiées directement par les plugins.
- Le texte intégral des notices Dart est fourni dans `THIRD-PARTY-NOTICES.txt`.
  [SQLite3 Multiple Ciphers 2.7.1](https://github.com/utelle/SQLite3MultipleCiphers/tree/v2.7.1)
  est sous MIT, avec SQLite 3.54.1 selon le
  [script de construction](https://github.com/simolus3/sqlite3.dart/blob/sqlite3-3.9.3/tool/compile/download_sqlite.dart).
  Les ressources de `media_kit` incluent aussi
  [hls.js 1.4.10](https://github.com/video-dev/hls.js/blob/v1.4.10/LICENSE).
- Le code Dart de `media_kit` est sous MIT. Les notices natives s’appliquent
  séparément. La [variante Android default v1.1.7](https://github.com/media-kit/libmpv-android-video-build/tree/v1.1.7)
  référence mpv `78d43740` et FFmpeg 6.0. La
  [version Windows du 24 septembre 2023](https://github.com/media-kit/libmpv-win32-video-build/releases/tag/2023-09-24)
  référence mpv `652a1dd9`. Le script Android et la configuration inscrite
  dans la DLL Windows indiquent `-Dgpl=false` pour mpv. La configuration
  FFmpeg de cette DLL indique `--disable-gpl --disable-nonfree --enable-version3`.
  Les notices mpv, FFmpeg et les textes LGPL sont dans `docs/third-party/`.
  Le choix des options de mpv ne suffit pas pour conclure sur l’ensemble des codecs.
- Le [lot ANGLE v1.0.1](https://github.com/alexmercerind/flutter-windows-ANGLE-OpenGL-ES/releases/tag/v1.0.1)
  fournit aussi SwiftShader, le chargeur Vulkan et zlib. Le ZIP écarte la copie
  Microsoft de `d3dcompiler_47.dll` au profit de celle du système. Les textes
  des projets [ANGLE](https://github.com/google/angle/blob/main/LICENSE),
  [SwiftShader](https://github.com/google/swiftshader/blob/master/LICENSE.txt),
  [Vulkan Loader](https://github.com/KhronosGroup/Vulkan-Loader/blob/main/LICENSE.txt)
  et [zlib](https://github.com/madler/zlib/blob/develop/LICENSE) sont fournis
  comme références amont. Confirmer les révisions réellement compilées avant
  diffusion. Sous Linux, la bibliothèque libmpv vient du système hôte.

Pour une mise à jour, lancer `python tool/licenses.py --android --candidate`
après génération du rapport Gradle. Examiner dans `.dart_tool/` les deux TSV
et les notices modifiées avant d’actualiser les fichiers de référence.
Les empreintes Dart couvrent les textes normalisés des notices. Ce contrôle
repère les écarts et ne constitue pas un avis juridique.

## Conditions avant diffusion publique

- Exécuter les trois jobs sur une révision revue, tester Linux sous X11 et
  Wayland et la version Android signée sur appareil physique. Vérifier les
  profils, le coffre, les sélecteurs de fichiers et la lecture réelle.
- Conserver les notices, distribuer les sources correspondantes de Max TV
  et préparer l’accès aux sources exactes, scripts de construction et
  éventuels éléments de réédition de liens exigés par les licences natives.
  Le ZIP source couvre ce dépôt. Il ne contient pas les chaînes de compilation
  ni toutes les sources des composants précompilés. Compléter cette revue pour
  les codecs et le lot ANGLE selon [GPLv3 §6](https://spdx.org/licenses/GPL-3.0-only.html),
  [LGPLv2.1 §6](https://spdx.org/licenses/LGPL-2.1-only.html) et les textes joints.
- Conserver l’APK signé avec son ZIP de notices, les archives Windows et Linux,
  les sources, les notes et les sommes SHA-256. Écarter l’APK non signé et
  tous les fichiers temporaires. Vérifier les sommes après transfert.
- Obtenir l’accord explicite du responsable avant toute mise en ligne.
