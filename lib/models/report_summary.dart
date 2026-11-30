/// Un reporte ya realizado, tal como llega en la lista de GET /reports.
class ReportSummary {
  const ReportSummary({
    required this.id,
    required this.customerName,
    required this.reportDate,
    this.folio,
    this.locationName,
    this.serviceName,
    this.paymentStatus,
    this.hasPdf = false,
  });

  final String id;
  final String? folio;
  final String customerName;
  final String? locationName;
  final String? serviceName;

  /// Fecha del servicio, "2026-11-30".
  final String reportDate;

  /// pendiente, pagado o sin_pagar.
  final String? paymentStatus;

  /// El PDF se archiva al firmar; un borrador todavía no lo tiene.
  final bool hasPdf;

  factory ReportSummary.fromJson(Map<String, dynamic> json) => ReportSummary(
    id: json['id'] as String,
    folio: json['report_number'] as String?,
    customerName: json['customer_name'] as String? ?? 'Sin cliente',
    locationName: json['location_name'] as String?,
    serviceName: json['service_name'] as String?,
    reportDate: json['report_date'] as String,
    paymentStatus: json['payment_status'] as String?,
    hasPdf: json['pdf_size_bytes'] != null,
  );

  String get folioLabel => folio ?? 'Sin folio';

  /// "30/11/2026".
  String get dateLabel {
    final parts = reportDate.split('-');
    return parts.length == 3
        ? '${parts[2]}/${parts[1]}/${parts[0]}'
        : reportDate;
  }

  String? get paymentLabel => switch (paymentStatus) {
    'pagado' => 'Pagado',
    'sin_pagar' => 'Sin pagar',
    'pendiente' => 'Pago pendiente',
    _ => null,
  };
}

/// Una página del historial de reportes.
class ReportPage {
  const ReportPage({required this.items, required this.pages});

  final List<ReportSummary> items;

  /// Cuántas páginas hay en total para esta consulta.
  final int pages;

  factory ReportPage.fromJson(Map<String, dynamic> json) => ReportPage(
    items: (json['items'] as List)
        .map((r) => ReportSummary.fromJson(r as Map<String, dynamic>))
        .toList(),
    pages: json['pages'] as int? ?? 1,
  );
}
