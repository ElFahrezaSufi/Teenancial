import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/loan_helper.dart';
import '../common/custom_card.dart';

/// Ringkasan hutang & piutang untuk halaman Home.
/// Ketuk kartu untuk membuka halaman Daftar Pinjaman.
class PinjamanHome extends StatelessWidget {
  final String Function(double) formatRupiah;
  final VoidCallback onTap;

  const PinjamanHome({
    super.key,
    required this.formatRupiah,
    required this.onTap,
  });

  /// Menyusun teks dan warna peringatan jatuh tempo gabungan (Hutang + Piutang
  /// belum lunas) secara akurat dengan prioritas:
  /// 1. Melewati batas waktu (`d < 0`, merah)
  /// 2. Jatuh tempo hari ini (`d == 0`, oranye)
  /// 3. Jatuh tempo 1 sampai 3 hari lagi (`1 <= d <= 3`, oranye)
  static ({String text, Color color})? buildAlertSummary(
    Iterable<TransactionModel> unpaidLoans, {
    DateTime? now,
  }) {
    int overdueCount = 0;
    int dueTodayCount = 0;
    final List<int> soonDays = [];

    for (final loan in unpaidLoans) {
      if (loan.isPaid || loan.dueDate == null) continue;
      final days = LoanHelper.daysUntilDue(loan.dueDate!, now: now);
      if (days < 0) {
        overdueCount++;
      } else if (days == 0) {
        dueTodayCount++;
      } else if (days <= 3) {
        soonDays.add(days);
      }
    }

    if (overdueCount > 0) {
      return (
        text: '$overdueCount pinjaman melewati batas waktu',
        color: LoanHelper.overdueColor,
      );
    }
    if (dueTodayCount > 0) {
      return (
        text: '$dueTodayCount pinjaman jatuh tempo hari ini',
        color: orangeText,
      );
    }
    if (soonDays.isNotEmpty) {
      if (soonDays.length == 1) {
        final days = soonDays.first;
        final label = days == 1
            ? '1 pinjaman jatuh tempo besok'
            : '1 pinjaman jatuh tempo $days hari lagi';
        return (text: label, color: orangeText);
      }
      return (
        text: '${soonDays.length} pinjaman jatuh tempo dalam 3 hari',
        color: orangeText,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final unpaidDebts = txProvider.debts.where((t) => !t.isPaid).toList();
    final unpaidReceivables =
        txProvider.receivables.where((t) => !t.isPaid).toList();

    final double totalDebt =
        unpaidDebts.fold(0.0, (s, t) => s + t.remainingAmount);
    final double totalReceivable =
        unpaidReceivables.fold(0.0, (s, t) => s + t.remainingAmount);

    final alert = buildAlertSummary([...unpaidDebts, ...unpaidReceivables]);
    final String? alertText = alert?.text;
    final Color alertColor = alert?.color ?? primaryGreen;

    return Semantics(
      button: true,
      label: 'Daftar Pinjaman',
      child: CustomCard(
        backgroundColor: cardBg,
        borderRadius: 20,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            splashColor: primaryGreen.withValues(alpha: 0.12),
            highlightColor: primaryGreen.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryColumn(
                          label: 'Hutang Saya',
                          value: formatRupiah(totalDebt),
                          count: unpaidDebts.length,
                        ),
                      ),
                      Container(
                        width: 1.5,
                        height: 44,
                        color: primaryGreen.withValues(alpha: 0.3),
                      ),
                      Expanded(
                        child: _SummaryColumn(
                          label: 'Piutang Saya',
                          value: formatRupiah(totalReceivable),
                          count: unpaidReceivables.length,
                        ),
                      ),
                    ],
                  ),
                  if (alertText != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: alertColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            alertText,
                            style: TextStyle(
                              color: alertColor,
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 20, color: alertColor),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Lihat detail & jatuh tempo',
                          style: TextStyle(
                            color: primaryGreen,
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: primaryGreen,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final String value;
  final int count;

  const _SummaryColumn({
    required this.label,
    required this.value,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: primaryGreen,
            fontSize: 12,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 16,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$count belum lunas',
          style: TextStyle(
            color: primaryGreen.withValues(alpha: 0.7),
            fontSize: 11,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
