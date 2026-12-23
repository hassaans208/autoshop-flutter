import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Caches the last-known tenant logo + workshop name locally so the login
/// and splash screens — shown before the API can be reached — can still
/// show a company's own branding instead of always falling back to the
/// generic Aviner mark. Updated whenever Settings loads successfully.
class BrandingStorage {
  BrandingStorage._();
  static final instance = BrandingStorage._();

  final _storage = const FlutterSecureStorage();
  static const _nameKey = 'awp_brand_name';
  static const _logoKey = 'awp_brand_logo';

  Future<void> save({required String name, required String logo}) async {
    await _storage.write(key: _nameKey, value: name);
    await _storage.write(key: _logoKey, value: logo);
  }

  Future<({String? name, String? logo})> read() async {
    final name = await _storage.read(key: _nameKey);
    final logo = await _storage.read(key: _logoKey);
    return (name: name, logo: logo);
  }
}
