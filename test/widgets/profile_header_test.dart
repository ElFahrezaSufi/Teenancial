import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teenancial/widgets/home/profile_header.dart';

void main() {
  Future<void> pumpHeader(WidgetTester tester, int level) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileHeader(
            displayName: 'Poy',
            level: level,
            onProfileTap: () {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('badge level menampilkan level & tier Feen yang sesuai', (
    WidgetTester tester,
  ) async {
    await pumpHeader(tester, 5);
    expect(find.text('LV. 5'), findsOneWidget);
    expect(find.textContaining('Feen Rookie'), findsOneWidget);

    await pumpHeader(tester, 15);
    expect(find.text('LV. 15'), findsOneWidget);
    expect(find.textContaining('Feen Saver'), findsOneWidget);

    await pumpHeader(tester, 30);
    expect(find.text('LV. 30'), findsOneWidget);
    expect(find.textContaining('Feen Pro'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('sapaan memakai nama pengguna dengan tanda baca rapi', (
    WidgetTester tester,
  ) async {
    await pumpHeader(tester, 1);

    expect(find.text('Halo, Poy!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
