import 'dart:convert';

class LineItem {
  LineItem({
    String? id,
    required this.name,
    this.description = '',
    required this.qty,
    required this.unitPrice,
    this.discountPct = 0,
    this.discountAmount = 0,
    this.kind = '',
    this.jobType = '',
    this.subtype = '',
    this.purchasePrice = 0,
    this.materialPrice = 0,
    this.servicePrice = 0,
    this.vendorId,
    this.assignees = const [],
  }) : id = id ?? '';

  final String id;
  final String name;
  final String description;
  final double qty;
  final double unitPrice;
  final double discountPct;
  final double discountAmount;
  final String kind;
  final String jobType;
  final String subtype;
  final double purchasePrice;
  final double materialPrice;
  final double servicePrice;
  final String? vendorId;
  final List<String> assignees;

  /// Mirrors `calcLineTotal` in the web app's services/api.ts exactly, so
  /// totals agree between platforms. Labour rows total to unitPrice directly
  /// (set to materialPrice+servicePrice by convention); part rows subtract a
  /// flat discountAmount from qty*unitPrice (discountPct is legacy/unused
  /// once discountAmount is present, which it always is here since it
  /// defaults to 0 rather than null).
  double get lineTotal {
    if (kind == 'labour') {
      return unitPrice != 0 ? unitPrice : (materialPrice + servicePrice);
    }
    final base = qty * unitPrice;
    return base - discountAmount > 0 ? base - discountAmount : 0;
  }

  factory LineItem.fromJson(Map<String, dynamic> j) => LineItem(
        id: j['id'],
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        qty: (j['qty'] ?? 0).toDouble(),
        unitPrice: (j['unitPrice'] ?? 0).toDouble(),
        discountPct: (j['discountPct'] ?? 0).toDouble(),
        discountAmount: (j['discountAmount'] ?? 0).toDouble(),
        kind: j['kind'] ?? '',
        jobType: j['jobType'] ?? '',
        subtype: j['subtype'] ?? '',
        purchasePrice: (j['purchasePrice'] ?? 0).toDouble(),
        materialPrice: (j['materialPrice'] ?? 0).toDouble(),
        servicePrice: (j['servicePrice'] ?? 0).toDouble(),
        vendorId: j['vendorId'],
        assignees: _parseAssignees(j['assignees']),
      );

  // The backend stores assignees as a JSON-encoded TEXT column, so list
  // responses can return it either as a real array or as a raw JSON string
  // (e.g. "[\"id1\"]" or "[]") — handle both instead of assuming array.
  static List<String> _parseAssignees(dynamic v) {
    if (v == null) return const [];
    if (v is List) return v.map((e) => e.toString()).toList();
    if (v is String) {
      if (v.isEmpty) return const [];
      try {
        final decoded = jsonDecode(v);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
      return [v];
    }
    return const [];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'qty': qty,
        'unitPrice': unitPrice,
        'discountPct': discountPct,
        'discountAmount': discountAmount,
        'kind': kind,
        'jobType': jobType,
        'subtype': subtype,
        'purchasePrice': purchasePrice,
        'materialPrice': materialPrice,
        'servicePrice': servicePrice,
        'vendorId': vendorId,
        'assignees': assignees,
      };

  LineItem copyWith({
    String? name,
    String? description,
    double? qty,
    double? unitPrice,
    double? discountPct,
    double? discountAmount,
    double? purchasePrice,
    double? materialPrice,
    double? servicePrice,
    String? vendorId,
    List<String>? assignees,
  }) {
    return LineItem(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      discountPct: discountPct ?? this.discountPct,
      discountAmount: discountAmount ?? this.discountAmount,
      kind: kind,
      jobType: jobType,
      subtype: subtype,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      materialPrice: materialPrice ?? this.materialPrice,
      servicePrice: servicePrice ?? this.servicePrice,
      vendorId: vendorId ?? this.vendorId,
      assignees: assignees ?? this.assignees,
    );
  }
}

class ImageItem {
  ImageItem({required this.id, this.label = '', required this.dataUrl});
  final String id;
  final String label;
  final String dataUrl;

  factory ImageItem.fromJson(Map<String, dynamic> j) => ImageItem(
        id: j['id'] ?? '',
        label: j['label'] ?? '',
        dataUrl: j['dataUrl'] ?? '',
      );

  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'dataUrl': dataUrl};
}

class Totals {
  Totals({required this.subtotal, required this.tax, required this.grand});
  final double subtotal;
  final double tax;
  final double grand;
}

/// Mirrors `calcTotals` in the web app: tax is a flat Rupee amount
/// (`taxAmount`), not a percentage of the discounted subtotal — `taxPct`
/// exists in the schema for back-compat but the create/edit flows always
/// send taxPct: 0 and a flat taxAmount instead.
Totals calcTotals(List<LineItem> items, double discountAmount, double taxAmount) {
  final subtotal = items.fold<double>(0, (s, i) => s + i.lineTotal);
  final afterDiscount = subtotal - discountAmount > 0 ? subtotal - discountAmount : 0.0;
  return Totals(subtotal: subtotal, tax: taxAmount, grand: afterDiscount + taxAmount);
}
