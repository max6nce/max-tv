import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
export '../../l10n/app_localizations.dart';

const accents = [
  coral,
  Color(0xFF5FD8C7),
  Color(0xFF82BAFF),
  Color(0xFFC1A6FF),
  Color(0xFFFFCE72),
];
const coral = Color(0xFFFF806F);
const ink = Color(0xFF101118);

ThemeData maxTheme(Brightness brightness, [int index = 0]) {
  final seed = accents.elementAtOrNull(index) ?? coral;
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    primary: dark
        ? seed
        : seed == coral
        ? const Color(0xFFAD3429)
        : null,
    onPrimary: dark ? ink : Colors.white,
    surface: dark ? ink : const Color(0xFFF6F6FA),
    surfaceContainer: dark ? const Color(0xFF1C1D27) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xFF161720) : Colors.white,
    onSurface: dark ? const Color(0xFFF6F6FA) : ink,
    onSurfaceVariant: dark ? const Color(0xFFB6B7C7) : const Color(0xFF555766),
    outlineVariant: dark ? const Color(0xFF2C2D3B) : const Color(0xFFE0E1E9),
  );
  return ThemeData(
    focusColor: colors.primary.withValues(alpha: .34),
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    dividerColor: colors.outlineVariant,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLow,
      indicatorColor: colors.primary.withValues(alpha: .16),
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 450)),
  );
}

extension MaxTheme on BuildContext {
  AppLocalizations get t => AppLocalizations.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
}

// Localize legacy catalogue values without rewriting provider metadata on disk.
extension CatalogueStrings on AppLocalizations {
  String local(String value) => switch (value) {
    'Accueil' => home,
    'TV en direct' => live,
    'Films' => movies,
    'Séries' => series,
    'Favoris' => favorites,
    'Paramètres' => settings,
    'En cours de visionnage' => watching,
    'Sans catégorie' => ungrouped,
    'Chiffrement indisponible.' => errorEncryptionUnavailable,
    'Catalogue occupé.' => errorLibraryBusy,
    'Impossible d’accéder au catalogue local.' => errorCouldNotAccessTheLocalLibrary,
    'Playlist distante introuvable.' => errorRemotePlaylistNotFound,
    'Redirection refusée. Utilisez le lien final du fournisseur.' =>
      errorRedirectRefusedUseTheProviderS,
    'La liste dépasse 64 Mio.' => errorPlaylistExceedsMib,
    'Cette URL renvoie une page web. Utilisez le lien direct de la playlist.' =>
      errorThisUrlReturnsAWebPage,
    'Délai de connexion dépassé. Réessayez.' => errorConnectionTimedOutTryAgain,
    'Impossible de vérifier le certificat de la source.' =>
      errorCouldNotVerifyTheSourceCertificate,
    'Connexion interrompue. Vérifiez le réseau et l’adresse.' =>
      errorConnectionInterruptedCheckTheNetworkAnd,
    'Entrez une URL HTTP ou HTTPS valide.' => errorEnterAValidHttpOrHttps,
    'Le format ou l’encodage de cette liste est invalide.' =>
      errorInvalidPlaylistFormatOrEncoding,
    'Impossible de lire le fichier sélectionné.' => errorCouldNotReadTheSelectedFile,
    'Ligne trop longue. Vérifiez le format du fichier.' => errorLineTooLongCheckTheFile,
    'La source ne contient pas de playlist M3U.' => errorSourceContainsNoMUPlaylist,
    'Manifeste HLS local. Importez son URL ou une liste de chaînes HTTP(S).' =>
      errorLocalHlsManifestImportItsUrl,
    'Manifeste HLS incorrect.' => errorInvalidHlsManifest,
    'Maximum de 250 000 chaînes par liste.' => errorMaximumOfChannelsPerPlaylist,
    'Aucune chaîne HTTP ou HTTPS valide dans cette liste.' => errorNoValidHttpOrHttpsChannels,
    'Guide trop volumineux.' => errorTvGuideTooLarge,
    'Profil introuvable.' => errorProfileNotFound,
    'Le stockage sécurisé est requis.' => errorSecureStorageIsRequired,
    'Série introuvable.' => errorSeriesNotFound,
    'Catalogue Xtream illisible.' => errorUnreadableXtreamLibrary,
    'Aucun contenu disponible pour ce profil.' => errorNoContentAvailableForThisProfile,
    'Impossible de synchroniser ce profil Xtream Codes.' => errorCouldNotSyncThisXtreamCodes,
    'Aucun épisode disponible pour cette série.' => errorNoEpisodesAvailableForThisSeries,
    'Connexion refusée. Vérifiez le nom d’utilisateur et le mot de passe.' =>
      errorSignInFailedCheckYourUsername,
    'Réponse Xtream Codes invalide. Vérifiez l’adresse du serveur.' =>
      errorInvalidXtreamCodesResponseCheckThe,
    'Renseignez le nom d’utilisateur et le mot de passe.' => errorEnterYourUsernameAndPassword,
    'Entrez une URL de serveur HTTP(S) sans identifiants ni paramètres.' =>
      errorEnterAnHttpSServerUrl,
    'Redirection refusée. Saisissez l’adresse finale du serveur.' =>
      errorRedirectRefusedEnterTheFinalServer,
    'Réponse du serveur trop volumineuse.' => errorServerResponseTooLarge,
    'Le serveur ne répond pas dans le délai prévu.' => errorServerTimedOut,
    'Certificat du serveur non vérifiable.' => errorCouldNotVerifyTheServerCertificate,
    'Serveur inaccessible. Vérifiez l’adresse et le réseau.' =>
      errorServerUnreachableCheckTheAddressAnd,
    'Ce profil Xtream Codes a expiré.' => errorThisXtreamCodesProfileHasExpired,
    'Ce profil est désactivé ou suspendu.' => errorThisProfileIsDisabledOrSuspended,
    'Catalogue trop volumineux.' => errorLibraryTooLarge,
    _ => value,
  };
  String failure(String value) {
    final code = RegExp(r'HTTP (\d{3})').firstMatch(value)?[1];
    if (code != null) {
      return value.startsWith('Erreur')
          ? errorHttpErrorCodeCheckTheSource(code)
          : errorServerUnavailableHttpCode(code);
    }
    return local(value);
  }

  String title(String value) {
    if (localeName == 'fr') return value;
    return value
        .replaceFirstMapped(RegExp(r'^Chaîne (\d+)$'), (m) => '$channel ${m[1]}')
        .replaceFirstMapped(RegExp(r'(^| · )Épisode (\d+)$'), (m) => '${m[1]}$episode ${m[2]}');
  }
}
