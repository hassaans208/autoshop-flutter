class StaffMember {
  StaffMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.salary = 0,
    this.active = true,
    this.designation = '',
    this.marketplaceOptIn = false,
    this.online = false,
    this.photo = '',
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String phone;
  final double salary;
  final bool active;
  final String designation;
  final bool marketplaceOptIn;
  final bool online;
  final String photo;

  factory StaffMember.fromJson(Map<String, dynamic> j) => StaffMember(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        email: j['email'] ?? '',
        role: j['role'] ?? '',
        phone: j['phone'] ?? '',
        salary: (j['salary'] ?? 0).toDouble(),
        active: j['active'] ?? true,
        designation: j['designation'] ?? '',
        marketplaceOptIn: j['marketplaceOptIn'] ?? false,
        online: j['online'] ?? false,
        photo: j['photo'] ?? '',
      );
}

class Vendor {
  Vendor({required this.id, required this.name, required this.kind, this.phone = '', this.email = '', this.notes = ''});
  final String id;
  final String name;
  final String kind; // 'company' | 'vendor'
  final String phone;
  final String email;
  final String notes;

  factory Vendor.fromJson(Map<String, dynamic> j) => Vendor(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        kind: j['kind'] ?? 'vendor',
        phone: j['phone'] ?? '',
        email: j['email'] ?? '',
        notes: j['notes'] ?? '',
      );

  Map<String, dynamic> toJson() => {'name': name, 'kind': kind, 'phone': phone, 'email': email, 'notes': notes};
}

class Part {
  Part({required this.id, required this.name, this.vendorId, this.defaultPurchasePrice = 0, this.defaultSalePrice = 0, this.notes = ''});
  final String id;
  final String name;
  final String? vendorId;
  final double defaultPurchasePrice;
  final double defaultSalePrice;
  final String notes;

  factory Part.fromJson(Map<String, dynamic> j) => Part(
        id: j['id'] ?? '',
        name: j['name'] ?? '',
        vendorId: j['vendorId'],
        defaultPurchasePrice: (j['defaultPurchasePrice'] ?? 0).toDouble(),
        defaultSalePrice: (j['defaultSalePrice'] ?? 0).toDouble(),
        notes: j['notes'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'vendorId': vendorId,
        'defaultPurchasePrice': defaultPurchasePrice,
        'defaultSalePrice': defaultSalePrice,
        'notes': notes,
      };
}

class JobTypeEntry {
  JobTypeEntry({required this.name, this.subtypes = const []});
  final String name;
  final List<String> subtypes;

  factory JobTypeEntry.fromJson(Map<String, dynamic> j) => JobTypeEntry(
        name: j['name'] ?? '',
        subtypes: List<String>.from(j['subtypes'] ?? const []),
      );

  Map<String, dynamic> toJson() => {'name': name, 'subtypes': subtypes};
}

class WorkshopSettings {
  WorkshopSettings({
    this.workshopName = '',
    this.tagline = '',
    this.currency = 'PKR',
    this.estPrefix = 'EST',
    this.invPrefix = 'INV',
    this.logo = '',
  });

  final String workshopName;
  final String tagline;
  final String currency;
  final String estPrefix;
  final String invPrefix;
  final String logo;

  factory WorkshopSettings.fromJson(Map<String, dynamic> j) => WorkshopSettings(
        workshopName: j['workshopName'] ?? '',
        tagline: j['tagline'] ?? '',
        currency: j['currency'] ?? 'PKR',
        estPrefix: j['estPrefix'] ?? 'EST',
        invPrefix: j['invPrefix'] ?? 'INV',
        logo: j['logo'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'workshopName': workshopName,
        'tagline': tagline,
        'currency': currency,
        'estPrefix': estPrefix,
        'invPrefix': invPrefix,
        'logo': logo,
      };
}
