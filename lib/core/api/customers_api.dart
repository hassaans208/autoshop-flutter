import '../models/customer.dart';
import '../models/car.dart';
import '../models/invoice.dart';
import 'api_client.dart';

class CustomersApi {
  CustomersApi(this._client);
  final ApiClient _client;

  Future<List<Customer>> list({String? q}) => _client.get(
        '/customers',
        query: {'q': q},
        map: (d) => unwrapList(d, Customer.fromJson),
      );

  Future<Customer> get(String id) => _client.get('/customers/$id', map: (d) => Customer.fromJson(d));

  Future<Customer?> getByPhone(String phone) async {
    try {
      return await _client.get('/customers/by-phone/${Uri.encodeComponent(phone)}', map: (d) => Customer.fromJson(d));
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<List<Car>> cars(String customerId) => _client.get('/customers/$customerId/cars', map: (d) => unwrapList(d, Car.fromJson));

  Future<List<Invoice>> invoices(String customerId) =>
      _client.get('/customers/$customerId/invoices', map: (d) => unwrapList(d, Invoice.fromJson));

  Future<Customer> create(Customer c) => _client.post('/customers', body: c.toJson(), map: (d) => Customer.fromJson(d));

  Future<Customer> update(String id, Customer c) => _client.put('/customers/$id', body: c.toJson(), map: (d) => Customer.fromJson(d));

  Future<void> remove(String id) => _client.delete('/customers/$id');
}
