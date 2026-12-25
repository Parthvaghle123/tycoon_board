final _thousands = RegExp(r'\B(?=(\d{3})+$)');

/// Formats whole dollars, e.g. `$1,500`.
String formatMoney(int value) =>
    '\$${value.toString().replaceAll(_thousands, ',')}';
