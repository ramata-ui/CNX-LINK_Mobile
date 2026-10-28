import 'package:flutter_test/flutter_test.dart';

import 'package:cnx_mobile/application.dart';

void main() {
  testWidgets("L'application démarre et affiche CNX Link", (tester) async {
    await tester.pumpWidget(const ApplicationCnx());

    expect(find.text('CNX Link'), findsOneWidget);
  });
}
