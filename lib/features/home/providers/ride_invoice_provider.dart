import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../data/models/ride_invoice_model.dart';
import '../data/repositories/ride_repository.dart';

/// FutureProvider to fetch native itemized tax invoice data for any completed ride
final rideInvoiceProvider = FutureProvider.family<RideInvoiceModel, String>((ref, rideId) async {
  final repo = ref.watch(rideRepositoryProvider);
  final response = await repo.getRideInvoice(rideId);

  if (response.isSuccess && response.data != null) {
    return response.data!;
  }

  if (response.statusCode == 400) {
    throw Exception('Invoice is only available once the trip is completed.');
  }

  throw Exception(response.message ?? 'Failed to load trip invoice.');
});

/// Utility class to handle printable invoice opening with external browser / PDF support
class RideInvoiceLauncher {
  static Future<void> launchPrintableInvoice(BuildContext context, String rideId) async {
    // The browser has no login header, so ask the API for a short-lived signed invoice URL
    final repo = ProviderScope.containerOf(context, listen: false).read(rideRepositoryProvider);
    final linkRes = await repo.getRideInvoiceLink(rideId);
    if (!linkRes.isSuccess || (linkRes.data ?? '').isEmpty) {
      if (context.mounted) {
        AppSnackBar.showError(context, title: 'Invoice Notice', message: linkRes.message ?? 'Invoice is not available yet.');
      }
      return;
    }
    final uri = Uri.parse(linkRes.data!);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(
          context,
          title: 'Invoice Notice',
          message: 'Unable to open invoice in browser. Please check your internet connection.',
        );
      }
    }
  }
}

