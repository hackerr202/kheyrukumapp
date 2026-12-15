import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';

/// Immutable Ethiopian (Ge'ez) calendar date value.
class EthiopianDate {
  final int year;
  final int month;
  final int day;

  const EthiopianDate({
    required this.year,
    required this.month,
    required this.day,
  });

  @override
  bool operator ==(Object other) =>
      other is EthiopianDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// Pure-Dart bidirectional Gregorian <-> Ethiopian calendar helper
/// (zero external dependencies) with EN / AR / AM localized formatting.
class EthiopianDateHelper {
  EthiopianDateHelper._();

  static const int _ethiopianEpochOffset = 1723856;

  static bool isLeapYear(int ethYear) => ethYear % 4 == 3;

  static int daysInMonth(int ethYear, int ethMonth) {
    if (ethMonth == 13) return isLeapYear(ethYear) ? 6 : 5;
    return 30;
  }

  static int _gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) ~/ 5) +
        365 * y +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;
  }

  static DateTime _jdnToGregorian(int jdn) {
    final a = jdn + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - (146097 * b) ~/ 4;
    final d = (4 * c + 3) ~/ 1461;
    final e = c - (1461 * d) ~/ 4;
    final m = (5 * e + 2) ~/ 153;
    final day = e - ((153 * m + 2) ~/ 5) + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + (m ~/ 10);
    return DateTime(year, month, day);
  }

  static EthiopianDate fromGregorian(DateTime date) {
    final jdn = _gregorianToJdn(date.year, date.month, date.day);
    final diff = jdn - _ethiopianEpochOffset;
    final r = diff % 1461;
    final n = (r % 365) + 365 * (r ~/ 1460);
    final year = 4 * (diff ~/ 1461) + (r ~/ 365) - (r ~/ 1460);
    final month = (n ~/ 30) + 1;
    final day = (n % 30) + 1;
    return EthiopianDate(
      year: year,
      month: month.clamp(1, 13),
      day: day.clamp(1, 30),
    );
  }

  static DateTime toGregorian(EthiopianDate eth) {
    final clampedMonth = eth.month.clamp(1, 13);
    final maxDay = daysInMonth(eth.year, clampedMonth);
    final clampedDay = eth.day.clamp(1, maxDay);
    final jdn = _ethiopianEpochOffset +
        365 * eth.year +
        (eth.year ~/ 4) +
        30 * (clampedMonth - 1) +
        clampedDay -
        1;
    return _jdnToGregorian(jdn);
  }

  static String monthName(int month, AppLocalizations loc) {
    final clamped = month.clamp(1, 13);
    return loc.translate('ethMonth$clamped');
  }

  static String format(DateTime date, AppLocalizations loc) {
    final eth = fromGregorian(date);
    final mName = monthName(eth.month, loc);
    final era = loc.translate('ethEraSuffix');
    return '${eth.day} $mName ${eth.year} $era';
  }

  static String formatMonthYear(DateTime date, AppLocalizations loc) {
    final eth = fromGregorian(date);
    final mName = monthName(eth.month, loc);
    return '$mName ${eth.year}';
  }

  /// Opens an in-app Ethiopian calendar date picker and returns the
  /// corresponding canonical Gregorian [DateTime] upon confirmation.
  static Future<DateTime?> showEthiopianDatePickerDialog(
    BuildContext context, {
    required DateTime initialDate,
    String? title,
  }) async {
    final p = AppColors.of(context);
    final loc = AppLocalizations.of(context);
    final initialEth = fromGregorian(initialDate);

    int selectedYear = initialEth.year;
    int selectedMonth = initialEth.month;
    int selectedDay = initialEth.day;

    return showDialog<DateTime>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            final maxDay = daysInMonth(selectedYear, selectedMonth);
            if (selectedDay > maxDay) selectedDay = maxDay;
            final previewGreg = toGregorian(
              EthiopianDate(
                year: selectedYear,
                month: selectedMonth,
                day: selectedDay,
              ),
            );
            final years = List<int>.generate(
              16,
              (i) => initialEth.year - 5 + i,
            );

            return AlertDialog(
              backgroundColor: p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Row(
                children: [
                  Icon(Icons.calendar_month_rounded, color: p.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title ?? loc.translate('ethiopianCalendarLabel'),
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<int>(
                          value: selectedMonth,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: loc.translate('monthLabel'),
                          ),
                          items: List.generate(13, (i) => i + 1)
                              .map(
                                (m) => DropdownMenuItem<int>(
                                  value: m,
                                  child: Text(
                                    monthName(m, loc),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setDlgState(() => selectedMonth = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          value: selectedYear,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: loc.translate('yearLabel'),
                          ),
                          items: years
                              .map(
                                (y) => DropdownMenuItem<int>(
                                  value: y,
                                  child: Text('$y'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setDlgState(() => selectedYear = val);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedDay,
                    decoration: InputDecoration(
                      labelText: loc.translate('dayLabel'),
                    ),
                    items: List.generate(maxDay, (i) => i + 1)
                        .map(
                          (d) => DropdownMenuItem<int>(
                            value: d,
                            child: Text('$d'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setDlgState(() => selectedDay = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      '${format(previewGreg, loc)}\n(${previewGreg.toIso8601String().substring(0, 10)} GC)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.inkSecondary,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(loc.cancel),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(previewGreg),
                  child: Text(loc.confirm),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
