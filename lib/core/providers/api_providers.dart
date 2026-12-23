import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/assistant_api.dart';
import '../api/auth_api.dart';
import '../api/customers_api.dart';
import '../api/cars_api.dart';
import '../api/estimates_api.dart';
import '../api/invoices_api.dart';
import '../api/lookup_api.dart';
import '../api/reports_api.dart';

final apiClientProvider = Provider((ref) => ApiClient.instance);

final authApiProvider = Provider((ref) => AuthApi(ref.watch(apiClientProvider)));
final customersApiProvider = Provider((ref) => CustomersApi(ref.watch(apiClientProvider)));
final carsApiProvider = Provider((ref) => CarsApi(ref.watch(apiClientProvider)));
final estimatesApiProvider = Provider((ref) => EstimatesApi(ref.watch(apiClientProvider)));
final invoicesApiProvider = Provider((ref) => InvoicesApi(ref.watch(apiClientProvider)));
final staffApiProvider = Provider((ref) => StaffApi(ref.watch(apiClientProvider)));
final vendorsApiProvider = Provider((ref) => VendorsApi(ref.watch(apiClientProvider)));
final partsApiProvider = Provider((ref) => PartsApi(ref.watch(apiClientProvider)));
final jobTypesApiProvider = Provider((ref) => JobTypesApi(ref.watch(apiClientProvider)));
final settingsApiProvider = Provider((ref) => SettingsApi(ref.watch(apiClientProvider)));
final companiesApiProvider = Provider((ref) => CompaniesApi(ref.watch(apiClientProvider)));
final reportsApiProvider = Provider((ref) => ReportsApi(ref.watch(apiClientProvider)));
final assistantApiProvider = Provider((ref) => AssistantApi(ref.watch(apiClientProvider)));
