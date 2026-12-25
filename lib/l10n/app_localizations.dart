import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('fr')];

  /// No description provided for @retryStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage unavailable. Retry'**
  String get retryStorage;

  /// No description provided for @globalSearch.
  ///
  /// In en, this message translates to:
  /// **'Search all'**
  String get globalSearch;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get resume;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'Nothing to resume'**
  String get noHistory;

  /// No description provided for @removeHistory.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get removeHistory;

  /// No description provided for @addViewer.
  ///
  /// In en, this message translates to:
  /// **'Add a viewer'**
  String get addViewer;

  /// No description provided for @viewerName.
  ///
  /// In en, this message translates to:
  /// **'Viewer name'**
  String get viewerName;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @accent.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accent;

  /// No description provided for @coral.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get coral;

  /// No description provided for @mint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get mint;

  /// No description provided for @blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// No description provided for @lilac.
  ///
  /// In en, this message translates to:
  /// **'Lilac'**
  String get lilac;

  /// No description provided for @amber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get amber;

  /// No description provided for @autoplay.
  ///
  /// In en, this message translates to:
  /// **'Autoplay next episode'**
  String get autoplay;

  /// No description provided for @viewers.
  ///
  /// In en, this message translates to:
  /// **'Viewer profiles'**
  String get viewers;

  /// No description provided for @shared.
  ///
  /// In en, this message translates to:
  /// **'Playlists are shared. Each viewer has separate favorites and playback history.'**
  String get shared;

  /// No description provided for @mainViewer.
  ///
  /// In en, this message translates to:
  /// **'Main profile'**
  String get mainViewer;

  /// No description provided for @pip.
  ///
  /// In en, this message translates to:
  /// **'Picture in picture'**
  String get pip;

  /// No description provided for @pipError.
  ///
  /// In en, this message translates to:
  /// **'Picture in picture unavailable.'**
  String get pipError;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live TV'**
  String get live;

  /// No description provided for @movies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get movies;

  /// No description provided for @series.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get series;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @watching.
  ///
  /// In en, this message translates to:
  /// **'Continue watching'**
  String get watching;

  /// No description provided for @liveShort.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveShort;

  /// No description provided for @liveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveBadge;

  /// No description provided for @importPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Import a playlist'**
  String get importPlaylist;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get darkTheme;

  /// No description provided for @unfavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get unfavorite;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get favorite;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save favorite.'**
  String get saveError;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get groups;

  /// No description provided for @filtersError.
  ///
  /// In en, this message translates to:
  /// **'Filters unavailable.'**
  String get filtersError;

  /// No description provided for @noList.
  ///
  /// In en, this message translates to:
  /// **'No playlists imported'**
  String get noList;

  /// No description provided for @noMatch.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noMatch;

  /// No description provided for @noFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites'**
  String get noFavorites;

  /// No description provided for @noItems.
  ///
  /// In en, this message translates to:
  /// **'This section is empty'**
  String get noItems;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'My library'**
  String get library;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Channel, movie, series, category…'**
  String get hint;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @listFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not read the playlist. Retry'**
  String get listFailure;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @nextProgram.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get nextProgram;

  /// No description provided for @section.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get section;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get group;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @director.
  ///
  /// In en, this message translates to:
  /// **'Director'**
  String get director;

  /// No description provided for @cast.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get cast;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get summary;

  /// No description provided for @releaseDate.
  ///
  /// In en, this message translates to:
  /// **'Release date'**
  String get releaseDate;

  /// No description provided for @tvId.
  ///
  /// In en, this message translates to:
  /// **'TV ID'**
  String get tvId;

  /// No description provided for @tvName.
  ///
  /// In en, this message translates to:
  /// **'TV name'**
  String get tvName;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @shift.
  ///
  /// In en, this message translates to:
  /// **'TV offset'**
  String get shift;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Catch-up'**
  String get replay;

  /// No description provided for @recording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recording;

  /// No description provided for @number.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get number;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @seasons.
  ///
  /// In en, this message translates to:
  /// **'View seasons'**
  String get seasons;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @credentials.
  ///
  /// In en, this message translates to:
  /// **'Server and credentials'**
  String get credentials;

  /// No description provided for @fromUrl.
  ///
  /// In en, this message translates to:
  /// **'From a URL'**
  String get fromUrl;

  /// No description provided for @link.
  ///
  /// In en, this message translates to:
  /// **'M3U or M3U8 link'**
  String get link;

  /// No description provided for @localFile.
  ///
  /// In en, this message translates to:
  /// **'Local file'**
  String get localFile;

  /// No description provided for @playlistHere.
  ///
  /// In en, this message translates to:
  /// **'Playlist on this device'**
  String get playlistHere;

  /// No description provided for @badge.
  ///
  /// In en, this message translates to:
  /// **'MAX TV   /   BETA 1'**
  String get badge;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Add your first source'**
  String get welcome;

  /// No description provided for @intro.
  ///
  /// In en, this message translates to:
  /// **'Keep your channels, movies and series together in one library.'**
  String get intro;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Max TV provides no channels. Only import content you are authorized to watch.'**
  String get disclaimer;

  /// No description provided for @guideError.
  ///
  /// In en, this message translates to:
  /// **' · TV guide unavailable'**
  String get guideError;

  /// No description provided for @pickerError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file picker.'**
  String get pickerError;

  /// No description provided for @importError.
  ///
  /// In en, this message translates to:
  /// **'Could not import this source. Check the file and available storage.'**
  String get importError;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Xtream Codes sign-in'**
  String get login;

  /// No description provided for @refreshProfile.
  ///
  /// In en, this message translates to:
  /// **'Refresh profile'**
  String get refreshProfile;

  /// No description provided for @refreshList.
  ///
  /// In en, this message translates to:
  /// **'Refresh playlist'**
  String get refreshList;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get server;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @pick.
  ///
  /// In en, this message translates to:
  /// **'Choose an M3U or M3U8 file'**
  String get pick;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Playlist URL'**
  String get address;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Profile name (optional)'**
  String get profileName;

  /// No description provided for @listName.
  ///
  /// In en, this message translates to:
  /// **'Playlist name (optional)'**
  String get listName;

  /// No description provided for @secureLogin.
  ///
  /// In en, this message translates to:
  /// **'Use HTTPS. HTTP sends credentials in plain text. Signing in again updates the existing account.'**
  String get secureLogin;

  /// No description provided for @replaceList.
  ///
  /// In en, this message translates to:
  /// **'A file with the same playlist name updates the existing playlist.'**
  String get replaceList;

  /// No description provided for @secureList.
  ///
  /// In en, this message translates to:
  /// **'The address and channels will be saved on this device. Use HTTPS when possible.'**
  String get secureList;

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get importing;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get connect;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @playback.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playback;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Playback options'**
  String get options;

  /// No description provided for @exitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get exitFullscreen;

  /// No description provided for @fullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get fullscreen;

  /// No description provided for @subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitles;

  /// No description provided for @fit.
  ///
  /// In en, this message translates to:
  /// **'Fit to screen'**
  String get fit;

  /// No description provided for @cover.
  ///
  /// In en, this message translates to:
  /// **'Fill screen'**
  String get cover;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get restart;

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Video quality'**
  String get quality;

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get auto;

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio track'**
  String get audio;

  /// No description provided for @noAudio.
  ///
  /// In en, this message translates to:
  /// **'No audio tracks detected'**
  String get noAudio;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @loadSubs.
  ///
  /// In en, this message translates to:
  /// **'Load an SRT or VTT file'**
  String get loadSubs;

  /// No description provided for @subLimit.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 · 2 MiB maximum'**
  String get subLimit;

  /// No description provided for @positionError.
  ///
  /// In en, this message translates to:
  /// **'Could not save playback position.'**
  String get positionError;

  /// No description provided for @optionError.
  ///
  /// In en, this message translates to:
  /// **'This option or file is unavailable.'**
  String get optionError;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Stream unavailable'**
  String get offline;

  /// No description provided for @checkNetwork.
  ///
  /// In en, this message translates to:
  /// **'Check your connection or try another channel.'**
  String get checkNetwork;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @resumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Resume playback'**
  String get resumeTitle;

  /// No description provided for @prev.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get prev;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @noSeasons.
  ///
  /// In en, this message translates to:
  /// **'Seasons unavailable.'**
  String get noSeasons;

  /// No description provided for @cached.
  ///
  /// In en, this message translates to:
  /// **'Server unavailable · Showing saved episodes'**
  String get cached;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Remove account?'**
  String get deleteAccount;

  /// No description provided for @deleteList.
  ///
  /// In en, this message translates to:
  /// **'Remove playlist?'**
  String get deleteList;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeError.
  ///
  /// In en, this message translates to:
  /// **'Could not remove item.'**
  String get removeError;

  /// No description provided for @lists.
  ///
  /// In en, this message translates to:
  /// **'My playlists'**
  String get lists;

  /// No description provided for @addList.
  ///
  /// In en, this message translates to:
  /// **'Add a playlist or account'**
  String get addList;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @encrypted.
  ///
  /// In en, this message translates to:
  /// **'Library encrypted on this device'**
  String get encrypted;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Max TV collects no usage statistics. Your playlist sources receive requests for content and logos.'**
  String get statistics;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear playback history'**
  String get clearHistory;

  /// No description provided for @confirmClear.
  ///
  /// In en, this message translates to:
  /// **'Clear playback history?'**
  String get confirmClear;

  /// No description provided for @clearInfo.
  ///
  /// In en, this message translates to:
  /// **'Saved positions for this viewer will be deleted. Favorites will be kept.'**
  String get clearInfo;

  /// No description provided for @cleared.
  ///
  /// In en, this message translates to:
  /// **'Playback history cleared.'**
  String get cleared;

  /// No description provided for @clearError.
  ///
  /// In en, this message translates to:
  /// **'Could not clear playback history.'**
  String get clearError;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Max TV  •  0.2.0 beta 1  •  GPLv3'**
  String get version;

  /// No description provided for @sources.
  ///
  /// In en, this message translates to:
  /// **'No channels are included. Use trusted sources and prefer HTTPS.'**
  String get sources;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get licenses;

  /// No description provided for @ungrouped.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get ungrouped;

  /// No description provided for @season.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get season;

  /// No description provided for @episode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get episode;

  /// No description provided for @channel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get channel;

  /// No description provided for @video.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get video;

  /// No description provided for @track.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get track;

  /// No description provided for @resolution.
  ///
  /// In en, this message translates to:
  /// **'Received video'**
  String get resolution;

  /// No description provided for @reconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get reconnect;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String items(int count);

  /// No description provided for @episodes.
  ///
  /// In en, this message translates to:
  /// **'{count} episode(s)'**
  String episodes(int count);

  /// No description provided for @ignored.
  ///
  /// In en, this message translates to:
  /// **' · {count} skipped'**
  String ignored(int count);

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'{count} item(s) imported'**
  String imported(int count);

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Refresh “{name}” from its source? Favorites for retained streams will be preserved.'**
  String update(String name);

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'“{name}”, its channels and favorites will be removed for all viewers on this device. The original file will be kept.'**
  String confirmDelete(String name);

  /// No description provided for @errorEncryptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Encryption unavailable.'**
  String get errorEncryptionUnavailable;

  /// No description provided for @errorLibraryBusy.
  ///
  /// In en, this message translates to:
  /// **'Library busy.'**
  String get errorLibraryBusy;

  /// No description provided for @errorCouldNotAccessTheLocalLibrary.
  ///
  /// In en, this message translates to:
  /// **'Could not access the local library.'**
  String get errorCouldNotAccessTheLocalLibrary;

  /// No description provided for @errorRemotePlaylistNotFound.
  ///
  /// In en, this message translates to:
  /// **'Remote playlist not found.'**
  String get errorRemotePlaylistNotFound;

  /// No description provided for @errorRedirectRefusedUseTheProviderS.
  ///
  /// In en, this message translates to:
  /// **'Redirect refused. Use the provider’s final link.'**
  String get errorRedirectRefusedUseTheProviderS;

  /// No description provided for @errorHttpErrorCodeCheckTheSource.
  ///
  /// In en, this message translates to:
  /// **'HTTP error {code}. Check the source and your access rights.'**
  String errorHttpErrorCodeCheckTheSource(String code);

  /// No description provided for @errorPlaylistExceedsMib.
  ///
  /// In en, this message translates to:
  /// **'Playlist exceeds 64 MiB.'**
  String get errorPlaylistExceedsMib;

  /// No description provided for @errorThisUrlReturnsAWebPage.
  ///
  /// In en, this message translates to:
  /// **'This URL returns a web page. Use the direct playlist link.'**
  String get errorThisUrlReturnsAWebPage;

  /// No description provided for @errorConnectionTimedOutTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Try again.'**
  String get errorConnectionTimedOutTryAgain;

  /// No description provided for @errorCouldNotVerifyTheSourceCertificate.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the source certificate.'**
  String get errorCouldNotVerifyTheSourceCertificate;

  /// No description provided for @errorConnectionInterruptedCheckTheNetworkAnd.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted. Check the network and address.'**
  String get errorConnectionInterruptedCheckTheNetworkAnd;

  /// No description provided for @errorEnterAValidHttpOrHttps.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTP or HTTPS URL.'**
  String get errorEnterAValidHttpOrHttps;

  /// No description provided for @errorInvalidPlaylistFormatOrEncoding.
  ///
  /// In en, this message translates to:
  /// **'Invalid playlist format or encoding.'**
  String get errorInvalidPlaylistFormatOrEncoding;

  /// No description provided for @errorCouldNotReadTheSelectedFile.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected file.'**
  String get errorCouldNotReadTheSelectedFile;

  /// No description provided for @errorLineTooLongCheckTheFile.
  ///
  /// In en, this message translates to:
  /// **'Line too long. Check the file format.'**
  String get errorLineTooLongCheckTheFile;

  /// No description provided for @errorSourceContainsNoMUPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Source contains no M3U playlist.'**
  String get errorSourceContainsNoMUPlaylist;

  /// No description provided for @errorLocalHlsManifestImportItsUrl.
  ///
  /// In en, this message translates to:
  /// **'Local HLS manifest. Import its URL or an HTTP(S) channel list.'**
  String get errorLocalHlsManifestImportItsUrl;

  /// No description provided for @errorInvalidHlsManifest.
  ///
  /// In en, this message translates to:
  /// **'Invalid HLS manifest.'**
  String get errorInvalidHlsManifest;

  /// No description provided for @errorMaximumOfChannelsPerPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Maximum of 250,000 channels per playlist.'**
  String get errorMaximumOfChannelsPerPlaylist;

  /// No description provided for @errorNoValidHttpOrHttpsChannels.
  ///
  /// In en, this message translates to:
  /// **'No valid HTTP or HTTPS channels in this playlist.'**
  String get errorNoValidHttpOrHttpsChannels;

  /// No description provided for @errorTvGuideTooLarge.
  ///
  /// In en, this message translates to:
  /// **'TV guide too large.'**
  String get errorTvGuideTooLarge;

  /// No description provided for @errorProfileNotFound.
  ///
  /// In en, this message translates to:
  /// **'Profile not found.'**
  String get errorProfileNotFound;

  /// No description provided for @errorSecureStorageIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Secure storage is required.'**
  String get errorSecureStorageIsRequired;

  /// No description provided for @errorSeriesNotFound.
  ///
  /// In en, this message translates to:
  /// **'Series not found.'**
  String get errorSeriesNotFound;

  /// No description provided for @errorUnreadableXtreamLibrary.
  ///
  /// In en, this message translates to:
  /// **'Unreadable Xtream library.'**
  String get errorUnreadableXtreamLibrary;

  /// No description provided for @errorNoContentAvailableForThisProfile.
  ///
  /// In en, this message translates to:
  /// **'No content available for this profile.'**
  String get errorNoContentAvailableForThisProfile;

  /// No description provided for @errorCouldNotSyncThisXtreamCodes.
  ///
  /// In en, this message translates to:
  /// **'Could not sync this Xtream Codes profile.'**
  String get errorCouldNotSyncThisXtreamCodes;

  /// No description provided for @errorNoEpisodesAvailableForThisSeries.
  ///
  /// In en, this message translates to:
  /// **'No episodes available for this series.'**
  String get errorNoEpisodesAvailableForThisSeries;

  /// No description provided for @errorSignInFailedCheckYourUsername.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check your username and password.'**
  String get errorSignInFailedCheckYourUsername;

  /// No description provided for @errorInvalidXtreamCodesResponseCheckThe.
  ///
  /// In en, this message translates to:
  /// **'Invalid Xtream Codes response. Check the server address.'**
  String get errorInvalidXtreamCodesResponseCheckThe;

  /// No description provided for @errorEnterYourUsernameAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your username and password.'**
  String get errorEnterYourUsernameAndPassword;

  /// No description provided for @errorEnterAnHttpSServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter an HTTP(S) server URL without credentials or parameters.'**
  String get errorEnterAnHttpSServerUrl;

  /// No description provided for @errorRedirectRefusedEnterTheFinalServer.
  ///
  /// In en, this message translates to:
  /// **'Redirect refused. Enter the final server address.'**
  String get errorRedirectRefusedEnterTheFinalServer;

  /// No description provided for @errorServerUnavailableHttpCode.
  ///
  /// In en, this message translates to:
  /// **'Server unavailable (HTTP {code}).'**
  String errorServerUnavailableHttpCode(String code);

  /// No description provided for @errorServerResponseTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Server response too large.'**
  String get errorServerResponseTooLarge;

  /// No description provided for @errorServerTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Server timed out.'**
  String get errorServerTimedOut;

  /// No description provided for @errorCouldNotVerifyTheServerCertificate.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the server certificate.'**
  String get errorCouldNotVerifyTheServerCertificate;

  /// No description provided for @errorServerUnreachableCheckTheAddressAnd.
  ///
  /// In en, this message translates to:
  /// **'Server unreachable. Check the address and network.'**
  String get errorServerUnreachableCheckTheAddressAnd;

  /// No description provided for @errorThisXtreamCodesProfileHasExpired.
  ///
  /// In en, this message translates to:
  /// **'This Xtream Codes profile has expired.'**
  String get errorThisXtreamCodesProfileHasExpired;

  /// No description provided for @errorThisProfileIsDisabledOrSuspended.
  ///
  /// In en, this message translates to:
  /// **'This profile is disabled or suspended.'**
  String get errorThisProfileIsDisabledOrSuspended;

  /// No description provided for @errorLibraryTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Library too large.'**
  String get errorLibraryTooLarge;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
