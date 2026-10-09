import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import '../utils/json_utils.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Loading…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceMint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 44, color: AppColors.primary),
              const SizedBox(height: 12),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.35),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final String status;

  Color get _fg {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
      case 'PAID':
      case 'LOW':
      case 'CONNECTED':
        return AppColors.primary;
      case 'PENDING':
      case 'PENDING_PAYMENT':
      case 'PROCESSING':
      case 'PENDING REVIEW':
      case 'ELEVATED':
      case 'MODERATE':
        return AppColors.warning;
      case 'FAILED':
      case 'CRITICAL':
      case 'INACTIVE':
      case 'TRIGGERED':
      case 'HIGH':
        return AppColors.danger;
      default:
        return AppColors.muted;
    }
  }

  Color get _bg => _fg.withValues(alpha: 0.12);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(color: _fg, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}

/// Accepts [num], numeric [String] (Prisma Decimals), or null.
String money(dynamic value, {bool compact = false}) {
  final v = parseNumOr(value);
  if (compact && v.abs() >= 1000000) {
    return 'K ${(v / 1000000).toStringAsFixed(1)}M';
  }
  if (compact && v.abs() >= 1000) {
    return 'K ${(v / 1000).toStringAsFixed(v.abs() >= 10000 ? 0 : 1)}K';
  }
  return 'K ${NumberFormat('#,##0.##').format(v)}';
}

String formatDate(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    return DateFormat.yMMMd().format(DateTime.parse(iso).toLocal());
  } catch (_) {
    return iso;
  }
}

String formatRelative(String? iso) {
  if (iso == null) return 'Never';
  try {
    final d = DateTime.parse(iso).toLocal();
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    return DateFormat.yMMMd().format(d);
  } catch (_) {
    return iso;
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? AppColors.danger : AppColors.primaryDark,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// Shared dummy-action dialog for features not wired to a real integration yet.
Future<void> showDummyFlow(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'OK',
  VoidCallback? onConfirm,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        FilledButton(
          onPressed: () {
            Navigator.pop(ctx);
            onConfirm?.call();
          },
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

Future<bool> showDummyPaymentProgress(
  BuildContext context, {
  required String provider,
  required String phone,
  required String amountLabel,
}) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _DummyPaymentDialog(
          provider: provider,
          phone: phone,
          amountLabel: amountLabel,
        ),
      ) ??
      false;
}

class _DummyPaymentDialog extends StatefulWidget {
  const _DummyPaymentDialog({
    required this.provider,
    required this.phone,
    required this.amountLabel,
  });

  final String provider;
  final String phone;
  final String amountLabel;

  @override
  State<_DummyPaymentDialog> createState() => _DummyPaymentDialogState();
}

class _DummyPaymentDialogState extends State<_DummyPaymentDialog> {
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _step = 1);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    setState(() => _step = 2);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      'Sending USSD prompt to ${widget.phone}…',
      'Waiting for ${widget.provider} authorization…',
      'Payment of ${widget.amountLabel} confirmed!',
    ];
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Mobile Money (Demo)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_step < 2)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          else
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Icon(Icons.check_circle, color: AppColors.primary, size: 48),
            ),
          Text(labels[_step], textAlign: TextAlign.center),
          const SizedBox(height: 8),
          const Text(
            'This is a simulated gateway. No real money is moved.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
