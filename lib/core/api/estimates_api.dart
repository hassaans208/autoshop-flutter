import '../models/estimate.dart';
import '../models/invoice.dart';
import 'api_client.dart';

class EstimatesApi {
  EstimatesApi(this._client);
  final ApiClient _client;

  Future<List<Estimate>> list({String? q, String? status}) =>
      _client.get('/estimates', query: {'q': q, 'status': status}, map: (d) => unwrapList(d, Estimate.fromJson));

  Future<Estimate> get(String id) => _client.get('/estimates/$id', map: (d) => Estimate.fromJson(d));

  Future<Estimate> create(Estimate e) => _client.post('/estimates', body: e.toJson(), map: (d) => Estimate.fromJson(d));

  Future<Estimate> update(String id, Estimate e) =>
      _client.put('/estimates/$id', body: e.toJson(includeIds: false), map: (d) => Estimate.fromJson(d));

  Future<void> remove(String id) => _client.delete('/estimates/$id');

  Future<Invoice> convert(String id, {DateTime? dueDate}) => _client.post(
        '/estimates/$id/convert',
        body: {if (dueDate != null) 'dueDate': dueDate.toUtc().toIso8601String()},
        map: (d) => Invoice.fromJson(d),
      );
}
