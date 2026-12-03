import 'package:intl/intl.dart';

abstract final class AppDateFormatter {
  static const List<String> _shortMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String shortDate(DateTime dt) {
    final month = _shortMonths[dt.month - 1];
    return '${dt.day} $month ${dt.year}';
  }

  static String dateTime(DateTime dt) {
    final month = _shortMonths[dt.month - 1];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} $month ${dt.year}, $hh:$mm';
  }

  static String shortDateTime(DateTime dt) {
    final month = _shortMonths[dt.month - 1];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} $month, $hh:$mm';
  }

  static String timeOnly(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String relative(DateTime dt, {DateTime? now}) {
    final ref = now ?? DateTime(2026, 12, 3, 11, 0);
    final diff = ref.difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return shortDate(dt);
  }

  static String apiDate(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);
}
