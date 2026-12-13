import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sembast_web/sembast_web.dart';

import '../models/studio.dart';

/// Database internal lokal berbasis Sembast (IndexedDB pada Flutter Web).
/// Digunakan untuk cache data studio (fallback offline) dan riwayat pencarian.
class LocalDbService {
  LocalDbService._();
  static final LocalDbService instance = LocalDbService._();

  static const String _dbName = 'mystudio_local.db';

  final StoreRef<String, Map<String, Object?>> _studiosStore =
      stringMapStoreFactory.store('studios_cache');
  final StoreRef<int, Map<String, Object?>> _searchHistoryStore =
      intMapStoreFactory.store('search_history');

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final factory = kIsWeb ? databaseFactoryWeb : databaseFactoryMemory;
    _db = await factory.openDatabase(_dbName);
    return _db!;
  }

  /// Menyimpan daftar studio dari Firestore ke database lokal sebagai cache.
  Future<void> cacheStudios(List<Studio> studios) async {
    final db = await database;
    await db.transaction((tx) async {
      await _studiosStore.delete(tx);
      for (final studio in studios) {
        final key = studio.studioId.isNotEmpty
            ? studio.studioId
            : 'studio_${studio.id}';
        await _studiosStore.record(key).put(tx, studio.toMap());
      }
    });
  }

  /// Mengambil daftar studio dari cache lokal saat offline atau Firestore gagal.
  Future<List<Studio>> getCachedStudios() async {
    final db = await database;
    final snapshots = await _studiosStore.find(
      db,
      finder: Finder(sortOrders: [SortOrder('id')]),
    );
    return snapshots
        .map(
          (snap) => Studio.fromMap(
            Map<String, dynamic>.from(snap.value),
            docId: snap.key,
          ),
        )
        .toList();
  }

  /// Menyimpan riwayat filter pencarian terbaru (maksimal 5 entri terakhir).
  Future<void> saveSearchHistory({
    required String location,
    required String category,
    required int people,
    required String cooling,
    required int durationHours,
    required int minBudget,
    required int maxBudget,
  }) async {
    final db = await database;
    await _searchHistoryStore.add(db, {
      'location': location,
      'category': category,
      'people': people,
      'cooling': cooling,
      'durationHours': durationHours,
      'minBudget': minBudget,
      'maxBudget': maxBudget,
      'savedAt': DateTime.now().toIso8601String(),
    });

    final all = await _searchHistoryStore.find(
      db,
      finder: Finder(sortOrders: [SortOrder(Field.key, false)]),
    );
    if (all.length > 5) {
      for (final old in all.skip(5)) {
        await _searchHistoryStore.record(old.key).delete(db);
      }
    }
  }

  /// Mengambil maksimal 5 riwayat pencarian terbaru dari database lokal.
  Future<List<Map<String, dynamic>>> getSearchHistory() async {
    final db = await database;
    final snapshots = await _searchHistoryStore.find(
      db,
      finder: Finder(sortOrders: [SortOrder(Field.key, false)]),
    );
    return snapshots
        .map((snap) => Map<String, dynamic>.from(snap.value))
        .toList();
  }

  /// Menghapus seluruh riwayat pencarian lokal.
  Future<void> clearSearchHistory() async {
    final db = await database;
    await _searchHistoryStore.delete(db);
  }
}
