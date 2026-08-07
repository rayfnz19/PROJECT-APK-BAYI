import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/app_colors.dart';
import '../models/analysis_job.dart';

/// One row for an [AnalysisJob] - used on the Home screen's "Analysis
/// History" preview and on the full History screen, so both stay visually
/// identical and the status icon/color/label logic only lives in one place.
class AnalysisJobTile extends StatelessWidget {
  const AnalysisJobTile({super.key, required this.job});

  final AnalysisJob job;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(_iconFor(job.status), color: _colorFor(job.status)),
        title: Text(job.result?.topCause?.label ?? _statusLabel(job.status)),
        subtitle: Text(DateFormat('d MMM yyyy, HH:mm').format(job.createdAt.toLocal())),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/analysis/${job.id}'),
      ),
    );
  }

  IconData _iconFor(AnalysisStatus s) {
    switch (s) {
      case AnalysisStatus.completed:
        return Icons.check_circle;
      case AnalysisStatus.failed:
        return Icons.error;
      default:
        return Icons.hourglass_top;
    }
  }

  Color _colorFor(AnalysisStatus s) {
    switch (s) {
      case AnalysisStatus.completed:
        return AppColors.success;
      case AnalysisStatus.failed:
        return AppColors.danger;
      default:
        return AppColors.primary;
    }
  }

  String _statusLabel(AnalysisStatus s) {
    switch (s) {
      case AnalysisStatus.pending:
        return 'Waiting to be processed';
      case AnalysisStatus.processing:
        return 'Processing';
      case AnalysisStatus.failed:
        return 'Failed';
      case AnalysisStatus.completed:
        return 'Done';
    }
  }
}
