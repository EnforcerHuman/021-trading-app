/// Money is stored as integer paise (1 INR = 100 paise). No doubles are used
/// for any balance, price or P&L calculation, so there is no floating-point drift.
class Money {
  Money._();

  static String _group(String digits) {
    // Indian grouping: 12,34,567
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},$last3';
  }

  /// Formats paise as "₹1,23,456.78". [signed] adds a leading + for positives.
  static String fmt(int paise, {bool signed = false}) {
    final neg = paise < 0;
    final abs = paise.abs();
    final s = '${_group((abs ~/ 100).toString())}.${(abs % 100).toString().padLeft(2, '0')}';
    if (neg) return '-₹$s';
    return signed && paise > 0 ? '+₹$s' : '₹$s';
  }

  /// Percent with 2 decimals from integer basis: [num]/[den] * 100, rounded half away from zero.
  static String pct(int num, int den, {bool signed = true}) {
    if (den == 0) return '0.00%';
    final bp = (num * 10000 * 2 + (num < 0 ? -den : den)) ~/ (den * 2); // basis points, rounded
    final neg = bp < 0;
    final a = bp.abs();
    final s = '${a ~/ 100}.${(a % 100).toString().padLeft(2, '0')}%';
    if (neg) return '-$s';
    return signed && bp > 0 ? '+$s' : s;
  }

  /// Parses user input like "1234.5" into paise. Returns null on invalid input.
  static int? parse(String s) {
    final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(s.trim());
    if (m == null) return null;
    return int.parse(m.group(1)!) * 100 + int.parse((m.group(2) ?? '').padRight(2, '0'));
  }
}
