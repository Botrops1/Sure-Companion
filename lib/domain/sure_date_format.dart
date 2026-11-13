import 'entry.dart';

/// Shows a date in the family's date format, the way Sure spells it in
/// `Family::DATE_FORMATS` (Sure v0.7.6): `%d`, `%m`, `%Y`, `%e` (day without a
/// leading zero) and `%b` (short English month name). Any other pattern falls
/// back to `yyyy-MM-dd`, so a format Sure adds later still shows a correct date.
String formatSureDate(DateTime day, String pattern) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  var ok = true;
  final text = pattern.replaceAllMapped(RegExp(r'%(.)'), (m) {
    switch (m[1]) {
      case 'd':
        return two(day.day);
      case 'e':
        return day.day.toString();
      case 'm':
        return two(day.month);
      case 'Y':
        return day.year.toString().padLeft(4, '0');
      case 'b':
        return months[day.month - 1];
      default:
        ok = false;
        return '';
    }
  });
  return ok ? text : isoDate(day);
}
