import 'package:flutter_test/flutter_test.dart';
import 'package:gaming_hub/main.dart';

void main() {
  test('Game reads real fields returned by RAWG', () {
    final game = Game.fromJson({
      'id': 45,
      'name': 'Sample Game',
      'background_image': 'https://example.com/game.jpg',
      'released': '2025-01-01',
      'rating': 4.5,
    });

    expect(game.id, 45);
    expect(game.name, 'Sample Game');
    expect(game.rating, 4.5);
  });
}
