import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_room_management/main.dart';

void main() {
  testWidgets('Launcher shows both surfaces', (tester) async {
    await tester.pumpWidget(const LauncherApp());
    expect(find.text('Display / Kiosk'), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsOneWidget);
  });
}
