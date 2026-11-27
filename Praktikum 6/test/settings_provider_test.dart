import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resepku/providers/settings_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test(
    'pembukaan pertama memakai list, tema terang, dan urutan terbaru',
    () async {
      final settings = SettingsProvider();
      await settings.load();

      expect(settings.isGrid, isFalse);
      expect(settings.isDark, isFalse);
      expect(settings.themeMode, ThemeMode.light);
      expect(settings.favoriteSort, FavoriteSort.newest);
    },
  );

  test(
    'grid, tema, dan urutan tetap tersimpan setelah provider dibuat ulang',
    () async {
      final first = SettingsProvider();
      await first.setGrid(true);
      await first.setDark(true);
      await first.setFavoriteSort(FavoriteSort.name);

      final reopened = SettingsProvider();
      await reopened.load();
      expect(reopened.isGrid, isTrue);
      expect(reopened.themeMode, ThemeMode.dark);
      expect(reopened.favoriteSort, FavoriteSort.name);
    },
  );

  test('perubahan memberi tahu listener', () async {
    final settings = SettingsProvider();
    var notifications = 0;
    settings.addListener(() => notifications++);

    await settings.setDark(true);
    expect(settings.isDark, isTrue);
    expect(notifications, 1);
  });
}
