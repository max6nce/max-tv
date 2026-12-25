# Validation locale de Max TV 0.1.0 bêta 1

## Installateur Windows x64

`Max-TV-Setup.exe` a été compilé avec Inno Setup 6.7.4. Le test sous
Windows 11 x64 a installé Max TV dans un dossier temporaire depuis un profil
sans installation enregistrée. Il a vérifié le raccourci du menu Démarrer,
l’inscription dans les applications installées, le lancement de Max TV et le
chargement des DLL du lecteur, du catalogue chiffré et du runtime Visual C++.
La désinstallation a retiré l’application, son raccourci et son inscription.
Ce test a utilisé l’hôte de développement. Un essai sur une image Windows
vierge reste à exécuter. Le workflow GitHub Actions prévoit le même
parcours sur un runner Windows hébergé.

Les [commandes de vérification](guide.fr.md#vérification) permettent de
rejouer ces essais. L’environnement utilisait Flutter 3.50.4 et Dart 3.14.4.
Les profils, catalogues et identifiants de test étaient temporaires.

| Contrôle | Résultat |
| --- | --- |
| `flutter analyze` | Aucun problème signalé |
| `flutter test` | 31 tests réussis |
| Windows 11 x64 | Parcours du catalogue et 4 scénarios vidéo réussis |
| Émulateur Android x86_64, API 37 | Parcours du catalogue et 4 scénarios vidéo réussis, redémarrage à chaud sans erreur signalée |
| Linux | Compilation et catalogue testés en CI sur Ubuntu 24.04, aucun paquet Linux dans cette bêta |

Les tests d’intégration ont utilisé le mode débogage. La compilation Windows
x64 en mode release a ensuite réussi. L’archive contient l’exécutable, les
bibliothèques, les données Flutter et la licence. L’APK Release signé et un APK avec bibliothèques
remplacées et signature de test ont démarré sur l’émulateur API 37. Les bibliothèques de lecture
et de chiffrement figurent dans les trois variantes ARM, ARM64 et x86_64.
Seule la variante x86_64 a été exécutée.

## Catalogue et interface

Les tests locaux couvrent le fichier M3U, le chiffrement, la migration,
la recherche, le guide et la séparation des profils. Les tests de widgets
exercent les six rubriques sur cinq tailles de fenêtre, de 320 × 620 à
1 280 × 800, dont un téléphone en paysage.

Sur Windows et Android, le test d’interface importe une playlist depuis un
serveur local, filtre les groupes et modifie les favoris. Il vérifie le
coffre système, le refus puis la réussite d’une connexion Xtream simulée,
les programmes actuel et suivant, la recherche sans accent, les saisons et
les épisodes. Il contrôle aussi l’affichage et l’effacement d’une reprise
et la suppression des sources.

Sur l’hôte Windows, un essai sur 20 000 entrées chiffrées a pris 655 ms
pour importer le fichier, 3 ms pour retrouver une chaîne avec des filtres
et 436 ms pour réimporter la même liste. Ces durées dépendent du matériel,
du contenu et de la charge de la machine.

## Lecture sur les deux plateformes

- Mire HLS locale à deux qualités et MP4 de démonstration de Flutter, avec vérification de la progression,
  du contraste des images et de la pause. L’essai MP4 vérifie aussi
  l’enregistrement de la position et l’entrée et la sortie du plein écran.
- Après une erreur HTTP 503 simulée, reprise du flux HLS multiqualité à
  15 secondes. Le lecteur a détecté cinq pistes vidéo et sept pistes audio.
  Les tests ont contrôlé la sélection des pistes, l’ajout de sous-titres SRT
  en mémoire et leur désactivation.
- Un serveur local renvoyant systématiquement HTTP 404 a déclenché les
  tentatives de reconnexion puis l’affichage du bouton **Réessayer**.

## Confidentialité et limites

Les contrôles ont porté sur les journaux des tests et du processus Android,
les appels de journalisation du client, les dépendances Dart et Android de
production et les clients HTTP Dart créés sur l’accueil vide et dans les
réglages. Aucun marqueur des identifiants simulés ni SDK de télémétrie
recherché n’a été détecté. Ces essais ne couvrent pas tout le trafic natif
ni les journaux des serveurs tiers. Utiliser HTTPS pour les identifiants.

Restent à vérifier sur du matériel réel le décodage Android, la restitution
sonore et le choix de fichiers via les fenêtres natives, notamment SRT et VTT.
Aucun abonnement IPTV réel n’a été utilisé. La [liste des vérifications
Linux](guide.fr.md#linux) inclut le coffre, le catalogue, libmpv, le plein
écran et le rendu sous Wayland et X11.
