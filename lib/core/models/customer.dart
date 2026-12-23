class Customer {
  Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    this.address = '',
    this.notes = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String notes;
  final DateTime? createdAt;

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        email: j['email'] ?? '',
        address: j['address'] ?? '',
        notes: j['notes'] ?? '',
        createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt']) : null,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
      };
}
