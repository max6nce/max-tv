# Contributing to Max TV · Contribuer à Max TV

## English

You can submit bug reports, documentation fixes, translations, and code. Use the issue forms for reproducible bugs. For larger changes, open an issue before starting so the scope can be discussed.

1. Fork the repository, create a branch, and follow the setup instructions in the [README](README.md).
2. Keep changes focused. Use synthetic playlists or local mock servers in tests. Use only material you have permission to share.
3. Run the checks below. For platform-specific changes, include the platform and device you tested.
4. Open a pull request explaining the change, how you verified it, and any remaining limitations.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
```

### Validate before pushing

GitHub Actions is the final check, not a debugging tool. Run the same steps locally first with `tool/prevalidate.py`, which uses the Flutter version pinned in the workflow and the same commands:

```sh
python tool/prevalidate.py quick                    # format, licenses, tools, analyze, unit tests
python tool/prevalidate.py targeted --target linux  # integration test of one platform
python tool/prevalidate.py full --target windows    # + release build, archives, installer
```

Targets are `android`, `windows` and `linux`; pass `--device` to select an Android device. On Linux, the integration test and the archive launch run inside `tool/keyring-session.sh`, which provides an unlocked ephemeral keyring. On Windows, the script checks that the video DLLs in the release folder match the ones built from the reviewed sources. The Linux target needs the packages listed in `.github/workflows/beta.yml`; WSL2 with Ubuntu 24.04 is enough on a Windows workstation.

Dependency changes should explain why the package is needed, preserve the lockfile, and update the [license inventories](docs/distribution.md#revue-des-licences). Never include provider credentials, signed media URLs, signing files, local databases, or build outputs in an issue or pull request. By submitting original work, you agree to license it under the project's [GPLv3-only license](LICENSE).

## Français

Vous pouvez signaler des bugs, améliorer la documentation, proposer des traductions et contribuer au code. Utilisez les formulaires pour les bugs reproductibles. Pour une évolution importante, ouvrez d’abord un ticket pour en discuter.

1. Créez un fork et une branche, puis suivez le [guide de démarrage](README.fr.md).
2. Limitez la contribution au sujet traité. Utilisez des playlists fictives ou des serveurs simulés dans vos tests. Partagez uniquement des contenus que vous êtes autorisé à diffuser.
3. Exécutez les commandes ci-dessus. Pour une modification propre à une plateforme, indiquez la plateforme et l’appareil testés.
4. Dans la pull request, décrivez la modification, les vérifications et les limites éventuelles.

### Valider avant de pousser

GitHub Actions sert de validation finale, pas d’outil de débogage. Exécutez d’abord les mêmes étapes en local avec `tool/prevalidate.py`, qui utilise la version de Flutter du workflow et les mêmes commandes :

```sh
python tool/prevalidate.py quick                    # format, licences, outils, analyse, tests unitaires
python tool/prevalidate.py targeted --target linux  # test d’intégration d’une plateforme
python tool/prevalidate.py full --target windows    # + compilation Release, archives, installateur
```

Les cibles sont `android`, `windows` et `linux` ; `--device` choisit un appareil Android. Sous Linux, le test d’intégration et le lancement de l’archive s’exécutent dans `tool/keyring-session.sh`, qui fournit un trousseau éphémère déverrouillé. Sous Windows, le script vérifie que les DLL vidéo du dossier Release correspondent à celles compilées depuis les sources vérifiées. La cible Linux nécessite les paquets listés dans `.github/workflows/beta.yml` ; WSL2 avec Ubuntu 24.04 suffit sur un poste Windows.

Pour toute nouvelle dépendance, justifiez son ajout, conservez le verrou et mettez à jour les [inventaires de licences](docs/distribution.md#revue-des-licences). Écartez les accès IPTV, les URL signées, les clés, les bases locales et les fichiers compilés. Vos contributions originales sont proposées sous la [GPLv3 uniquement](LICENSE).
