import 'dart:typed_data';
import '../models/car.dart';
import '../models/estimate.dart';
import '../models/invoice.dart';
import 'api_client.dart';

class CarsApi {
  CarsApi(this._client);
  final ApiClient _client;

  Future<List<Car>> list({String? q}) => _client.get('/cars', query: {'q': q}, map: (d) => unwrapList(d, Car.fromJson));

  Future<Car> get(String id) => _client.get('/cars/$id', map: (d) => Car.fromJson(d));

  Future<List<Estimate>> estimates(String carId) => _client.get('/cars/$carId/estimates', map: (d) => unwrapList(d, Estimate.fromJson));

  Future<List<Invoice>> invoices(String carId) => _client.get('/cars/$carId/invoices', map: (d) => unwrapList(d, Invoice.fromJson));

  Future<Car> create(Car c) => _client.post('/cars', body: c.toJson(), map: (d) => Car.fromJson(d));

  Future<Car> update(String id, Car c) => _client.put('/cars/$id', body: c.toJson(includeCustomerId: false), map: (d) => Car.fromJson(d));

  Future<void> remove(String id) => _client.delete('/cars/$id');

  Future<PlateDetectionResult> detectPlate(Uint8List bytes, String filename) => _client.uploadPhoto(
        '/cars/detect-plate',
        bytes: bytes,
        filename: filename,
        map: (d) => PlateDetectionResult.fromJson(d),
      );
}
