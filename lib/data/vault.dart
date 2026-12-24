import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Only the random database key is held by the platform credential store.
Future<String> catalogKey({
  String slot = 'max_tv.catalog.v1',
  bool allowCreation = true,
}) async {
  const storage = FlutterSecureStorage(aOptions: AndroidOptions(resetOnError: false));
  final saved = await storage.read(key: slot);
  if (saved != null) return saved;
  if (!allowCreation) {
    throw StateError('Clé du catalogue inaccessible.');
  }
  final random = Random.secure();
  final value = List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  await storage.write(key: slot, value: value);
  if (await storage.read(key: slot) != value) {
    throw StateError('Coffre sécurisé indisponible.');
  }
  return value;
}
