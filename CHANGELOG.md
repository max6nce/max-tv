# Changelog · Historique des versions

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
