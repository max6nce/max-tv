enum Category {
  live('TV en direct'),
  film('Films'),
  series('Séries');

  const Category(this.label);
  final String label;
}

class Playlist {
  const Playlist(this.id, this.name, this.source, this.size, {this.xtream = false});
  final bool xtream;
  final int id;
  final String name;
  final String? source;
  final int size;
}

class Channel {
  const Channel({
    required this.id,
    required this.title,
    required this.url,
    required this.group,
    required this.category,
    required this.attributes,
    required this.playlist,
    required this.favorite,
    this.logo,
    this.playlistId = 0,
    this.programmes = const [],
  });

  final int id;
  final String title;
  final String url;
  final String group;
  final Category category;
  final String? logo;
  final Map<String, String> attributes;
  final String playlist;
  final bool favorite;
  final int playlistId;
  final List<Programme> programmes;
  bool get isShow => url.startsWith('xtream:show:');

  Map<String, String> get headers => {
    for (final (key, header) in const [
      ('http-user-agent', 'User-Agent'),
      ('http-referrer', 'Referer'),
    ])
      if (attributes[key] case final String value)
        if (!value.contains(RegExp(r'[\x00-\x1f\x7f]')) && value.length <= 1024) header: value,
  };
}

typedef ChannelFilter = ({
  int? playlist,
  String? group,
  Category? category,
  bool favorites,
  String query,
});

class PlaylistException implements Exception {
  const PlaylistException(this.message);
  final String message;
}

class ImportResult {
  const ImportResult(this.count, this.skipped, {this.guideUnavailable = false});
  final bool guideUnavailable;
  final int count;
  final int skipped;
}

class Programme {
  const Programme(this.start, this.end, this.title, this.description);
  final DateTime start;
  final DateTime end;
  final String title;
  final String description;

  String get time {
    final local = start.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
