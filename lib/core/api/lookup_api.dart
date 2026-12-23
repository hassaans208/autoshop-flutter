import '../models/staff.dart';
import 'api_client.dart';

class StaffApi {
  StaffApi(this._client);
  final ApiClient _client;

  Future<List<StaffMember>> list() => _client.get('/staff', map: (d) => unwrapList(d, StaffMember.fromJson));

  Future<StaffMember> create({
    required String email,
    required String password,
    required String name,
    required String role,
    String phone = '',
    double salary = 0,
  }) =>
      _client.post('/staff', body: {
        'email': email,
        'password': password,
        'name': name,
        'role': role,
        'phone': phone,
        'salary': salary,
      }, map: (d) => StaffMember.fromJson(d));

  Future<StaffMember> update(String id, Map<String, dynamic> patch) =>
      _client.put('/staff/$id', body: patch, map: (d) => StaffMember.fromJson(d));

  Future<void> remove(String id) => _client.delete('/staff/$id');
}

class VendorsApi {
  VendorsApi(this._client);
  final ApiClient _client;

  Future<List<Vendor>> list() => _client.get('/vendors', map: (d) => unwrapList(d, Vendor.fromJson));
  Future<Vendor> get(String id) => _client.get('/vendors/$id', map: (d) => Vendor.fromJson(d));
  Future<Vendor> create(Vendor v) => _client.post('/vendors', body: v.toJson(), map: (d) => Vendor.fromJson(d));
  Future<Vendor> update(String id, Vendor v) => _client.put('/vendors/$id', body: v.toJson(), map: (d) => Vendor.fromJson(d));
  Future<void> remove(String id) => _client.delete('/vendors/$id');
}

class PartsApi {
  PartsApi(this._client);
  final ApiClient _client;

  Future<List<Part>> list() => _client.get('/parts', map: (d) => unwrapList(d, Part.fromJson));
  Future<Part> get(String id) => _client.get('/parts/$id', map: (d) => Part.fromJson(d));
  Future<Part> create(Part p) => _client.post('/parts', body: p.toJson(), map: (d) => Part.fromJson(d));
  Future<Part> update(String id, Part p) => _client.put('/parts/$id', body: p.toJson(), map: (d) => Part.fromJson(d));
  Future<void> remove(String id) => _client.delete('/parts/$id');
}

class JobTypesApi {
  JobTypesApi(this._client);
  final ApiClient _client;

  Future<List<JobTypeEntry>> list() => _client.get(
        '/job-types',
        map: (d) {
          final list = (d is Map ? (d['data'] ?? d['list'] ?? d['jobTypes']) : d) ?? [];
          return (list as List).map((e) => JobTypeEntry.fromJson(e)).toList();
        },
      );

  Future<void> replace(List<JobTypeEntry> entries) => _client.put('/job-types', body: {'list': entries.map((e) => e.toJson()).toList()});
}

class SettingsApi {
  SettingsApi(this._client);
  final ApiClient _client;

  Future<WorkshopSettings> get() => _client.get('/settings', map: (d) => WorkshopSettings.fromJson(d));
  Future<WorkshopSettings> update(WorkshopSettings s) => _client.put('/settings', body: s.toJson(), map: (d) => WorkshopSettings.fromJson(d));
}

class CompaniesApi {
  CompaniesApi(this._client);
  final ApiClient _client;

  Future<List<String>> list() => _client.get('/companies', map: (d) {
        final data = (d is Map && d['data'] is List) ? d['data'] : d;
        return (data as List).map((e) => e is String ? e : (e['name'] ?? '').toString()).toList();
      });

  Future<void> add(String name) => _client.post('/companies', body: {'name': name});
}
