# Guide d’utilisation et de développement

Client IPTV libre pour Android, Windows et Linux, écrit en Dart avec Flutter.
L’application démarre avec une bibliothèque vide. Elle ne fournit ni chaîne,
ni abonnement, ni source par défaut. Importez uniquement des contenus
que vous êtes autorisé à regarder.

![Accueil de Max TV sous Windows avec le thème sombre](windows-sombre.png)

[Thème clair sous Windows](windows-clair.png) · [Accueil sur Android](android-home.png) · [Résultats des tests de la bêta](validation-beta-1.md)

Le [guide de distribution](distribution.md) décrit les contrôles GitHub
Actions, les archives par plateforme, la signature hors ligne et la revue des
licences. Les [notes de version](../CHANGELOG.md) présentent la première bêta.

## Importer et regarder

1. Sur l’accueil, choisissez **Depuis une URL** ou **Fichier local**. Collez
   le lien direct d’une playlist ou sélectionnez un fichier M3U/M3U8.
   Donnez éventuellement un nom à la liste et appuyez sur **Importer**.
2. L’accueil regroupe toutes les chaînes. Filtrez par catégorie ou par playlist,
   ou cherchez un nom, un identifiant TV, une langue ou un pays. La répartition
   dans **TV en direct**, **Films** et **Séries** est indicative. Elle dépend du
   type déclaré, du groupe, du titre et du chemin du flux.
3. Sélectionnez une chaîne pour lire son flux avec `media_kit`. Utilisez le
   bouton d’information pour voir les métadonnées et le cœur pour gérer les
   favoris. Touchez la vidéo pour masquer ou retrouver les commandes. Une
   barre de progression est proposée si le flux indique une durée.
4. Utilisez **+** pour ajouter une autre liste. Dans **Paramètres**, actualisez
   une source distante ou supprimez une liste. Pour mettre à jour une liste
   locale, réimportez un fichier sous le même nom de liste. Les favoris sont
   conservés si l’URL du flux reste identique.

Sur téléphone, les cinq rubriques du catalogue sont en bas et la roue dentée
en haut ouvre les paramètres. Dès 680 pixels logiques de largeur, le menu passe
à gauche. Il affiche les libellés à partir de 1 050 pixels si la taille du texte
le permet.

## Lecteur et reprise

Touchez l’image pour afficher les commandes. Le bouton de plein écran ou
un double appui bascule l’affichage. Sur ordinateur, **F** bascule le plein
écran, **Espace** lit ou met en pause et **Échap** quitte le plein écran,
puis le lecteur. Les commandes se masquent après cinq secondes de lecture.

Dans **Options de lecture**, sélectionnez une piste audio, une qualité
vidéo ou les sous-titres que le flux expose au lecteur. **Automatique**
laisse le choix à `media_kit`. Un flux à une seule résolution ne permet pas
de choisir une autre définition. Vous pouvez charger des sous-titres SRT
ou VTT en UTF-8 jusqu’à 2 Mio et ajuster l’image à l’écran.

Pour les films et épisodes de durée connue, la position est enregistrée
toutes les dix secondes, à la pause et à la fermeture du lecteur. L’accueil
affiche les douze dernières reprises. Les positions inférieures à une seconde
ou atteignant 95 % du contenu sont effacées. Le direct est exclu. Utilisez
**Paramètres → Effacer les reprises de lecture** pour vider cette liste.

Après une interruption, le lecteur effectue au plus deux nouvelles tentatives,
espacées d’une puis de deux secondes. Une lecture stable de trente secondes
rétablit les deux tentatives. Une panne persistante affiche **Réessayer**.

## Profils Xtream Codes et guide TV

Depuis **Xtream Codes** sur l’accueil ou **+ → Xtream Codes**,
saisissez l’URL de base du serveur, le nom d’utilisateur, le mot de passe et
éventuellement un nom de profil. Le serveur peut comporter un port et un
préfixe de chemin. Utilisez son adresse finale, sans paramètres ni identifiants.
Choisissez un nom distinct par compte pour faciliter le filtrage.

- La connexion vérifie l’accès avec `player_api.php`, puis importe les catégories,
  les chaînes en direct, les films et les séries. Chaque couple serveur et
  utilisateur correspond à un profil. Renouvelez la connexion avec le même
  couple pour changer le mot de passe ou le nom du profil.
- La recherche sur l’accueil couvre tout le catalogue. Le filtre **Playlists**
  apparaît à partir de deux sources et permet d’isoler un profil. Les cœurs
  sont indépendants pour chaque profil, même si les identifiants des contenus
  sont identiques.
- À partir de trois caractères, la recherche utilise un index
  [SQLite FTS5 à trigrammes](https://www.sqlite.org/fts5.html#the_trigram_tokenizer)
  quand il est disponible. Les termes courts restent acceptés. Les horaires
  XMLTV sont lus en groupe par page. Le rafraîchissement du guide se limite
  à la zone affichée et aux lignes voisines.
- Ouvrez une série pour télécharger ses saisons et ses épisodes. Vous pouvez
  lire un épisode, le marquer comme favori et le rechercher après ce premier
  chargement. Si le serveur devient indisponible, la dernière liste des
  épisodes reste consultable. La lecture demande toujours un accès au flux.
- Le guide [XMLTV](https://github.com/XMLTV/xmltv/blob/master/xmltv.dtd)
  de `xmltv.php` est associé aux chaînes via `epg_channel_id`. La carte
  indique le programme en cours et le suivant, avec les horaires locaux.
  La fiche d’information donne les descriptions. Les horaires sans fuseau
  sont interprétés en UTC. Les fichiers XMLTV indépendants pour des listes
  M3U ne sont pas importés.
- Dans **Paramètres**, utilisez la flèche circulaire pour actualiser le
  catalogue et le guide. Un échec du guide laisse le dernier guide disponible.
  Une erreur d’accès au catalogue conserve la version précédente. Supprimer
  un profil retire ses identifiants, ses favoris, ses épisodes et son guide.
- Les réponses JSON sont limitées à 64 Mio par requête et à 250 000 éléments
  par rubrique. Le guide est lu progressivement, jusqu’à 128 Mio et 300 000
  programmes correspondant aux chaînes sur les sept prochains jours.
  Les délais réseau Xtream sont de 18 secondes sans réponse et de trois minutes
  par téléchargement.

## Formats, confidentialité et limites

- Le parseur lit les attributs de `#EXTINF`, les groupes `group-title` et
  `#EXTGRP`, les champs `tvg-*` et les options VLC de référent et d’agent
  utilisateur. Les doublons d’URL dans une liste sont ignorés. Un logo
  HTTP(S) absent ou illisible est remplacé par une icône.
- Les fichiers locaux doivent référencer des flux HTTP(S) absolus. Les
  playlists distantes acceptent aussi les chemins relatifs. Un manifeste HLS
  distant est traité comme un flux unique. Pour un manifeste HLS contenant
  des segments, utilisez son URL et non sa copie locale.
- Le fichier `max-tv.sqlite` du répertoire de support est chiffré avec
  [SQLite3 Multiple Ciphers](https://utelle.github.io/SQLite3MultipleCiphers/docs/configuration/config_sql_pragmas/).
  Il contient les profils, les identifiants, les adresses de flux, les
  métadonnées, les reprises, le thème et les favoris. La clé aléatoire de 32 octets est conservée via
  [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage).
  Au premier lancement, Max TV chiffre les anciens catalogues en place.
  Les éventuelles copies de sauvegarde antérieures restent en clair.
  Une perte de la clé empêche de relire la base. Si le coffre est inaccessible,
  déverrouillez-le avant de réessayer.
- Max TV ne journalise pas les identifiants ni les adresses des flux.
  Xtream les transmet au serveur dans les URL, qui peuvent apparaître
  dans les journaux du fournisseur. Les redirections des requêtes API et
  XMLTV sont refusées. Préférez **HTTPS** car en HTTP les identifiants
  circulent en clair. Choisissez des fournisseurs et des liens de confiance.
  Les logos et flux sont chargés auprès des serveurs indiqués par les sources.
  Les redirections M3U de HTTPS vers HTTP et celles qui changent d’origine
  avec des paramètres d’authentification reconnus sont refusées.
- Aucun service de statistiques d’utilisation ou de rapport de plantage
  n’est configuré dans Max TV. Les tests vérifient les dépendances, les
  appels de journalisation et l’absence de création d’un client HTTP Dart
  sur l’accueil vide et dans les réglages. Ils ne surveillent pas tout le
  trafic natif, celui du système ou celui des outils de développement.
- L’import fonctionne en arrière-plan avec une table temporaire et un
  remplacement transactionnel. Une erreur de téléchargement ou une liste sans
  entrée valide préserve la version précédente. Une liste partiellement valide
  importe ses entrées lisibles et signale le nombre d’entrées ignorées.
- Maximum de 64 Mio, 250 000 entrées uniques par liste et 64 Kio par ligne.
  Les résultats sont chargés par pages de 60. Sur Android le sélecteur natif
  charge le fichier en mémoire avant son analyse. Pour les grandes listes,
  préférez l’import par URL.
- Après 15 secondes sans réponse du serveur, réessayez l’import. Si la vidéo
  ne démarre pas ou se fige, le lecteur propose **Réessayer**. La lecture
  dépend des codecs disponibles et des droits d’accès du fournisseur.

## Préparation

La version utilisée pour le développement est Flutter stable 3.50.4 avec Dart
3.14.4. Installer le [SDK Flutter](https://docs.flutter.dev/install), ajouter son
répertoire `bin` au PATH puis ouvrir un nouveau terminal à la racine du dépôt.
Le premier téléchargement des outils et des dépendances nécessite Internet.

```sh
flutter doctor -v
flutter pub get
flutter devices
```

Le fichier `pubspec.lock` fixe les versions des dépendances Dart de l’application.
Les dossiers `build/` et `.dart_tool/` sont générés localement.

### Windows

Installer Visual Studio ou ses outils de génération avec la charge de travail
**Développement Desktop en C++**, CMake et le SDK Windows. Depuis Windows,
exécuter la commande de lancement ou celle de compilation.

Les plugins natifs utilisent des liens symboliques. Si Flutter indique
`Building with plugins requires symlink support`, activer le mode développeur
dans les paramètres Windows puis relancer `flutter pub get`. Les jonctions
locales utilisées dans cet espace de travail sont temporaires et disparaissent
avec `flutter clean`.

```powershell
python tool/windows_video.py  # Une fois dans un dossier de travail propre
flutter run -d windows
flutter build windows --release
```

En x64, lancer `build\windows\x64\runner\Release\max_tv.exe` en conservant
les bibliothèques et le dossier `data` à côté de l’exécutable.

La bêta Windows propose aussi `Max-TV-Setup.exe`. Il installe l’application
pour le compte courant et ajoute un raccourci dans le menu Démarrer.
La procédure de génération et de test est décrite dans le
[guide de distribution](distribution.md#construction-locale).

### Android

Installer le SDK Android et ses outils en ligne de commande via Android Studio.
Vérifier les licences avec `flutter doctor --android-licenses`. La configuration
testée utilise Android SDK Platforms 35 et 36, Build-Tools 36.0.0, NDK (Side by side)
28.2.13676358 et CMake 3.22.1. Si Gradle ne trouve pas le NDK, sélectionner
cette version dans **SDK Manager → SDK Tools → Show Package Details**.

Connecter un appareil de développement avec débogage USB ou démarrer un
émulateur via Android Studio. Les identifiants ci-dessous sont des exemples
à remplacer par ceux de `flutter emulators` et `flutter devices`.

```sh
flutter emulators
flutter emulators --launch Medium_Phone_API_37.0
flutter devices
flutter run -d emulator-5554
flutter build apk --debug --target-platform android-arm,android-arm64,android-x64
```

L’APK de développement est dans `build/app/outputs/flutter-apk/app-debug.apk`.
L’identifiant Android est `org.maxtv.max_tv`. Seuls les builds de développement
utilisent la clé de débogage. Le build Release produit un APK non signé.
Suivre le [guide de signature locale](distribution.md#signature-android-locale)
pour obtenir un APK installable. Le dépôt et la CI ne nécessitent aucune clé privée.

### Linux

Effectuer la compilation depuis un hôte Linux avec Flutter et un environnement
graphique. Exemple pour Debian ou Ubuntu, d’après les
[prérequis Linux de Flutter](https://docs.flutter.dev/platform-integration/linux/setup).

```sh
sudo apt-get update
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev libmpv-dev mpv libepoxy-dev libsecret-1-dev gnome-keyring
flutter doctor -v
flutter pub get
flutter devices
flutter run -d linux
flutter build linux --release
```

La session graphique doit disposer d’un service Secret Service déverrouillé
pour le coffre, par exemple GNOME Keyring.

En x64, conserver le dossier `build/linux/x64/release/bundle/` complet et
lancer son exécutable `max_tv`. La cible a été générée sous Windows. Sa
compilation et son exécution sur Linux restent à vérifier. Tester sur une
session graphique réelle le coffre libsecret après redémarrage, la migration
chiffrée, les sélecteurs de fichiers, les imports M3U et Xtream simulé,
le guide, la recherche, les favoris et la reprise. Vérifier également
le rendu libmpv, le son, les sous-titres, les changements de qualité, la
reconnexion et le retour du plein écran sous Wayland et X11.

## Vérification

```sh
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
```

Les tests locaux utilisent [une playlist fictive](../test/fixtures/local.m3u),
une liste de 20 000 entrées générée à la volée, un serveur HTTP local et des
bases temporaires. Un [serveur Xtream simulé](../test/fixtures/xtream_server.dart)
permet de vérifier les catégories, le guide, les épisodes, les comptes multiples,
les erreurs HTTP et les interruptions sans compte réel. Un test migre une
ancienne base et vérifie le refus d’une mauvaise clé. Les tests de widgets vérifient les six rubriques sur cinq
tailles de fenêtre, l’import et le thème système avec un texte agrandi.
Pour tester le parcours d’import et de gestion sur appareil, choisir une cible.

```sh
flutter test integration_test/app_test.dart -d windows
flutter test integration_test/app_test.dart -d emulator-5554
flutter test integration_test/app_test.dart -d linux
```

Les tests vidéo utilisent trois URL publiques fournies à la compilation.
Chaque essai distant est ignoré si son URL manque. Le test d’erreur HTTP 404
reste local. Les exemples ci-dessous utilisent
[Tears of Steel chez Unified Streaming](https://docs.unified-streaming.com/documentation/vod/player-urls.html)
et [Butterfly dans la documentation Flutter](https://docs.flutter.dev/cookbook/plugins/play-video).
Ils ne sont pas inclus dans l’application.

```powershell
$hls = 'https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/tears-of-steel-audio_eng=64008-video_eng=401000.m3u8'
$mp4 = 'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4'
$multi = 'https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8'
flutter test integration_test/playback_test.dart -d windows --dart-define=MAX_TV_HLS=$hls --dart-define=MAX_TV_MP4=$mp4 --dart-define=MAX_TV_MULTI=$multi
flutter test integration_test/playback_test.dart -d emulator-5554 --dart-define=MAX_TV_HLS=$hls --dart-define=MAX_TV_MP4=$mp4 --dart-define=MAX_TV_MULTI=$multi
```

Ces tests vérifient le contraste de l’image, la progression, la pause,
le plein écran, la reprise, les pistes audio et vidéo et les sous-titres.
Un serveur local renvoie une erreur HTTP 503 puis redirige vers le manifeste
multiqualité. Une autre adresse renvoie toujours une erreur HTTP 404.
Les essais couvrent Windows 11 x64 et un émulateur Android x86_64 API 37.
La lecture sur appareil physique et sous Linux reste à vérifier.

## Organisation du code

| Emplacement | Rôle |
| --- | --- |
| `lib/main.dart` | Lancement, injection du catalogue et cycle de vie du modèle |
| `lib/domain/` | Chaînes, playlists, filtres et résultats d’import |
| `lib/data/` | Import M3U, API Xtream, guide XMLTV, coffre et requêtes SQLite |
| `lib/ui/library_model.dart` | Chargement des listes, import, suppression et thème |
| `lib/ui/shell.dart`, `lib/ui/core/` | Navigation responsive, thème et composants réutilisables |
| `lib/ui/features/` | Accueil, import, catalogue, favoris, réglages, recherche, fiches et lecteur |
| `assets/art/` | Illustrations originales intégrées à l’application |
| `test/`, `integration_test/`, `test_driver/` | Tests du modèle, des widgets et du parcours sur appareil |

## Licence

Max TV et ses illustrations originales sont sous [GNU GPL version 3](../LICENSE)
(`GPL-3.0-only`). Les dépendances gardent leurs propres licences.
Flutter et `material_ui` sont sous licence BSD à trois clauses. Les outils de
test proviennent du SDK Flutter et les règles d’analyse de `flutter_lints`.
Le lecteur utilise [media_kit et les bibliothèques vidéo natives](https://pub.dev/packages/media_kit).
La sélection de fichiers et le répertoire de support utilisent `file_selector`
et `path_provider`. Le catalogue utilise `sqlite3` avec
[SQLite3 Multiple Ciphers](https://github.com/utelle/SQLite3MultipleCiphers)
et [xml](https://pub.dev/packages/xml) sous licence MIT. Le coffre utilise
`flutter_secure_storage` sous licence BSD à trois clauses. Les notices Flutter sont
accessibles dans **Paramètres → Licences open source**.
Le [guide de la Free Software Foundation](https://www.gnu.org/licenses/quick-guide-gplv3.pdf#page=4)
présente la compatibilité des licences BSD modifiée et Apache 2.0 avec la GPLv3.
