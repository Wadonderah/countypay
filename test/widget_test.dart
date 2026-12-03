import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:countypay/app.dart';
import 'package:countypay/config/environment.dart';

void main() {
  testWidgets('CountyPay app loads without crashing', (tester) async {
    await Environment.load();

    await tester.pumpWidget(const CountyPayApp());

    expect(find.byType(Scaffold), findsWidgets);
  });
}
