import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

class Creation {
  const Creation({
    required this.id,
    required this.imagePath,
    required this.templateId,
    required this.filterName,
    required this.caption,
    required this.stickers,
    required this.createdAt,
  });
  final String id;
  final String imagePath;
  final String templateId;
  final String filterName;
  final String caption;
  final String stickers;
  final DateTime createdAt;
}

class AppDatabase extends GeneratedDatabase {
  AppDatabase() : super(driftDatabase(name: 'snapstudio'));
  AppDatabase.forTesting() : super(NativeDatabase.memory());
  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo> get allTables => const [];

  Future<void> ensureSchema() async {
    await customStatement('''
    CREATE TABLE IF NOT EXISTS creations (
      id TEXT PRIMARY KEY NOT NULL,
      image_path TEXT NOT NULL,
      template_id TEXT NOT NULL,
      filter_name TEXT NOT NULL,
      caption TEXT NOT NULL DEFAULT '',
      stickers TEXT NOT NULL DEFAULT '[]',
      created_at TEXT NOT NULL
    )
  ''');
    final columns = await customSelect('PRAGMA table_info(creations)').get();
    final names = columns.map((row) => row.read<String>('name')).toSet();
    if (!names.contains('caption')) {
      await customStatement(
        "ALTER TABLE creations ADD COLUMN caption TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!names.contains('stickers')) {
      await customStatement(
        "ALTER TABLE creations ADD COLUMN stickers TEXT NOT NULL DEFAULT '[]'",
      );
    }
  }

  Future<List<Creation>> allCreations() async {
    await ensureSchema();
    final rows = await customSelect(
      'SELECT * FROM creations ORDER BY created_at DESC',
    ).get();
    return rows
        .map(
          (row) => Creation(
            id: row.read<String>('id'),
            imagePath: row.read<String>('image_path'),
            templateId: row.read<String>('template_id'),
            filterName: row.read<String>('filter_name'),
            caption: row.read<String>('caption'),
            stickers: row.read<String>('stickers'),
            createdAt:
                DateTime.tryParse(row.read<String>('created_at')) ??
                DateTime.now(),
          ),
        )
        .toList();
  }

  Future<void> saveCreation(Creation creation) => customStatement(
    'INSERT OR REPLACE INTO creations (id, image_path, template_id, filter_name, caption, stickers, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [
      creation.id,
      creation.imagePath,
      creation.templateId,
      creation.filterName,
      creation.caption,
      creation.stickers,
      creation.createdAt.toIso8601String(),
    ],
  );

  Future<void> removeCreation(String id) =>
      customStatement('DELETE FROM creations WHERE id = ?', [id]);
}
