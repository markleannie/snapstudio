import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart' show OperatingSystem, open;
import 'package:snapstudio/core/data/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }

  test('creation metadata persists in the local SQLite gallery', () async {
    final database = AppDatabase.forTesting();
    addTearDown(database.close);
    final createdAt = DateTime(2026, 12, 9, 12, 30);
    final creation = Creation(
      id: 'test-creation',
      imagePath: '/local/strip.jpg',
      templateId: 'classic_4',
      filterName: 'Soft Pink',
      caption: 'Sunday memories',
      stickers: '["heart"]',
      createdAt: createdAt,
    );

    await database.ensureSchema();
    await database.saveCreation(creation);
    final rows = await database.allCreations();

    expect(rows, hasLength(1));
    expect(rows.single.id, creation.id);
    expect(rows.single.imagePath, creation.imagePath);
    expect(rows.single.caption, creation.caption);
    expect(rows.single.stickers, creation.stickers);
    expect(rows.single.createdAt, createdAt);

    await database.removeCreation(creation.id);
    expect(await database.allCreations(), isEmpty);
  });
}
