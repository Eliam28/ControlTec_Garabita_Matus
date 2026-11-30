import 'dart:async';

import 'package:flutter/material.dart';

import '../api/services/report_service.dart';
import '../base/custom_exception.dart';
import '../models/report_summary.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand.dart';
import '../widgets/app_snack_bar.dart';
import '../widgets/report_summary_card.dart';
import 'report_pdf_screen.dart';

/// Pestaña «Reportes»: los reportes hechos hoy y, al escribir en el
/// buscador, cualquier reporte realizado por cliente o folio.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({required this.service, this.visits = 0, super.key});

  /// Sin él (modo de prueba) no hay reportes que consultar.
  final ReportService? service;

  /// Cambia cada vez que se entra a la pestaña, para refrescar la lista.
  final int visits;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const _typingPause = Duration(milliseconds: 400);

  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  String _query = '';
  List<ReportSummary> _reports = const [];
  int _page = 0;
  int _pages = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  /// Descarta la respuesta de una consulta que ya fue reemplazada por otra.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void didUpdateWidget(ReportsScreen old) {
    super.didUpdateWidget(old);
    // Al volver a la pestaña puede haber reportes nuevos de hoy.
    if (old.visits != widget.visits && _query.isEmpty) _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Espera a que el técnico deje de teclear antes de consultar.
  void _onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(_typingPause, () {
      final query = text.trim();
      if (query == _query) return;
      _query = query;
      _reload();
    });
    setState(() {}); // Muestra u oculta el botón de limpiar.
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    _query = '';
    _reload();
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 300) _loadMore();
  }

  Future<ReportPage> _fetch(int page) => widget.service!.list(
    search: _query,
    // Sin búsqueda solo interesan los de hoy; al buscar, todo el historial.
    day: _query.isEmpty ? DateTime.now() : null,
    page: page,
  );

  /// Primera página de la consulta actual.
  Future<void> _reload() async {
    if (widget.service == null) return;
    final request = ++_request;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final page = await _fetch(1);
      if (!mounted || request != _request) return;
      setState(() {
        _reports = page.items;
        _page = 1;
        _pages = page.pages;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _reports = const [];
        _loading = false;
        _error = _message(error);
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _page >= _pages) return;
    final request = _request;
    setState(() => _loadingMore = true);
    try {
      final page = await _fetch(_page + 1);
      if (!mounted || request != _request) return;
      setState(() {
        _reports = [..._reports, ...page.items];
        _page++;
        _pages = page.pages;
        _loadingMore = false;
      });
    } on Object catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _loadingMore = false);
      AppSnackBar.error(context, _message(error));
    }
  }

  String _message(Object error) =>
      error is CustomException ? error.message : ReportService.listError;

  void _open(ReportSummary report) {
    if (!report.hasPdf) {
      AppSnackBar.warning(context, 'Este reporte todavía no tiene PDF');
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ReportPdfScreen(service: widget.service!, report: report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          children: [
            const AppBrand(),
            const SizedBox(height: 24),
            const Text('Reportes', style: AppTheme.screenTitle),
            const SizedBox(height: 16),
            TextField(
              controller: _search,
              enabled: widget.service != null,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              style: AppTheme.input,
              decoration: InputDecoration(
                hintText: 'Buscar por cliente o folio',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
            const SizedBox(height: 20),
            ..._content(),
          ],
        ),
      ),
    ),
  );

  List<Widget> _content() {
    if (widget.service == null) {
      return const [
        _Message('Los reportes no están disponibles en modo de prueba.'),
      ];
    }
    if (_loading) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (_error != null) {
      return [
        _Message(_error!),
        TextButton(onPressed: _reload, child: const Text('Reintentar')),
      ];
    }
    final searching = _query.isNotEmpty;
    if (_reports.isEmpty) {
      return [
        _Message(
          searching
              ? 'No se encontraron reportes con «$_query».'
              : 'Aún no has hecho reportes hoy.',
        ),
      ];
    }
    return [
      Text(
        searching ? 'Resultados de la búsqueda' : 'Hechos hoy',
        style: AppTheme.body,
      ),
      const SizedBox(height: 12),
      for (final report in _reports)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ReportSummaryCard(report: report, onTap: () => _open(report)),
        ),
      if (_loadingMore)
        const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator()),
        ),
    ];
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTheme.body, textAlign: TextAlign.center);
}
