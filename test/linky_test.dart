import 'package:cnx_mobile/composants/linky.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Linky', () {
    test('novembre bleu en novembre, Noël en décembre, normal sinon', () {
      expect(
        cheminLinky(ExpressionLinky.content, maintenant: DateTime.utc(2026, 11, 6)),
        'assets/images/linky/novembre-bleu/buste-content.gif',
      );
      expect(
        cheminLinky(ExpressionLinky.oups, maintenant: DateTime.utc(2026, 12, 2)),
        'assets/images/linky/noel/tete-oups.gif',
      );
      expect(
        cheminLinky(ExpressionLinky.celebre, maintenant: DateTime.utc(2027, 1, 10)),
        'assets/images/linky/celebre.gif',
      );
    });

    test('date du Gabon : le 30 novembre à 23 h 30 UTC, on est déjà en décembre', () {
      expect(evenementLinkyDuJour(DateTime.utc(2026, 11, 30, 23, 30)), 'noel');
      expect(evenementLinkyDuJour(DateTime.utc(2026, 10, 31, 22)), isNull);
    });
  });
}
