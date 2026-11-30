import 'package:controltec_app/api/api_routes.dart';
import 'package:controltec_app/main.dart';
import 'package:controltec_app/models/auth_tokens.dart';
import 'package:controltec_app/screens/report_pdf_screen.dart';
import 'package:controltec_app/screens/reports_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/login_test_support.dart';
import 'support/session_test_support.dart';

const _tokens = AuthTokens(
  accessToken: 'saved-access',
  refreshToken: 'saved-refresh',
);

final _today = DateTime.now().toIso8601String().substring(0, 10);

Map<String, dynamic> _report(int i, {String? customer}) => {
  'id': 'report-$i',
  'report_number': 'R-000$i',
  'visit_id': 'visit-$i',
  'customer_id': 'customer-$i',
  'customer_name': customer ?? 'Cliente $i',
  'location_name': 'Sucursal $i',
  'service_name': 'Fumigación',
  'status': 'completado',
  'report_date': '2026-11-30',
  'payment_status': 'pagado',
  'pdf_size_bytes': 1024,
};

Map<String, dynamic> _page(List<Map<String, dynamic>> items, {int pages = 1}) =>
    {
      'items': items,
      'total': items.length,
      'page': 1,
      'page_size': 25,
      'pages': pages,
    };

/// Abre la app con sesión y entra a la pestaña Reportes.
Future<void> _openReports(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) reports,
) async {
  final dependencies = sessionDependencies(
    store: MemoryStore()..tokens = _tokens,
    handler: (request) async {
      switch (request.url.path) {
        case ApiRoutes.me:
          return jsonResponse({'user': mobileSession()['user']});
        case ApiRoutes.myDay:
          return jsonResponse(todayVisits());
        default:
          return reports(request);
      }
    },
  );
  await tester.pumpWidget(MainApp(dependencies: dependencies));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Reportes'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Shows the reports made today', (tester) async {
    final queries = <Map<String, String>>[];
    await _openReports(tester, (request) async {
      expect(request.url.path, ApiRoutes.reports);
      expect(request.headers['Authorization'], 'Bearer saved-access');
      queries.add(request.url.queryParameters);
      return jsonResponse(_page([_report(1), _report(2)]));
    });

    expect(find.byType(ReportsScreen), findsOneWidget);
    expect(queries.single, {'from': _today, 'to': _today, 'page': '1'});
    expect(find.text('Hechos hoy'), findsOneWidget);
    expect(find.text('R-0001'), findsOneWidget);
    expect(find.text('Cliente 2'), findsOneWidget);
    expect(find.text('30/11/2026'), findsNWidgets(2));
    expect(find.text('Pagado'), findsNWidgets(2));
  });

  testWidgets('Says so when there are no reports today', (tester) async {
    await _openReports(tester, (_) async => jsonResponse(_page([])));
    expect(find.text('Aún no has hecho reportes hoy.'), findsOneWidget);
  });

  testWidgets('Searches the whole history by customer or folio', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    await _openReports(tester, (request) async {
      final query = request.url.queryParameters;
      queries.add(query);
      return jsonResponse(
        _page(
          query.containsKey('search')
              ? [_report(7, customer: 'Panadería La Espiga')]
              : [_report(1)],
        ),
      );
    });

    await tester.enterText(find.byType(TextField), ' espiga ');
    await tester.pump(const Duration(milliseconds: 100));
    // Mientras se teclea no se consulta.
    expect(queries, hasLength(1));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // Al buscar no se limita a hoy.
    expect(queries.last, {'search': 'espiga', 'page': '1'});
    expect(find.text('Resultados de la búsqueda'), findsOneWidget);
    expect(find.text('Panadería La Espiga'), findsOneWidget);
    expect(find.text('R-0001'), findsNothing);

    // Limpiar la búsqueda regresa a los de hoy.
    await tester.tap(find.byTooltip('Limpiar búsqueda'));
    await tester.pumpAndSettle();
    expect(queries.last, {'from': _today, 'to': _today, 'page': '1'});
    expect(find.text('R-0001'), findsOneWidget);
  });

  testWidgets('Says so when the search finds nothing', (tester) async {
    await _openReports(tester, (_) async => jsonResponse(_page([])));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('No se encontraron reportes con «zzz».'), findsOneWidget);
  });

  testWidgets('Loads the next page when reaching the end', (tester) async {
    final pages = <String>[];
    await _openReports(tester, (request) async {
      final page = request.url.queryParameters['page']!;
      pages.add(page);
      return jsonResponse(
        _page(
          page == '1'
              ? [for (int i = 0; i < 8; i++) _report(i)]
              : [_report(9, customer: 'Último cliente')],
          pages: 2,
        ),
      );
    });

    expect(pages, ['1']);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(pages, ['1', '2']);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Último cliente'), findsOneWidget);
    expect(pages, ['1', '2']);
  });

  testWidgets('Shows the API error and retries', (tester) async {
    bool fail = true;
    await _openReports(tester, (_) async {
      if (fail) return jsonResponse({'detail': 'Servicio no disponible'}, 503);
      return jsonResponse(_page([_report(1)]));
    });

    expect(find.text('Servicio no disponible'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('R-0001'), findsOneWidget);
  });

  testWidgets('Refreshes today when coming back to the tab', (tester) async {
    int calls = 0;
    await _openReports(tester, (_) async {
      calls++;
      return jsonResponse(_page([for (int i = 0; i < calls; i++) _report(i)]));
    });

    expect(find.text('R-0001'), findsNothing);
    await tester.tap(find.text('Mi día'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reportes'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('R-0001'), findsOneWidget);
  });

  testWidgets('Tapping a report asks the API for its PDF', (tester) async {
    final paths = <String>[];
    await _openReports(tester, (request) async {
      paths.add(request.url.path);
      if (request.url.path == ApiRoutes.reports) {
        return jsonResponse(_page([_report(1)]));
      }
      expect(request.headers['Accept'], 'application/pdf');
      return jsonResponse({'detail': 'El reporte no existe'}, 404);
    });

    await tester.tap(find.text('Cliente 1'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportPdfScreen), findsOneWidget);
    expect(paths.last, '/reports/report-1/pdf');
    expect(find.text('El reporte no existe'), findsOneWidget);
  });

  testWidgets('A report without PDF only warns', (tester) async {
    await _openReports(tester, (request) async {
      expect(request.url.path, ApiRoutes.reports);
      return jsonResponse(_page([_report(1)..remove('pdf_size_bytes')]));
    });

    await tester.tap(find.text('Cliente 1'));
    await tester.pump();
    expect(find.byType(ReportPdfScreen), findsNothing);
    expect(find.text('Este reporte todavía no tiene PDF'), findsOneWidget);
  });
}
