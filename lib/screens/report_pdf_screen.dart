import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../api/services/report_service.dart';
import '../base/custom_exception.dart';
import '../models/report_summary.dart';
import '../theme/app_theme.dart';

/// Muestra el PDF oficial de un reporte. Se descarga con la sesión y se
/// queda en memoria: no se guarda en el teléfono.
class ReportPdfScreen extends StatefulWidget {
  const ReportPdfScreen({
    required this.service,
    required this.report,
    super.key,
  });

  final ReportService service;
  final ReportSummary report;

  @override
  State<ReportPdfScreen> createState() => _ReportPdfScreenState();
}

class _ReportPdfScreenState extends State<ReportPdfScreen> {
  PdfController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final bytes = await widget.service.pdf(widget.report.id);
      if (!mounted) return;
      setState(() {
        _controller = PdfController(document: PdfDocument.openData(bytes));
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is CustomException
            ? error.message
            : ReportService.pdfError;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.report.folioLabel),
      backgroundColor: AppColors.background,
    ),
    body: SafeArea(child: _body()),
  );

  Widget _body() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, style: AppTheme.body, textAlign: TextAlign.center),
              TextButton(onPressed: _load, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }
    final controller = _controller;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return PdfView(
      controller: controller,
      scrollDirection: Axis.vertical,
      builders: PdfViewBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        pageLoaderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, _) => const Center(
          child: Text(ReportService.pdfError, style: AppTheme.body),
        ),
      ),
    );
  }
}
