class AppUser {
  AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.phone,
    required this.active,
    this.aiAssistantEnabled = false,
  });

  final String id;
  final String email;
  final String name;
  final String role;
  final String phone;
  final bool active;

  /// Mirrors ClientCompany.AIAssistantEnabled, surfaced on GET /auth/me —
  /// gates whether the Assistant entry shows up in the app.
  final bool aiAssistantEnabled;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] ?? '',
        email: j['email'] ?? '',
        name: j['name'] ?? '',
        role: j['role'] ?? '',
        phone: j['phone'] ?? '',
        active: j['active'] ?? true,
        aiAssistantEnabled: j['aiAssistantEnabled'] ?? false,
      );
}

/// Roles mirror the backend's RequireRole gates exactly (see autoworkshop/routes/routes.go).
class Roles {
  static const owner = 'owner';
  static const manager = 'manager';
  static const mechanic = 'mechanic';
  static const receptionist = 'receptionist';
  static const accountant = 'accountant';
}
