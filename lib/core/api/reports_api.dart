import 'api_client.dart';

class RevenueBucket {
  RevenueBucket({required this.bucket, required this.revenue, required this.paid, required this.invoices});
  final String bucket;
  final double revenue;
  final double paid;
  final int invoices;

  factory RevenueBucket.fromJson(Map<String, dynamic> j) => RevenueBucket(
        bucket: j['bucket'] ?? '',
        revenue: (j['revenue'] ?? 0).toDouble(),
        paid: (j['paid'] ?? 0).toDouble(),
        invoices: j['invoices'] ?? 0,
      );
}

class RevenueReport {
  RevenueReport({required this.series, required this.totalRevenue, required this.totalPaid, required this.outstanding, required this.totalInvoices});
  final List<RevenueBucket> series;
  final double totalRevenue;
  final double totalPaid;
  final double outstanding;
  final int totalInvoices;

  factory RevenueReport.fromJson(Map<String, dynamic> j) {
    final totals = (j['totals'] as Map?) ?? {};
    return RevenueReport(
      series: ((j['series'] ?? []) as List).map((e) => RevenueBucket.fromJson(e)).toList(),
      totalRevenue: (totals['revenue'] ?? 0).toDouble(),
      totalPaid: (totals['paid'] ?? 0).toDouble(),
      outstanding: (totals['outstanding'] ?? 0).toDouble(),
      totalInvoices: totals['invoices'] ?? 0,
    );
  }
}

class TopCustomerRow {
  TopCustomerRow({required this.name, required this.invoices, required this.revenue});
  final String name;
  final int invoices;
  final double revenue;

  factory TopCustomerRow.fromJson(Map<String, dynamic> j) => TopCustomerRow(
        name: j['name'] ?? '',
        invoices: j['invoices'] ?? 0,
        revenue: (j['revenue'] ?? 0).toDouble(),
      );
}

class MechanicPerformanceRow {
  MechanicPerformanceRow({required this.name, required this.jobs, required this.revenue});
  final String name;
  final int jobs;
  final double revenue;

  factory MechanicPerformanceRow.fromJson(Map<String, dynamic> j) => MechanicPerformanceRow(
        name: j['name'] ?? '',
        jobs: j['jobs'] ?? 0,
        revenue: (j['revenue'] ?? 0).toDouble(),
      );
}

class ReportsApi {
  ReportsApi(this._client);
  final ApiClient _client;

  Future<RevenueReport> revenue({String? from, String? to, String groupBy = 'day'}) => _client.get(
        '/reports/revenue',
        query: {'from': from, 'to': to, 'groupBy': groupBy},
        map: (d) => RevenueReport.fromJson(d),
      );

  Future<List<TopCustomerRow>> topCustomers({int limit = 10, String? from, String? to}) => _client.get(
        '/reports/top-customers',
        query: {'limit': limit, 'from': from, 'to': to},
        map: (d) => (d as List).map((e) => TopCustomerRow.fromJson(e)).toList(),
      );

  Future<List<MechanicPerformanceRow>> mechanicPerformance({String? from, String? to}) => _client.get(
        '/reports/mechanic-performance',
        query: {'from': from, 'to': to},
        map: (d) => (d as List).map((e) => MechanicPerformanceRow.fromJson(e)).toList(),
      );
}
