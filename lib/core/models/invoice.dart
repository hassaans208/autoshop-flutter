import 'line_item.dart';

class Payment {
  Payment({required this.id, required this.date, required this.amount, required this.method, this.note = ''});
  final String id;
  final DateTime date;
  final double amount;
  final String method;
  final String note;

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'] ?? '',
        date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
        amount: (j['amount'] ?? 0).toDouble(),
        method: j['method'] ?? 'Cash',
        note: j['note'] ?? '',
      );
}

class Invoice {
  Invoice({
    required this.id,
    required this.number,
    required this.date,
    this.dueDate,
    required this.customerId,
    required this.carId,
    this.jobTypes = const [],
    this.subtypes = const [],
    this.mechanicId,
    this.status = 'Unpaid',
    this.notes = '',
    this.items = const [],
    this.images = const [],
    this.payments = const [],
    this.discountAmount = 0,
    this.taxAmount = 0,
    this.subtotal = 0,
    this.tax = 0,
    this.grand = 0,
    this.deliveryDate,
    this.finalMileage = 0,
    this.warranty = '',
  });

  final String id;
  final String number;
  final DateTime date;
  final DateTime? dueDate;
  final String customerId;
  final String carId;
  final List<String> jobTypes;
  final List<String> subtypes;
  final String? mechanicId;
  final String status;
  final String notes;
  final List<LineItem> items;
  final List<ImageItem> images;
  final List<Payment> payments;
  final double discountAmount;
  final double taxAmount;
  final double subtotal;
  final double tax;
  final double grand;
  final DateTime? deliveryDate;
  final int finalMileage;
  final String warranty;

  double get paid => payments.fold<double>(0, (s, p) => s + p.amount);
  double get balance => grand - paid;

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
        id: j['id'] ?? '',
        number: j['number'] ?? '',
        date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
        dueDate: j['dueDate'] != null ? DateTime.tryParse(j['dueDate']) : null,
        customerId: j['customerId'] ?? '',
        carId: j['carId'] ?? '',
        jobTypes: List<String>.from(j['jobTypes'] ?? const []),
        subtypes: List<String>.from(j['subtypes'] ?? const []),
        mechanicId: j['mechanicId'],
        status: j['status'] ?? 'Unpaid',
        notes: j['notes'] ?? '',
        items: ((j['items'] ?? []) as List).map((e) => LineItem.fromJson(e)).toList(),
        images: ((j['images'] ?? []) as List).map((e) => ImageItem.fromJson(e)).toList(),
        payments: ((j['payments'] ?? []) as List).map((e) => Payment.fromJson(e)).toList(),
        discountAmount: (j['discountAmount'] ?? 0).toDouble(),
        taxAmount: (j['taxAmount'] ?? 0).toDouble(),
        subtotal: (j['subtotal'] ?? 0).toDouble(),
        tax: (j['tax'] ?? 0).toDouble(),
        grand: (j['grand'] ?? 0).toDouble(),
        deliveryDate: j['deliveryDate'] != null ? DateTime.tryParse(j['deliveryDate']) : null,
        finalMileage: j['finalMileage'] ?? 0,
        warranty: j['warranty'] ?? '',
      );

  Map<String, dynamic> toJson({bool includeIds = true}) => {
        if (includeIds) ...{'customerId': customerId, 'carId': carId},
        'date': date.toUtc().toIso8601String(),
        if (dueDate != null) 'dueDate': dueDate!.toUtc().toIso8601String(),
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
        if (deliveryDate != null) 'deliveryDate': deliveryDate!.toUtc().toIso8601String(),
        'finalMileage': finalMileage,
        'warranty': warranty,
      };
}
