import 'package:flutter/material.dart';

import '../models/report_summary.dart';
import '../theme/app_theme.dart';

/// Tarjeta de un reporte ya realizado. Al tocarla se abre su PDF.
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({required this.report, this.onTap, super.key});

  final ReportSummary report;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Wrap: si el folio y el pago no caben juntos, el pago baja.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(report.folioLabel, style: AppTheme.stationCode),
                if (report.paymentLabel != null) _PaymentChip(report),
              ],
            ),
            const SizedBox(height: 10),
            Text(report.customerName, style: AppTheme.cardTitle),
            if (report.serviceName != null)
              Text(report.serviceName!, style: AppTheme.service),
            const SizedBox(height: 8),
            if (report.locationName != null)
              _InfoRow(icon: Icons.place_outlined, text: report.locationName!),
            _InfoRow(icon: Icons.event_outlined, text: report.dateLabel),
          ],
        ),
      ),
    ),
  );
}

class _PaymentChip extends StatelessWidget {
  const _PaymentChip(this.report);

  final ReportSummary report;

  @override
  Widget build(BuildContext context) {
    final color = switch (report.paymentStatus) {
      'pagado' => AppColors.success,
      'sin_pagar' => AppColors.error,
      _ => AppColors.progress,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        report.paymentLabel!,
        style: AppTheme.chip.copyWith(color: color),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.muted),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppTheme.body)),
      ],
    ),
  );
}
