import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:teenancial/config/app_routes.dart';
import 'package:teenancial/providers/auth_provider.dart';
import 'package:teenancial/screens/forgot_password_screen.dart';
import 'package:teenancial/widgets/common/custom_app_bar.dart';
import 'package:teenancial/widgets/common/custom_bottom_navbar.dart';
import 'package:teenancial/widgets/common/custom_filter_chip.dart';
import 'package:teenancial/widgets/home/action_menu.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  final Future<void> Function(String email) onSendPasswordResetEmail;

  _FakeAuthProvider({required this.onSendPasswordResetEmail});

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      onSendPasswordResetEmail(email);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ForgotPasswordScreen anti-enumerasi', () {
    Widget buildApp(_FakeAuthProvider authProvider) {
      final router = GoRouter(
        initialLocation: AppRoutes.forgotPassword,
        routes: [
          GoRoute(
            path: AppRoutes.forgotPassword,
            builder: (context, state) => const ForgotPasswordScreen(),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Halaman Login Mock')),
            ),
          ),
        ],
      );

      return ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp.router(routerConfig: router),
      );
    }

    testWidgets(
      'menampilkan pesan generik yang sama saat user-not-found dan kembali ke Login',
      (tester) async {
        final fakeAuth = _FakeAuthProvider(
          onSendPasswordResetEmail: (_) async {
            throw FirebaseAuthException(code: 'user-not-found');
          },
        );

        await tester.pumpWidget(buildApp(fakeAuth));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          'tidak.terdaftar@example.com',
        );
        await tester.ensureVisible(find.text('Kirim Tautan'));
        await tester.tap(find.text('Kirim Tautan'));
        await tester.pumpAndSettle();

        expect(find.text('Halaman Login Mock'), findsOneWidget);
        expect(
          find.text(ForgotPasswordScreen.genericResetSentMessage),
          findsOneWidget,
        );
        expect(find.textContaining('tidak terdaftar'), findsNothing);
      },
    );

    testWidgets(
      'tetap menampilkan pesan error saat too-many-requests dan tetap di layar Lupa Password',
      (tester) async {
        final fakeAuth = _FakeAuthProvider(
          onSendPasswordResetEmail: (_) async {
            throw FirebaseAuthException(code: 'too-many-requests');
          },
        );

        await tester.pumpWidget(buildApp(fakeAuth));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          'user@example.com',
        );
        await tester.ensureVisible(find.text('Kirim Tautan'));
        await tester.tap(find.text('Kirim Tautan'));
        await tester.pumpAndSettle();

        expect(find.text('Lupa Password?'), findsOneWidget);
        expect(find.textContaining('Terlalu banyak percobaan'), findsOneWidget);
      },
    );
  });

  group('Aksesibilitas komponen interaktif inti', () {
    testWidgets(
      'CustomFilterChip memakai InkWell, Semantics selected, dan merespons tap',
      (tester) async {
        bool tapped = false;
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: CustomFilterChip(
                    label: 'Pemasukan',
                    selected: true,
                    onTap: () => tapped = true,
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(InkWell), findsOneWidget);
          final chipSize = tester.getSize(find.byType(CustomFilterChip));
          expect(chipSize.height, greaterThanOrEqualTo(40));

          final semanticsNode =
              tester.getSemantics(find.byType(CustomFilterChip));
          expect(semanticsNode.label, contains('Pemasukan'));

          await tester.tap(find.text('Pemasukan'));
          await tester.pump();
          expect(tapped, isTrue);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'CustomBottomNavBar merender 4 InkWell dengan tinggi >= 48dp dan meneruskan indeks tap',
      (tester) async {
        int selected = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              bottomNavigationBar: CustomBottomNavBar(
                selectedIndex: 1,
                onItemTapped: (idx) => selected = idx,
              ),
            ),
          ),
        );

        final inkWells = find.descendant(
          of: find.byType(CustomBottomNavBar),
          matching: find.byType(InkWell),
        );
        expect(inkWells, findsNWidgets(4));

        for (final element in inkWells.evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.size.height, greaterThanOrEqualTo(48));
        }

        await tester.tap(find.text('Riwayat'));
        await tester.pump();
        expect(selected, 2);
      },
    );

    testWidgets(
      'ActionMenu dan CustomAppBar menyediakan InkWell, Semantics, dan tooltip Kembali',
      (tester) async {
        bool actionTapped = false;
        bool backTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              appBar: CustomAppBar(
                title: 'Tes Aksesibilitas',
                onBack: () => backTapped = true,
              ),
              body: Center(
                child: ActionMenu(
                  assetPath: 'assets/images/logo_teenancial.svg',
                  label: 'Pemasukan',
                  onTap: () => actionTapped = true,
                ),
              ),
            ),
          ),
        );

        expect(find.byTooltip('Kembali'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ActionMenu),
            matching: find.byType(InkWell),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Kembali'));
        await tester.tap(find.text('Pemasukan'));
        await tester.pump();

        expect(backTapped, isTrue);
        expect(actionTapped, isTrue);
      },
    );
  });
}
