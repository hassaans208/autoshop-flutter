import 'package:intl/intl.dart';

final _pkrFormat = NumberFormat.currency(locale: 'en_PK', symbol: 'Rs. ', decimalDigits: 0);

String pkr(num value) => _pkrFormat.format(value);

String fmtDate(DateTime d) => DateFormat('d MMM yyyy').format(d);
