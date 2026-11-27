import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:resepku/main.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/pages/favorite_page.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/providers/settings_provider.dart';
import 'package:resepku/services/recipe_service.dart';
import 'package:resepku/widgets/recipe_grid_card.dart';
import 'package:resepku/widgets/recipe_tile.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fakes.dart';
import 'fixtures.dart';

Widget buildApp(
  http.Client client, {
  MemoryFavoriteStore? store,
  SettingsProvider? settings,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(
        value: settings ?? SettingsProvider(),
      ),
      ChangeNotifierProvider<FavoriteProvider>(
        create: (_) => FavoriteProvider(store ?? MemoryFavoriteStore())..load(),
      ),
      Provider<RecipeService>(
        create: (_) => RecipeService(client: client),
        dispose: (_, service) => service.close(),
      ),
    ],
    child: const ResepKuApp(),
  );
}

void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('grid setting loads from saved preferences', (tester) async {
    usePhoneSize(tester);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          SettingsProvider.keyGrid: true,
        });
    final settings = SettingsProvider();
    await settings.load();

    await tester.pumpWidget(buildApp(okClient(), settings: settings));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeGridCard), findsWidgets);
    expect(find.byType(RecipeTile), findsNothing);
  });

  testWidgets('saved favorite and note appear after app opens', (tester) async {
    usePhoneSize(tester);
    final store = MemoryFavoriteStore([
      Favorite(
        recipe: sampleRecipe(),
        savedAt: DateTime(2026, 10, 1),
        note: 'Tambah keju',
      ),
    ]);

    await tester.pumpWidget(buildApp(okClient(), store: store));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Favorit saya'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritePage), findsOneWidget);
    expect(find.text('Classic Margherita Pizza'), findsOneWidget);
    expect(find.textContaining('Tambah keju'), findsOneWidget);
  });
}
