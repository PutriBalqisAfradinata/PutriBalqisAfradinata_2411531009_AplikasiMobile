import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resepku/models/recipe.dart';

const recipesJson = '''
{
  "recipes": [
    {
      "id": 1,
      "name": "Classic Margherita Pizza",
      "cuisine": "Italian",
      "difficulty": "Easy",
      "prepTimeMinutes": 10,
      "cookTimeMinutes": 15,
      "servings": 2,
      "caloriesPerServing": 300,
      "rating": 4.6,
      "image": "https://example.com/pizza.jpg",
      "ingredients": ["Dough", "Tomato", "Cheese"],
      "instructions": ["Prepare dough", "Bake pizza"]
    }
  ],
  "total": 1,
  "skip": 0,
  "limit": 50
}
''';

Recipe sampleRecipe() => Recipe.fromJson(
  (jsonDecode(recipesJson)['recipes'] as List).first as Map<String, dynamic>,
);

http.Client okClient() => MockClient((request) async {
  if (request.method == 'GET' && request.url.path.endsWith('/recipes/search')) {
    return http.Response(recipesJson, 200);
  }
  return http.Response(recipesJson, 200);
});
