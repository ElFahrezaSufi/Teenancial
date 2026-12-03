import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/category_catalog.dart';
import '../../models/transaction_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/dompet_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/loan_helper.dart';
import '../common/custom_card.dart';

class TransactionCard extends StatelessWidget {
  final TransactionModel item;
  final String Function(double) formatCurrency;
  final Function(TransactionModel) onEdit;
  final Function(String) onDelete;

  /// Bila true, keterangan transaksi ditampilkan penuh (bisa beberapa baris)
  /// alih-alih dibatasi dua baris. Dipakai di halaman "Lihat semua".
  final bool allowSubtitleWrap;

  const TransactionCard({
    super.key,
    required this.item,
    required this.formatCurrency,
    required this.onEdit,
    required this.onDelete,
    this.allowSubtitleWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    final catProvider = Provider.of<CategoryProvider?>(context);
    final dompetProvider = Provider.of<DompetProvider?>(context);
    final String? walletName = dompetProvider?.getById(item.dompetId)?.nama;
    final cat = catProvider != null
        ? catProvider.resolve(item.categoryId, fallbackType: item.type)
        : CategoryCatalog.getById(
            item.categoryId,
            fallbackType: item.type,
          );
    // Piutang & Transfer keluar = uang keluar, Hutang & Pemasukan = uang masuk
    final bool isExpense = item.type == TransactionType.expense ||
        item.type == TransactionType.receivable ||
        (item.type == TransactionType.transfer &&
            item.destinationDompetId == null);
    final bool isInternalTransfer = item.type == TransactionType.transfer &&
        item.destinationDompetId != null;
    final bool isTargetTransaction =
        item.targetId != null && item.targetId!.isNotEmpty;
    // Alokasi tabungan target = perpindahan dana internal, bukan pengeluaran.
    final bool isTargetAllocation =
        item.isBalanceAdjustment && isTargetTransaction;
    final bool isTargetSettlement =
        !item.isBalanceAdjustment && isTargetTransaction;
    final bool isWalletAdjustment =
        item.isBalanceAdjustment && !isTargetTransaction;
    final bool isInitialBalance = item.isInitialBalance;

    final IconData leadingIcon = isTargetAllocation
        ? Icons.savings_outlined
        : (isInitialBalance
            ? Icons.account_balance_wallet_outlined
            : (isWalletAdjustment ? Icons.tune_rounded : cat.icon));
    final Color iconFgColor =
        (isTargetAllocation || isWalletAdjustment) ? primaryGreen : cat.color;
    final Color iconBgColor = (isTargetAllocation || isWalletAdjustment)
        ? primaryGreen.withValues(alpha: 0.14)
        : cat.color.withValues(alpha: 0.18);
    final bool isLoan = LoanHelper.isLoan(item);
    final LoanDueInfo? dueInfo = LoanHelper.describe(item);

    // Penanda nominal:
    // '+' pemasukan, '-' pengeluaran, '⇄' perpindahan dana internal
    // (alokasi/tarik tabungan target & transfer antar dompet).
    final String prefix = (isTargetAllocation || isInternalTransfer)
        ? '⇄ '
        : (isExpense ? '- ' : '+ ');
    final Color amountColor = (isInternalTransfer || isTargetAllocation)
        ? primaryGreen
        : (isExpense ? Colors.red : primaryGreen);

    final bool canEdit = item.isEditable;
    final bool canDelete = item.isDeletableFromHistory;
    final bool showActionMenu = canEdit || canDelete;
    final bool hasRecurringBadge =
        item.recurringId != null && item.recurringId!.isNotEmpty;

    final bool isStandardIncomeOrExpense =
        (item.type == TransactionType.income ||
                item.type == TransactionType.expense) &&
            !item.isBalanceAdjustment &&
            !isTargetSettlement;

    final String displayTitle;
    String? displaySubtitle;

    if (isTargetSettlement) {
      displayTitle =
          item.title.trim().isNotEmpty ? item.title.trim() : cat.name;
      displaySubtitle = cat.name;
    } else if (isStandardIncomeOrExpense) {
      displayTitle = cat.name;
      final trimmedNotes = item.notes.trim();
      final trimmedTitle = item.title.trim();
      if (trimmedNotes.isNotEmpty &&
          trimmedNotes.toLowerCase() != cat.name.trim().toLowerCase()) {
        displaySubtitle = trimmedNotes;
      } else if (trimmedNotes.isEmpty &&
          trimmedTitle.isNotEmpty &&
          trimmedTitle.toLowerCase() != cat.name.trim().toLowerCase()) {
        displaySubtitle = trimmedTitle;
      }
    } else {
      displayTitle = item.title;
      final String trimmedNotes = item.notes.trim();
      final bool hasWallet = walletName != null && walletName.trim().isNotEmpty;
      if (isTargetAllocation && hasWallet) {
        // Tabung = uang keluar dari dompet, Tarik = uang masuk ke dompet.
        displaySubtitle = item.type == TransactionType.income
            ? 'Ke ${walletName.trim()}'
            : 'Dari ${walletName.trim()}';
      } else {
        displaySubtitle = trimmedNotes.isNotEmpty
            ? trimmedNotes
            : (isInitialBalance ? 'Saldo Awal' : cat.name);
      }
    }

    return CustomCard(
      backgroundColor: cardBg,
      borderRadius: 16,
      padding: const EdgeInsets.only(left: 14, right: 4, top: 12, bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Lebar tetap: ikon (40) + jarak kiri (12) + jarak judul-nominal (8) +
          // penanda nominal (16) + slot menu (40). Nominal dibatasi maksimal 48%
          // dari ruang tersisa agar kolom judul selalu memiliki lebar baca yang
          // nyaman walau nominal bernilai ratusan juta.
          const double fixedWidth = 40 + 12 + 8 + 16 + 40;
          final double remainingWidth = constraints.hasBoundedWidth
              ? (constraints.maxWidth - fixedWidth).clamp(0.0, double.infinity)
              : double.infinity;
          final double amountMaxWidth =
              remainingWidth.isFinite ? remainingWidth * 0.48 : double.infinity;
          return Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(leadingIcon, color: iconFgColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ConstrainedBox(
                  // Tinggi isi minimum supaya kartu tanpa keterangan tetap
                  // setinggi kartu yang punya satu baris keterangan.
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              displayTitle,
                              style: const TextStyle(
                                color: primaryGreen,
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (displaySubtitle == null && hasRecurringBadge) ...[
                            const SizedBox(width: 6),
                            const _MetaBadge(
                              icon: Icons.autorenew_rounded,
                              label: 'Berulang',
                            ),
                          ],
                        ],
                      ),
                      if (displaySubtitle != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              child: Text(
                                displaySubtitle,
                                style: const TextStyle(
                                  color: primaryGreen,
                                  fontSize: 12,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: allowSubtitleWrap ? null : 2,
                                overflow: allowSubtitleWrap
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                              ),
                            ),
                            if (isTargetSettlement) ...[
                              const SizedBox(width: 6),
                              const _MetaBadge(
                                icon: Icons.flag_outlined,
                                label: 'Target',
                              ),
                            ],
                            if (hasRecurringBadge) ...[
                              const SizedBox(width: 6),
                              const _MetaBadge(
                                icon: Icons.autorenew_rounded,
                                label: 'Berulang',
                              ),
                            ],
                          ],
                        ),
                      ],
                      if (isLoan) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (item.dueDate != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.event,
                                    size: 12,
                                    color: item.isPaid
                                        ? primaryGreen
                                        : (dueInfo?.color ?? primaryGreen),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    LoanHelper.formatDueDate(item.dueDate!),
                                    style: TextStyle(
                                      color: item.isPaid
                                          ? primaryGreen
                                          : (dueInfo?.color ?? primaryGreen),
                                      fontSize: 11,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            _LoanBadge(
                              label: item.isPaid
                                  ? 'Lunas'
                                  : (item.paidAmount > 0
                                      ? 'Sisa ${formatCurrency(item.remainingAmount)}'
                                      : 'Belum Lunas'),
                              color: item.isPaid
                                  ? primaryGreen
                                  : (dueInfo?.isOverdue == true
                                      ? LoanHelper.overdueColor
                                      : orangeText),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    child: Text(
                      prefix.trim(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: amountColor,
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: amountMaxWidth),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatCurrency(item.amount),
                        style: TextStyle(
                          color: amountColor,
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Slot selebar tombol menu selalu disediakan supaya tepi kanan
              // nominal tetap sejajar untuk semua baris (termasuk transaksi
              // target menabung & saldo awal yang menunya disembunyikan).
              SizedBox(
                width: 40,
                child: !showActionMenu
                    ? const SizedBox.shrink()
                    : PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          color: primaryGreen,
                          size: 20,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') {
                            onEdit(item);
                          } else if (value == 'delete') {
                            onDelete(item.id);
                          }
                        },
                        itemBuilder: (context) => [
                          if (canEdit)
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined,
                                      color: primaryGreen),
                                  SizedBox(width: 8),
                                  Text(
                                    'Edit',
                                    style: TextStyle(color: primaryGreen),
                                  ),
                                ],
                              ),
                            ),
                          if (canDelete)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text(
                                    'Hapus',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: primaryGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 10,
            color: primaryGreen,
          ),
          const SizedBox(width: 2.5),
          Text(
            label,
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 9.5,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoanBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _LoanBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
