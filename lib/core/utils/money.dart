final _thousands = RegExp(r'\B(?=(\d{3})+$)');

/// Formats whole dollars, e.g. `$1,500` or `-$500`.
String formatMoney(int value) =>
    '${value < 0 ? '-' : ''}'
    '\$${value.abs().toString().replaceAll(_thousands, ',')}';
