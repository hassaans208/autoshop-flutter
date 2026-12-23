import 'line_item.dart';

class Estimate {
  Estimate({
    required this.id,
    required this.number,
    required this.date,
    required this.customerId,
    required this.carId,
    this.jobTypes = const [],
    this.subtypes = const [],
    this.mechanicId,
    this.status = 'Draft',
    this.notes = '',
    this.items = const [],
    this.images = const [],
    this.discountAmount = 0,
    this.taxAmount = 0,
    this.subtotal = 0,
    this.tax = 0,
    this.grand = 0,
    this.convertedInvoiceId,
  });

  final String id;
  final String number;
  final DateTime date;
  final String customerId;
  final String carId;
  final List<String> jobTypes;
  final List<String> subtypes;
  final String? mechanicId;
  final String status;
  final String notes;
  final List<LineItem> items;
  final List<ImageItem> images;
  final double discountAmount;
  final double taxAmount;
  final double subtotal;
  final double tax;
  final double grand;
  final String? convertedInvoiceId;

  factory Estimate.fromJson(Map<String, dynamic> j) => Estimate(
        id: j['id'] ?? '',
        number: j['number'] ?? '',
        date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
        customerId: j['customerId'] ?? '',
        carId: j['carId'] ?? '',
        jobTypes: List<String>.from(j['jobTypes'] ?? const []),
        subtypes: List<String>.from(j['subtypes'] ?? const []),
        mechanicId: j['mechanicId'],
        status: j['status'] ?? 'Draft',
        notes: j['notes'] ?? '',
        items: ((j['items'] ?? []) as List).map((e) => LineItem.fromJson(e)).toList(),
        images: ((j['images'] ?? []) as List).map((e) => ImageItem.fromJson(e)).toList(),
        discountAmount: (j['discountAmount'] ?? 0).toDouble(),
        taxAmount: (j['taxAmount'] ?? 0).toDouble(),
        subtotal: (j['subtotal'] ?? 0).toDouble(),
        tax: (j['tax'] ?? 0).toDouble(),
        grand: (j['grand'] ?? 0).toDouble(),
        convertedInvoiceId: j['convertedInvoiceId'],
      );

  Map<String, dynamic> toJson({bool includeIds = true}) => {
        if (includeIds) ...{'customerId': customerId, 'carId': carId},
        'date': date.toUtc().toIso8601String(),
        'jobTypes': jobTypes,
        'subtypes': subtypes,
        'mechanicId': mechanicId,
        'status': status,
        'notes': notes,
        'items': items.map((e) => e.toJson()).toList(),
        'images': images.map((e) => e.toJson()).toList(),
        'discountAmount': discountAmount,
        'taxPct': 0,
        'taxAmount': taxAmount,
      };
}
