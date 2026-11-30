abstract final class ApiRoutes {
  static const login = '/auth/mobile/login';
  static const refresh = '/auth/mobile/refresh';
  static const logout = '/auth/mobile/logout';
  static const me = '/auth/mobile/me';
  static const myDay = '/scheduling/my-day';
  static const profile = '/profile';
  static const signature = '/profile/signature';
  static const signatureImage = '/profile/signature/image';

  // Reporte de un servicio.
  static String startReport(String visitId) =>
      '/scheduling/visits/$visitId/report/start';
  static String reportContext(String visitId) =>
      '/reports/visits/$visitId/context';
  static String reportProducts(String visitId) =>
      '/reports/visits/$visitId/products';
  static String reportFile(String reportId, String filename) =>
      '/reports/files/${Uri.encodeComponent(reportId)}/${Uri.encodeComponent(filename)}';
  static String reportStation(String visitId, String stationId) =>
      '/reports/visits/$visitId/stations/$stationId';
  static String completeReport(String visitId) =>
      '/reports/visits/$visitId/complete';
  // Reportes ya realizados.
  static const reports = '/reports';
  static String reportPdf(String reportId) =>
      '/reports/${Uri.encodeComponent(reportId)}/pdf';
  static String reportPayment(String visitId) =>
      '/reports/visits/$visitId/payment';
}
