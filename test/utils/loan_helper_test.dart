import 'package:flutter_test/flutter_test.dart';
import 'package:teenancial/models/transaction_model.dart';
import 'package:teenancial/theme/app_colors.dart';
import 'package:teenancial/utils/loan_helper.dart';
import 'package:teenancial/widgets/home/pinjaman_home.dart';

void main() {
  group('LoanHelper', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    TransactionModel buildLoan({
      TransactionType type = TransactionType.debt,
      String title = 'Hutang dari Budi',
      String? counterpartyName,
      DateTime? dueDate,
      bool isPaid = false,
    }) {
      return TransactionModel(
        id: 'loan_1',
        title: title,
        amount: 50000,
        date: today,
        categoryId: 'c10',
        type: type,
        dompetId: 'd1',
        counterpartyName: counterpartyName,
        dueDate: dueDate,
        isPaid: isPaid,
      );
    }

    test('isLoan hanya bernilai true untuk debt dan receivable', () {
      expect(LoanHelper.isLoan(buildLoan(type: TransactionType.debt)), isTrue);
      expect(
        LoanHelper.isLoan(buildLoan(type: TransactionType.receivable)),
        isTrue,
      );
      expect(
        LoanHelper.isLoan(buildLoan(type: TransactionType.expense)),
        isFalse,
      );
    });

    test('counterpartyName memprioritaskan contactName -> counterpartyName -> parsing title', () {
      final txWithField = buildLoan(
        title: 'Pinjam Uang Buku',
        counterpartyName: 'Siti',
      );
      expect(
        LoanHelper.counterpartyName(txWithField, contactName: 'Siti Kontak'),
        'Siti Kontak',
      );
      expect(LoanHelper.counterpartyName(txWithField), 'Siti');

      final legacyDebt = buildLoan(
        title: 'Hutang dari Andi Wijaya',
        counterpartyName: null,
      );
      expect(LoanHelper.counterpartyName(legacyDebt), 'Andi Wijaya');

      final legacyReceivable = buildLoan(
        type: TransactionType.receivable,
        title: 'Piutang ke Rina',
        counterpartyName: null,
      );
      expect(LoanHelper.counterpartyName(legacyReceivable), 'Rina');
    });

    test('daysUntilDue dan describe menghitung status jatuh tempo dengan benar', () {
      final overdueLoan = buildLoan(
        dueDate: today.subtract(const Duration(days: 2)),
      );
      expect(LoanHelper.daysUntilDue(overdueLoan.dueDate!), -2);
      final overdueInfo = LoanHelper.describe(overdueLoan);
      expect(overdueInfo, isNotNull);
      expect(overdueInfo!.isOverdue, isTrue);
      expect(overdueInfo.label, 'Terlambat 2 hari');

      final dueTodayLoan = buildLoan(dueDate: today);
      expect(LoanHelper.describe(dueTodayLoan)?.label, 'Jatuh tempo hari ini');

      final paidLoan = buildLoan(
        dueDate: today.subtract(const Duration(days: 5)),
        isPaid: true,
      );
      expect(LoanHelper.describe(paidLoan)?.label, 'Lunas');
      expect(LoanHelper.describe(paidLoan)?.isOverdue, isFalse);
    });

    test(
      'paymentBadgeLabel dan paymentHistoryLabel membedakan Bayar Penuh (1x lunas) vs cicilan bertahap',
      () {
        final unpaid = buildLoan(isPaid: false);
        expect(LoanHelper.isDirectFullSettlement(unpaid), isFalse);
        expect(LoanHelper.paymentBadgeLabel(unpaid), isNull);

        final partial = unpaid.withPayment(
          LoanPayment(id: 'p1', amount: 20000, date: today, dompetId: 'd1'),
        );
        expect(LoanHelper.isDirectFullSettlement(partial), isFalse);
        expect(LoanHelper.paymentBadgeLabel(partial), '1x cicilan');
        expect(LoanHelper.paymentHistoryLabel(partial), 'Riwayat Cicilan (1)');

        final paidInTwo = partial.withPayment(
          LoanPayment(id: 'p2', amount: 30000, date: today, dompetId: 'd1'),
        );
        expect(paidInTwo.isPaid, isTrue);
        expect(LoanHelper.isDirectFullSettlement(paidInTwo), isFalse);
        expect(LoanHelper.paymentBadgeLabel(paidInTwo), '2x cicilan');
        expect(
          LoanHelper.paymentHistoryLabel(paidInTwo),
          'Riwayat Cicilan (2)',
        );

        final directFull = unpaid.withPayment(
          LoanPayment(id: 'p_full', amount: 50000, date: today, dompetId: 'd1'),
        );
        expect(directFull.isPaid, isTrue);
        expect(LoanHelper.isDirectFullSettlement(directFull), isTrue);
        expect(LoanHelper.paymentBadgeLabel(directFull), 'Bayar Penuh');
        expect(LoanHelper.paymentHistoryLabel(directFull), 'Detail Pelunasan');

        final legacyPaid = buildLoan(isPaid: true);
        expect(LoanHelper.isDirectFullSettlement(legacyPaid), isTrue);
        expect(LoanHelper.paymentBadgeLabel(legacyPaid), 'Bayar Penuh');
        expect(LoanHelper.paymentHistoryLabel(legacyPaid), 'Detail Pelunasan');
      },
    );

    test(
      'PinjamanHome.buildAlertSummary membedakan terlambat, jatuh tempo hari ini, besok, 2-3 hari, dan jamak untuk hutang & piutang',
      () {
        final refNow = DateTime(2026, 12, 4, 12, 0);
        final dueTodayDebt = buildLoan(
          type: TransactionType.debt,
          dueDate: DateTime(2026, 12, 4),
        );
        final dueTodayRec = buildLoan(
          type: TransactionType.receivable,
          dueDate: DateTime(2026, 12, 4),
        );
        final dueTomorrow = buildLoan(dueDate: DateTime(2026, 12, 5));
        final dueIn2Days = buildLoan(dueDate: DateTime(2026, 12, 6));
        final overdue = buildLoan(dueDate: DateTime(2026, 12, 2));
        final farFuture = buildLoan(dueDate: DateTime(2026, 12, 20));

        // Jatuh tempo hari ini -> tidak lagi tampil "dalam 3 hari"
        final todayAlert =
            PinjamanHome.buildAlertSummary([dueTodayDebt], now: refNow);
        expect(todayAlert?.text, '1 pinjaman jatuh tempo hari ini');
        expect(todayAlert?.color, orangeText);

        // Gabungan hutang + piutang jatuh tempo hari ini
        final twoTodayAlert = PinjamanHome.buildAlertSummary(
          [dueTodayDebt, dueTodayRec],
          now: refNow,
        );
        expect(twoTodayAlert?.text, '2 pinjaman jatuh tempo hari ini');

        // Prioritas tertinggi tetap melewati batas waktu (merah)
        final overdueAlert = PinjamanHome.buildAlertSummary(
          [dueTodayDebt, overdue],
          now: refNow,
        );
        expect(overdueAlert?.text, '1 pinjaman melewati batas waktu');
        expect(overdueAlert?.color, LoanHelper.overdueColor);

        // 1 pinjaman besok vs 2 hari lagi vs beberapa pinjaman dalam 1-3 hari
        expect(
          PinjamanHome.buildAlertSummary([dueTomorrow], now: refNow)?.text,
          '1 pinjaman jatuh tempo besok',
        );
        expect(
          PinjamanHome.buildAlertSummary([dueIn2Days], now: refNow)?.text,
          '1 pinjaman jatuh tempo 2 hari lagi',
        );
        expect(
          PinjamanHome.buildAlertSummary(
            [dueTomorrow, dueIn2Days],
            now: refNow,
          )?.text,
          '2 pinjaman jatuh tempo dalam 3 hari',
        );

        // Jauh hari atau sudah lunas -> null
        expect(PinjamanHome.buildAlertSummary([farFuture], now: refNow), isNull);
        expect(
          PinjamanHome.buildAlertSummary(
            [buildLoan(dueDate: DateTime(2026, 12, 4), isPaid: true)],
            now: refNow,
          ),
          isNull,
        );
      },
    );
  });
}
