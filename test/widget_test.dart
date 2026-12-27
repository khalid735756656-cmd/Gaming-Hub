import 'package:flutter_test/flutter_test.dart';
import 'package:gaming_hub/main.dart';

void main() {
  test('RAWG game fields are parsed', () {
    final game = Game.fromJson({'id':45,'name':'Sample','background_image':'https://example.com/a.jpg','released':'2025-01-01','rating':4.5,'genres':[{'name':'Action'}],'platforms':[{'platform':{'name':'PC'}}]});
    expect(game.id,45); expect(game.name,'Sample'); expect(game.rating,4.5);
    expect(game.genres,contains('Action')); expect(game.platforms,contains('PC'));
  });
  test('password policy accepts valid password and rejects symbols', () {
    bool valid(String p)=>p.length>=8&&RegExp(r'[A-Z]').hasMatch(p)&&RegExp(r'[a-z]').hasMatch(p)&&RegExp(r'[0-9]').hasMatch(p)&&RegExp(r'^[A-Za-z0-9]+$').hasMatch(p);
    expect(valid('GameHub12'),isTrue); expect(valid('gamehub12'),isFalse); expect(valid('GameHub!!'),isFalse);
  });
}
