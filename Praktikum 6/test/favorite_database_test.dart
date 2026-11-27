import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/models/recipe.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const rendang = Recipe(
  id: 1,
  name: 'Rendang',
  cuisine: 'Indonesian',
  difficulty: 'Hard',
  prepTimeMinutes: 30,
  cookTimeMinutes: 180,
  servings: 6,
  caloriesPerServing: 450,
  rating: 4.9,
  image: '',
  ingredients: ['Daging sapi', 'Santan', 'Cabai'],
  instructions: ['Tumis bumbu.', 'Masak hingga kering.'],
);

const soto = Recipe(
  id: 2,
  name: 'Soto Padang',
  cuisine: 'Indonesian',
  difficulty: 'Medium',
  prepTimeMinutes: 20,
  cookTimeMinutes: 60,
  servings: 4,
  caloriesPerServing: 300,
  rating: 4.7,
  image: '',
  ingredients: ['Daging sapi', 'Bihun'],
);

final favRendang = Favorite(recipe: rendang, savedAt: DateTime(2026, 10, 1));
final favSoto = Favorite(recipe: soto, savedAt: DateTime(2026, 10, 2));

void main() {
  sqfliteFfiInit();
  late FavoriteDatabase database;

  setUp(() {
    database = FavoriteDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() => database.close());

  test('insert dan getAll mengurutkan terbaru di atas', () async {
    await database.insert(favRendang);
    await database.insert(favSoto);
    final items = await database.getAll();
    expect(items.map((item) => item.recipe.name), ['Soto Padang', 'Rendang']);
  });

  test('resep disimpan lengkap, termasuk bahan dan langkah', () async {
    await database.insert(favRendang);
    final saved = (await database.getAll()).single;
    expect(saved.recipe.ingredients, rendang.ingredients);
    expect(saved.recipe.instructions, hasLength(2));
    expect(saved.savedAt, DateTime(2026, 10, 1));
  });

  test('updateNote, delete, dan deleteAll bekerja', () async {
    await database.insert(favRendang);
    await database.insert(favSoto);
    await database.updateNote(1, 'Kurangi santan');
    expect((await database.getAll()).last.note, 'Kurangi santan');

    await database.delete(1);
    expect((await database.getAll()).map((item) => item.recipe.id), [2]);
    await database.deleteAll();
    expect(await database.getAll(), isEmpty);
  });

  test('incrementCooked menambah jumlah resep dimasak', () async {
    await database.insert(favRendang);
    await database.incrementCooked(rendang.id);
    await database.incrementCooked(rendang.id);
    expect((await database.getAll()).single.cookedCount, 2);
  });

  test(
    'migrasi versi 1 ke 3 mempertahankan favorit dan menambah kolom baru',
    () async {
      final directory = await Directory.systemTemp.createTemp('resepku_test');
      final oldPath = p.join(directory.path, 'legacy.db');
      final oldDatabase = await databaseFactoryFfi.openDatabase(
        oldPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) => db.execute('''
          CREATE TABLE favorites (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            data TEXT NOT NULL,
            saved_at INTEGER NOT NULL
          )
        '''),
        ),
      );
      final row = favRendang.toMap();
      await oldDatabase.insert('favorites', {
        for (final key in ['id', 'name', 'data', 'saved_at']) key: row[key],
      });
      await oldDatabase.close();

      final upgraded = FavoriteDatabase(
        factory: databaseFactoryFfi,
        path: oldPath,
      );
      final items = await upgraded.getAll();
      expect(items.single.recipe.name, 'Rendang');
      expect(items.single.note, '');
      expect(items.single.cookedCount, 0);
      await upgraded.updateNote(1, 'Pedas');
      expect((await upgraded.getAll()).single.note, 'Pedas');
      await upgraded.incrementCooked(1);
      expect((await upgraded.getAll()).single.cookedCount, 1);

      await upgraded.close();
      await directory.delete(recursive: true);
    },
  );
}
