import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/branding_storage.dart';
import '../models/customer.dart';
import '../models/car.dart';
import '../models/estimate.dart';
import '../models/invoice.dart';
import '../models/staff.dart';
import 'api_providers.dart';
import 'auth_provider.dart';

// Simple whole-list providers, mirroring the web app's React Query usage
// (customersQuery/carsQuery/estimatesQuery/invoicesQuery/staffQuery) — every
// screen that needs these lists watches the same provider.

final customersListProvider = FutureProvider<List<Customer>>((ref) => ref.watch(customersApiProvider).list());
final carsListProvider = FutureProvider<List<Car>>((ref) => ref.watch(carsApiProvider).list());
final estimatesListProvider = FutureProvider<List<Estimate>>((ref) => ref.watch(estimatesApiProvider).list());
final invoicesListProvider = FutureProvider<List<Invoice>>((ref) => ref.watch(invoicesApiProvider).list());
final staffListProvider = FutureProvider<List<StaffMember>>((ref) => ref.watch(staffApiProvider).list());
final vendorsListProvider = FutureProvider<List<Vendor>>((ref) => ref.watch(vendorsApiProvider).list());
final partsListProvider = FutureProvider<List<Part>>((ref) => ref.watch(partsApiProvider).list());
final jobTypesListProvider = FutureProvider<List<JobTypeEntry>>((ref) => ref.watch(jobTypesApiProvider).list());
final companiesListProvider = FutureProvider<List<String>>((ref) => ref.watch(companiesApiProvider).list());
final settingsProvider = FutureProvider<WorkshopSettings>((ref) async {
  final settings = await ref.watch(settingsApiProvider).get();
  if (settings.workshopName.isNotEmpty || settings.logo.isNotEmpty) {
    unawaited(BrandingStorage.instance.save(name: settings.workshopName, logo: settings.logo));
  }
  return settings;
});

/// Last-known tenant name/logo, cached locally — used by the login and
/// splash screens (before authentication) so a returning user on a
/// company-specific install sees their own branding instead of the
/// generic default.
final cachedBrandingProvider = FutureProvider<({String? name, String? logo})>((ref) => BrandingStorage.instance.read());

/// Whether the current company has the Gemini-powered assistant enabled.
/// GET /auth/me already carries this (see AppUser.aiAssistantEnabled), so
/// this derives from the existing auth state instead of a second network
/// call — it updates automatically on login/logout.
final aiAssistantEnabledProvider = Provider<bool>((ref) {
  final user = ref.watch(authControllerProvider).value;
  return user?.aiAssistantEnabled ?? false;
});
