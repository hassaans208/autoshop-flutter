import '../models/invoice.dart';
import 'api_client.dart';

class InvoicesApi {
  InvoicesApi(this._client);
  final ApiClient _client;

  Future<List<Invoice>> list({String? q, String? status}) =>
      _client.get('/invoices', query: {'q': q, 'status': status}, map: (d) => unwrapList(d, Invoice.fromJson));

  Future<Invoice> get(String id) => _client.get('/invoices/$id', map: (d) => Invoice.fromJson(d));

  Future<Invoice> create(Invoice inv) => _client.post('/invoices', body: inv.toJson(), map: (d) => Invoice.fromJson(d));

  Future<Invoice> update(String id, Invoice inv) =>
      _client.put('/invoices/$id', body: inv.toJson(includeIds: false), map: (d) => Invoice.fromJson(d));

  Future<void> remove(String id) => _client.delete('/invoices/$id');

  Future<Invoice> addPayment(String id, {required DateTime date, required double amount, required String method, String note = ''}) =>
      _client.post(
        '/invoices/$id/payments',
        body: {'date': date.toUtc().toIso8601String(), 'amount': amount, 'method': method, 'note': note},
        map: (d) => Invoice.fromJson(d),
      );

  Future<void> deletePayment(String invoiceId, String paymentId) => _client.delete('/invoices/$invoiceId/payments/$paymentId');
}
