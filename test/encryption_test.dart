import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/domain/channel.dart';

void main() {
  test('Migration M3U chiffrée, favoris, réouverture et mauvaise clé', () async {
    final folder = await Directory.systemTemp.createTemp('maxtv-security');
    addTearDown(() => folder.delete(recursive: true));
    final path = '${folder.path}/tv.sqlite';
    final legacy = Catalog(path);
    await legacy.initialize();
    await legacy.importFile(
      'Playlist',
      bytes: utf8.encode('#EXTM3U\n#EXTINF:-1,Chaîne\nhttps://test.invalid/secret-migration'),
    );
    const all = (category: null, group: null, playlist: null, favorites: false, query: '');
    await legacy.setFavorite((await legacy.page(all)).single.id, true);
    expect(Catalog.mayCreateKey(path), isTrue);
    final encrypted = Catalog(path, key: 'ab' * 32);
    await encrypted.initialize();
    expect(Catalog.mayCreateKey(path), isFalse);
    expect((await encrypted.page(all)).single.favorite, isTrue);
    expect(latin1.decode(await File(path).readAsBytes()), isNot(contains('secret-migration')));
    await expectLater(
      Catalog(path, key: 'cd' * 32).initialize(),
      throwsA(isA<PlaylistException>()),
    );
    await expectLater(legacy.initialize(), throwsA(isA<PlaylistException>()));
    await encrypted.initialize();
    expect((await encrypted.page(all)).single.title, 'Chaîne');
  });
}
