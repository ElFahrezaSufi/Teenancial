import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:teenancial/models/dompet_model.dart';
import 'package:teenancial/models/transaction_model.dart';
import 'package:teenancial/providers/dompet_provider.dart';
import 'package:teenancial/repositories/dompet_repository.dart';
import 'package:teenancial/widgets/common/dialog_layout.dart';
import 'package:teenancial/widgets/transaction/loan_payment_dialog.dart';
import 'package:teenancial/widgets/transaction/transaction_card.dart';

class _StubDompetRepo extends DompetRepository {
  final List<DompetItem> wallets;
  _StubDompetRepo(this.wallets);

  @override
  Future<List<DompetItem>> getDompets(String uid) async => wallets;
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

TransactionModel _debt(double amount) => TransactionModel(
      id: 'loan_${amount.toInt()}',
      title: 'Hutang dari Budi',
      amount: amount,
      date: DateTime(2026, 11, 1),
      categoryId: 'c10',
      type: TransactionType.debt,
      dompetId: 'd1',
    );

void main() {
  group('Ukuran dialog form konsisten', () {
    testWidgets(
      'AppDialogContent menjaga lebar tetap di semua ukuran layar',
      (WidgetTester tester) async {
        Future<double> measure(Size viewport) async {
          _setViewport(tester, viewport);
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(size: viewport),
                child: const Scaffold(
                  body: Center(
                    child: AlertDialog(
                      insetPadding: appDialogInsetPadding,
                      contentPadding: appDialogContentPadding,
                      content: AppDialogContent(
                        child: Text('Isi dialog'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          return tester.getSize(find.byType(AppDialogContent)).width;
        }

        expect(await measure(const Size(360, 740)), 272);
        expect(await measure(const Size(412, 915)), 324);
        expect(await measure(const Size(800, 1024)), 400);
      },
    );

    testWidgets(
      'AppDialogContent memakai maxHeight default 420 dan menghormati maxHeight kustom',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(412, 915));

        Future<double> measureHeight({double? maxHeight}) async {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(size: Size(412, 915)),
                child: Scaffold(
                  body: Center(
                    child: AlertDialog(
                      insetPadding: appDialogInsetPadding,
                      contentPadding: appDialogContentPadding,
                      content: AppDialogContent(
                        maxHeight: maxHeight,
                        child: const SizedBox(height: 600),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          return tester.getSize(find.byType(AppDialogContent)).height;
        }

        expect(await measureHeight(), appDialogContentMaxHeight);
        expect(await measureHeight(maxHeight: 540), 540);
      },
    );

    testWidgets(
      'dialog cicilan tidak berubah lebar antara sisa 500 ribu dan 132 juta',
      (WidgetTester tester) async {
        Future<double> openAndMeasure(double amount) async {
          _setViewport(tester, const Size(360, 740));
          // Bersihkan pohon widget supaya dialog sebelumnya tidak menutupi
          // tombol pemicu pada pengukuran berikutnya.
          await tester.pumpWidget(const SizedBox.shrink());
          final dompetProvider = DompetProvider(
            repository: _StubDompetRepo(
              const [
                DompetItem(
                  id: 'd1',
                  jenis: JenisDompet.cash,
                  nama: 'Dompet Utama',
                  jumlah: 500000000,
                ),
              ],
            ),
          )..updateUser('u1');

          await tester.pumpWidget(
            ChangeNotifierProvider<DompetProvider>.value(
              value: dompetProvider,
              child: MaterialApp(
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(360, 740),
                    textScaler: TextScaler.linear(1.25),
                  ),
                  child: Builder(
                    builder: (ctx) => Scaffold(
                      body: Center(
                        child: ElevatedButton(
                          onPressed: () => showDialog<void>(
                            context: ctx,
                            builder: (_) =>
                                LoanPaymentDialog(item: _debt(amount)),
                          ),
                          child: const Text('Buka'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.tap(find.text('Buka'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          expect(tester.takeException(), isNull);
          return tester.getSize(find.byType(AppDialogContent)).width;
        }

        final double small = await openAndMeasure(500000);
        expect(find.text('Bayar Cicilan Hutang'), findsOneWidget);

        final double large = await openAndMeasure(132000000);
        expect(tester.takeException(), isNull);
        expect(large, small);
      },
    );

    testWidgets(
      'pesan galat nominal panjang terbungkus tanpa overflow di font 1.25x',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(320, 640));
        final dompetProvider = DompetProvider(
          repository: _StubDompetRepo(
            const [
              DompetItem(
                id: 'd1',
                jenis: JenisDompet.cash,
                nama: 'Dompet Utama',
                jumlah: 500000000,
              ),
            ],
          ),
        )..updateUser('u1');

        await tester.pumpWidget(
          ChangeNotifierProvider<DompetProvider>.value(
            value: dompetProvider,
            child: MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(1.25),
                ),
                child: Builder(
                  builder: (ctx) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => showDialog<void>(
                          context: ctx,
                          builder: (_) =>
                              LoanPaymentDialog(item: _debt(132000000)),
                        ),
                        child: const Text('Buka'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Buka'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.enterText(find.byType(TextField).first, '200000000');
        await tester.pump();
        await tester.tap(find.text('Simpan'));
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(
          find.textContaining('Nominal melebihi sisa tagihan'),
          findsOneWidget,
        );
      },
    );
  });

  group('TransactionCard', () {
    Widget wrap(Widget child) => MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.25),
            ),
            child: Scaffold(
              body: Center(
                // Dibuat bisa digulir karena kartu mode wrap boleh lebih
                // tinggi dari layar (seperti di daftar "Lihat semua").
                child: SizedBox(
                  width: 280,
                  child: SingleChildScrollView(child: child),
                ),
              ),
            ),
          ),
        );

    TransactionModel longItem({String notes = ''}) => TransactionModel(
          id: 't1',
          title: 'Jajan es krim cokelat keju bersama teman sekelas di mall',
          amount: 123456789,
          date: DateTime(2026, 11, 10),
          notes: notes,
          categoryId: 'c3',
          type: TransactionType.expense,
          dompetId: 'd1',
        );

    testWidgets(
      'judul panjang turun ke baris berikutnya tanpa overflow di layar sempit',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(320, 640));
        final item = TransactionModel(
          id: 't2',
          title: 'Penyesuaian Saldo (Dompet Gopay Utama)',
          amount: 50000,
          date: DateTime(2026, 11, 10),
          categoryId: 'c16',
          type: TransactionType.transfer,
          dompetId: 'd1',
          destinationDompetId: 'd2',
        );

        await tester.pumpWidget(
          wrap(
            TransactionCard(
              item: item,
              formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
              onEdit: (_) {},
              onDelete: (_) {},
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);

        final titleText = tester.widget<Text>(find.text(item.title));
        expect(titleText.maxLines, isNull);
      },
    );

    testWidgets(
      'kartu tanpa keterangan setinggi kartu dengan satu baris keterangan',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(800, 1024));

        TransactionModel item(String id, {String notes = ''}) =>
            TransactionModel(
              id: id,
              title: 'Hadiah',
              amount: 2000000,
              date: DateTime(2026, 11, 10),
              notes: notes,
              categoryId: 'c1',
              type: TransactionType.income,
              dompetId: 'd1',
            );

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(800, 1024),
                textScaler: TextScaler.linear(1.25),
              ),
              child: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    TransactionCard(
                      key: const ValueKey('tanpa_keterangan'),
                      item: item('n1'),
                      formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
                      onEdit: (_) {},
                      onDelete: (_) {},
                    ),
                    TransactionCard(
                      key: const ValueKey('dengan_keterangan'),
                      item: item('n2', notes: 'Dari nenek'),
                      formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
                      onEdit: (_) {},
                      onDelete: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byKey(const ValueKey('tanpa_keterangan'))).height,
          tester
              .getSize(find.byKey(const ValueKey('dengan_keterangan')))
              .height,
        );
      },
    );

    testWidgets(
      'keterangan dibatasi dua baris, atau seluruhnya saat allowSubtitleWrap',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(320, 640));
        const String note =
            'Makan bareng keluarga besar di restoran dekat rumah setelah acara';

        await tester.pumpWidget(
          wrap(
            TransactionCard(
              item: longItem(notes: note),
              formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
              onEdit: (_) {},
              onDelete: (_) {},
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));

        expect(tester.takeException(), isNull);
        expect(tester.widget<Text>(find.text(note)).maxLines, 2);

        await tester.pumpWidget(
          wrap(
            TransactionCard(
              item: longItem(notes: note),
              formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
              onEdit: (_) {},
              onDelete: (_) {},
              allowSubtitleWrap: true,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));

        expect(tester.takeException(), isNull);
        expect(tester.widget<Text>(find.text(note)).maxLines, isNull);
      },
    );

    testWidgets(
      'transaksi target menampilkan dompet asal saat menabung & tujuan saat tarik',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(360, 740));
        final dompetProvider = DompetProvider(
          repository: _StubDompetRepo(
            const [
              DompetItem(
                id: 'd1',
                jenis: JenisDompet.cash,
                nama: 'Gopay',
                jumlah: 200000,
              ),
            ],
          ),
        )..updateUser('u1');
        await dompetProvider.loadDompets();

        TransactionModel targetTx({required bool deposit}) => TransactionModel(
              id: deposit ? 'tg_dep' : 'tg_wd',
              title: deposit ? 'Tabungan: Sepatu' : 'Tarik Tabungan: Sepatu',
              amount: 50000,
              date: DateTime(2026, 11, 10),
              notes: deposit
                  ? 'Alokasi ke target menabung'
                  : 'Penarikan dari target menabung',
              categoryId: deposit ? 'c6' : 'c19',
              type: deposit ? TransactionType.expense : TransactionType.income,
              dompetId: 'd1',
              isAdjustment: true,
              targetId: 'tg1',
            );

        Future<void> pumpCard(TransactionModel item) async {
          await tester.pumpWidget(
            ChangeNotifierProvider<DompetProvider>.value(
              value: dompetProvider,
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: TransactionCard(
                      item: item,
                      formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
                      onEdit: (_) {},
                      onDelete: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
        }

        await pumpCard(targetTx(deposit: true));
        expect(find.text('Dari Gopay'), findsOneWidget);

        await pumpCard(targetTx(deposit: false));
        expect(find.text('Ke Gopay'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'nominal ratusan juta di kartu sempit tidak memeras kolom judul dan tetap menyisakan jarak sebelum simbol nominal',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(320, 640));
        final hugeItem = TransactionModel(
          id: 't_huge',
          title: 'Biaya Semester Kuliah',
          amount: 999999999,
          date: DateTime(2026, 11, 10),
          notes: 'Pembayaran UKT',
          categoryId: 'c3',
          type: TransactionType.expense,
          dompetId: 'd1',
        );

        await tester.pumpWidget(
          wrap(
            TransactionCard(
              item: hugeItem,
              formatCurrency: (v) => 'Rp ${v.toStringAsFixed(0)}',
              onEdit: (_) {},
              onDelete: (_) {},
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        final subtitleRect = tester.getRect(find.text('Pembayaran UKT'));
        final prefixRect = tester.getRect(find.text('-'));
        expect(subtitleRect.width, greaterThanOrEqualTo(60));
        expect(prefixRect.left, greaterThanOrEqualTo(subtitleRect.right + 7));
      },
    );
  });
}
