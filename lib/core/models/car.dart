class Car {
  Car({
    required this.id,
    required this.customerId,
    required this.plate,
    this.chassis = '',
    this.company = '',
    this.model = '',
    this.year,
    this.color = '#000000',
    this.colorLabel = '',
    this.mileage = 0,
    this.notes = '',
    this.createdAt,
  });

  final String id;
  final String customerId;
  final String plate;
  final String chassis;
  final String company;
  final String model;
  final int? year;
  final String color;
  final String colorLabel;
  final int mileage;
  final String notes;
  final DateTime? createdAt;

  factory Car.fromJson(Map<String, dynamic> j) => Car(
        id: j['id'] ?? '',
        customerId: j['customerId'] ?? '',
        plate: j['plate'] ?? '',
        chassis: j['chassis'] ?? '',
        company: j['company'] ?? '',
        model: j['model'] ?? '',
        year: j['year'],
        color: j['color'] ?? '#000000',
        colorLabel: j['colorLabel'] ?? '',
        mileage: j['mileage'] ?? 0,
        notes: j['notes'] ?? '',
        createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt']) : null,
      );

  Map<String, dynamic> toJson({bool includeCustomerId = true}) => {
        if (includeCustomerId) 'customerId': customerId,
        'plate': plate.toUpperCase(),
        'chassis': chassis,
        'company': company,
        'model': model,
        if (year != null) 'year': year,
        'color': color,
        'colorLabel': colorLabel,
        'mileage': mileage,
        'notes': notes,
      };
}

class PlateDetectionResult {
  PlateDetectionResult({required this.plate, required this.confidence, this.error});
  final String? plate;
  final double confidence;
  final String? error;

  factory PlateDetectionResult.fromJson(Map<String, dynamic> j) => PlateDetectionResult(
        plate: (j['plate'] as String?)?.isNotEmpty == true ? j['plate'] : null,
        confidence: (j['confidence'] ?? 0).toDouble(),
        error: j['error'],
      );
}
