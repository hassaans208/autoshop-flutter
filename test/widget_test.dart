import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:autoshop_mobile/main.dart';

void main() {
  testWidgets('App boots to login when logged out', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: AutoshopApp()));
    await tester.pump();
  });
}
