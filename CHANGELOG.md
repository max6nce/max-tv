# Changelog · Historique des versions

## 0.2.0-beta.1+3 · Release candidate / Candidat

### English

- Added a complete French and English translation with a language selector and automatic system language detection.
- Added a "Continue watching" tab with posters, progress bars, exact resume, and the ability to remove an item.
- Added Android TV and Google TV compatibility in the same APK, with a remote-friendly interface, a visible focus indicator, and a home banner.
- Added automatic next-episode playback with an option to disable it.
- Added multiple user profiles with independent favorites and watch history.
- Added Picture-in-Picture on compatible Android devices.
- Added customizable accent colors alongside the light, dark, and system themes.
- Added global search across channels, movies, and series.
- Kept existing data, playlists, favorites, and resume positions. No telemetry and no third-party dependencies.

### Français

- Traduction complète en français et en anglais, avec un sélecteur de langue et la détection automatique de la langue système.
- Nouvel onglet « En cours de visionnage » avec affiches, barre de progression, reprise exacte et retrait d’un contenu.
- Compatibilité Android TV et Google TV dans le même APK, avec une interface adaptée aux grands écrans, un indicateur de sélection visible et une bannière sur l’accueil.
- Lecture automatique de l’épisode suivant, désactivable dans les paramètres.
- Plusieurs profils utilisateurs avec favoris et historiques indépendants.
- Mode Picture-in-Picture sur les appareils Android compatibles.
- Couleurs d’accent personnalisables en complément des thèmes clair, sombre et système.
- Recherche globale parmi les chaînes, films et séries.
- Données, playlists, favoris et reprises conservées. Aucune télémétrie ni nouvelle dépendance tierce.

## 0.1.0-beta.1+2 · Release candidate / Candidat

### English

- Added M3U/M3U8 import, multiple Xtream Codes profiles, and the XMLTV now-and-next guide.
- Added catalog search, categories, favorites, and responsive light and dark themes.
- Added full screen, track selection, subtitles, playback resume, and automatic reconnection.
- Added a local encrypted catalog backed by the platform credential store.
- Prepared a Windows x64 installer and Android Release signing. The Windows and Android emulator tests passed. Linux desktop validation is pending.

### Français

Cette première bêta permet de constituer une bibliothèque à partir de ses
propres sources IPTV. Max TV ne fournit aucune chaîne ni aucun abonnement.

- Import M3U et M3U8 par URL ou fichier, gestion de plusieurs profils Xtream
  Codes, guide XMLTV, films, séries et épisodes.
- Recherche, catégories et favoris. Thèmes clair et sombre, navigation
  adaptée aux écrans mobiles et aux ordinateurs.
- Lecture avec sélection des pistes disponibles, sous-titres, plein écran,
  reprise pour les vidéos à la demande et reconnexion automatique.
- Catalogue SQLite chiffré et clé conservée dans le coffre système.

### Avant installation

Android nécessite un APK signé. Les installations de débogage ne peuvent
pas être mises à jour directement avec un certificat différent. Une
désinstallation peut effacer les profils, les favoris et les reprises.
Conserver séparément les adresses et identifiants nécessaires à la reconnexion.

Sous Windows, lancer `Max-TV-Setup.exe` pour installer l’application et
l’ajouter au menu Démarrer. Pour utiliser le ZIP portable, l’extraire
intégralement puis lancer `max_tv.exe`.
Sous Linux, extraire le TAR avec ses permissions puis lancer `./max_tv`.
La session Linux doit disposer de libmpv, GTK et d’un service de secrets.

Les tests du catalogue utilisent des comptes fictifs. L’émulateur Android
et Windows ont été testés. Les appareils Android physiques et le fonctionnement
sous Linux restent à valider. Les codecs et les pistes varient selon les flux.
Utiliser HTTPS et uniquement des sources autorisées.
