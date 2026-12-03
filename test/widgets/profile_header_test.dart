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
    expect(find.text('  |  Feen Rookie'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tetap rapi tanpa overflow pada layar sempit 320 dp dengan nama panjang dan bingkai aktif',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.25),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ProfileHeader(
                  displayName: 'El Fahreza Sufi Pratama',
                  level: 30,
                  frameId: 'frame_gold',
                  onProfileTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Halo, El Fahreza Sufi Pratama!'), findsOneWidget);
      expect(find.text('  |  Feen Pro'), findsOneWidget);
    },
  );
}
