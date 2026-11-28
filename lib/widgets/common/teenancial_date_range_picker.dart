import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_helper.dart';

/// Menampilkan pemilih rentang tanggal bergaya Teenancial dengan posisi awal
/// menempel di bulan terakhir ([lastDate]) di bagian bawah layar sehingga tidak
/// pernah menyisakan ruang kosong di bawah bulan berjalan.
Future<DateTimeRange?> showTeenancialDateRangePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTimeRange? initialDateRange,
  DateTime? currentDate,
}) {
  final normalizedFirst = DateHelper.dateOnly(firstDate);
  final normalizedLast = DateHelper.dateOnly(lastDate);
  final normalizedCurrent = DateHelper.dateOnly(currentDate ?? DateTime.now());

  return showDialog<DateTimeRange>(
    context: context,
    useSafeArea: false,
    builder: (_) => Dialog.fullscreen(
      backgroundColor: appBarBg,
      child: TeenancialDateRangePicker(
        firstDate: normalizedFirst,
        lastDate: normalizedLast,
        initialDateRange: initialDateRange,
        currentDate: normalizedCurrent,
      ),
    ),
  );
}

class TeenancialDateRangePicker extends StatefulWidget {
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTimeRange? initialDateRange;
  final DateTime currentDate;

  const TeenancialDateRangePicker({
    super.key,
    required this.firstDate,
    required this.lastDate,
    required this.currentDate,
    this.initialDateRange,
  });

  @override
  State<TeenancialDateRangePicker> createState() =>
      _TeenancialDateRangePickerState();
}

class _TeenancialDateRangePickerState extends State<TeenancialDateRangePicker> {
  static const List<String> _weekdayLabels = ['M', 'S', 'S', 'R', 'K', 'J', 'S'];

  final ScrollController _scrollController = ScrollController();

  DateTime? _startDate;
  DateTime? _endDate;
  late final DateTime _firstMonth;
  late final DateTime _lastMonth;
  late final int _totalMonths;

  @override
  void initState() {
    super.initState();
    _firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    _lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    _totalMonths = (_lastMonth.year - _firstMonth.year) * 12 +
        (_lastMonth.month - _firstMonth.month) +
        1;

    if (widget.initialDateRange != null) {
      final rawStart = DateHelper.dateOnly(widget.initialDateRange!.start);
      final rawEnd = DateHelper.dateOnly(widget.initialDateRange!.end);
      _startDate = _clampDate(rawStart);
      _endDate = _clampDate(rawEnd);
      if (_endDate!.isBefore(_startDate!)) {
        _endDate = _startDate;
      }
    }

    // Jika rentang awal berasal dari bulan yang lebih lama dari 2 bulan terakhir,
    // geser scroll ke bulan rentang tersebut setelah frame pertama terpasang.
    if (_endDate != null) {
      final monthsFromLatest = (_lastMonth.year - _endDate!.year) * 12 +
          (_lastMonth.month - _endDate!.month);
      if (monthsFromLatest >= 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scrollController.hasClients) return;
          final targetOffset = ((monthsFromLatest - 1) * 320.0).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.jumpTo(targetOffset);
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  DateTime _clampDate(DateTime date) {
    if (date.isBefore(widget.firstDate)) return widget.firstDate;
    if (date.isAfter(widget.lastDate)) return widget.lastDate;
    return date;
  }

  void _onDayTap(DateTime day) {
    setState(() {
      if (_startDate == null || _endDate != null) {
        _startDate = day;
        _endDate = null;
      } else if (day.isBefore(_startDate!)) {
        _startDate = day;
      } else {
        _endDate = day;
      }
    });
  }

  String _formatHeaderRange() {
    if (_startDate == null) return 'Pilih tanggal mulai';
    final bool includeYear = _startDate!.year != widget.currentDate.year ||
        (_endDate != null && _endDate!.year != widget.currentDate.year);
    final fmt = DateFormat(includeYear ? 'd MMM yyyy' : 'd MMM', 'id_ID');
    final startStr = fmt.format(_startDate!);
    if (_endDate == null) return '$startStr - Tanggal akhir';
    if (_isSameDay(_startDate!, _endDate!)) return startStr;
    return '$startStr - ${fmt.format(_endDate!)}';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isInRange(DateTime day) {
    if (_startDate == null || _endDate == null) return false;
    return day.isAfter(_startDate!) && day.isBefore(_endDate!);
  }

  @override
  Widget build(BuildContext context) {
    final bool canSave = _startDate != null && _endDate != null;

    return Scaffold(
      backgroundColor: appBarBg,
      body: Column(
        children: [
          Container(
            color: primaryGreen,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'Tutup',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        TextButton(
                          onPressed: canSave
                              ? () => Navigator.of(context).pop(
                                    DateTimeRange(
                                      start: _startDate!,
                                      end: _endDate!,
                                    ),
                                  )
                              : null,
                          child: Text(
                            'Simpan',
                            style: TextStyle(
                              color: canSave
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.45),
                              fontSize: 14,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pilih rentang',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _formatHeaderRange(),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Baris nama hari (Minggu - Sabtu)
          Container(
            color: appBarBg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: _weekdayLabels
                  .map(
                    (label) => Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: primaryGreen,
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Divider(
            color: primaryGreen.withValues(alpha: 0.35),
            height: 1,
            thickness: 1,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView.builder(
                controller: _scrollController,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                itemCount: _totalMonths,
                itemBuilder: (context, reverseIndex) {
                  final monthDate = DateTime(
                    _lastMonth.year,
                    _lastMonth.month - reverseIndex,
                    1,
                  );
                  return _buildMonthSection(monthDate);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSection(DateTime monthStart) {
    final monthTitle = DateFormat('MMMM yyyy', 'id_ID').format(monthStart);
    final daysInMonth =
        DateUtils.getDaysInMonth(monthStart.year, monthStart.month);
    // DateTime.weekday: 1=Senin..7=Minggu -> konversi ke 0=Minggu..6=Sabtu
    final int leadingEmpty = monthStart.weekday % 7;
    final int totalCells = leadingEmpty + daysInMonth;
    final int rowCount = (totalCells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Text(
              monthTitle,
              style: const TextStyle(
                color: primaryGreen,
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (int row = 0; row < rowCount; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: List.generate(7, (col) {
                  final cellIndex = row * 7 + col;
                  final dayNumber = cellIndex - leadingEmpty + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 40));
                  }
                  final day = DateTime(
                    monthStart.year,
                    monthStart.month,
                    dayNumber,
                  );
                  return Expanded(child: _buildDayCell(day));
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDayCell(DateTime day) {
    final bool isDisabled =
        day.isBefore(widget.firstDate) || day.isAfter(widget.lastDate);
    final bool isStart = _startDate != null && _isSameDay(day, _startDate!);
    final bool isEnd = _endDate != null && _isSameDay(day, _endDate!);
    final bool isSingleSelected = isStart && isEnd;
    final bool isInRange = _isInRange(day);
    final bool hasRangeSpan =
        _startDate != null && _endDate != null && !_isSameDay(_startDate!, _endDate!);
    final bool isToday = _isSameDay(day, widget.currentDate);

    return GestureDetector(
      key: ValueKey('date_range_day_${day.year}_${day.month}_${day.day}'),
      behavior: HitTestBehavior.opaque,
      onTap: isDisabled ? null : () => _onDayTap(day),
      child: SizedBox(
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isInRange)
              const Positioned.fill(
                child: ColoredBox(color: iconLightGreen),
              )
            else if (hasRangeSpan && isStart)
              const Positioned.fill(
                child: Row(
                  children: [
                    Expanded(child: SizedBox.shrink()),
                    Expanded(child: ColoredBox(color: iconLightGreen)),
                  ],
                ),
              )
            else if (hasRangeSpan && isEnd)
              const Positioned.fill(
                child: Row(
                  children: [
                    Expanded(child: ColoredBox(color: iconLightGreen)),
                    Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (isStart || isEnd || isSingleSelected)
                    ? primaryGreen
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: (isToday && !isStart && !isEnd)
                    ? Border.all(color: primaryGreen, width: 1.4)
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  color: (isStart || isEnd)
                      ? Colors.white
                      : (isDisabled
                          ? primaryGreen.withValues(alpha: 0.28)
                          : primaryGreen),
                  fontSize: 13.5,
                  fontFamily: 'Inter',
                  fontWeight: (isStart || isEnd || isInRange || isToday)
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
