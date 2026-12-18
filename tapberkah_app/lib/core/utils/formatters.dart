import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _idrFormat = NumberFormat.decimalPattern('id_ID');

  static String rupiah(num amount) {
    return 'Rp${_idrFormat.format(amount.round())}';
  }

  static String number(num value) {
    return _idrFormat.format(value.round());
  }

  static String dateTime(DateTime dt) {
    final local = dt.toLocal();
    return DateFormat('dd/MM/yyyy HH:mm').format(local);
  }

  static String dateOnly(DateTime dt) {
    final local = dt.toLocal();
    return DateFormat('dd MMM yyyy').format(local);
  }

  static String dayName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Senin';
      case DateTime.tuesday:
        return 'Selasa';
      case DateTime.wednesday:
        return 'Rabu';
      case DateTime.thursday:
        return 'Kamis';
      case DateTime.friday:
        return 'Jumat';
      case DateTime.saturday:
        return 'Sabtu';
      case DateTime.sunday:
        return 'Minggu';
      default:
        return '-';
    }
  }

  static String isoDateKey(DateTime dt) {
    final local = dt.toLocal();
    return DateFormat('yyyy-MM-dd').format(local);
  }

  static String weekKey(DateTime dt) {
    final local = dt.toLocal();
    final firstDayOfYear = DateTime(local.year, 1, 1);
    final days = local.difference(firstDayOfYear).inDays;
    final weekNum = ((days + firstDayOfYear.weekday - 1) / 7).floor() + 1;
    return '${local.year}-W${weekNum.toString().padLeft(2, '0')}';
  }
}
