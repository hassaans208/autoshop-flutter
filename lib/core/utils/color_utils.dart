import 'package:flutter/material.dart';

/// Parses a `#RRGGBB` (or `RRGGBB`) hex string into a Color, falling back to
/// black for anything malformed/empty.
Color hexToColor(String hex) {
  var h = hex.replaceFirst('#', '').trim();
  if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
  if (h.length != 6) return Colors.black;
  final value = int.tryParse(h, radix: 16);
  if (value == null) return Colors.black;
  return Color(0xFF000000 | value);
}
