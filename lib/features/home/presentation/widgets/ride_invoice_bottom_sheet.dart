import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/ride_invoice_model.dart';
import '../../providers/ride_invoice_provider.dart';

class RideInvoiceBottomSheet extends ConsumerWidget {
  final String rideId;

  const RideInvoiceBottomSheet({super.key, required this.rideId});

  static Future<void> show(BuildContext context, {required String rideId}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RideInvoiceBottomSheet(rideId: rideId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(rideInvoiceProvider(rideId));

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const Gap(12),
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Gap(8),

          // Modal Title Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 24),
                    Gap(10),
                    Text(
                      'Trip Tax Invoice',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Body Content
          Flexible(
            child: invoiceAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40.0),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.primary),
                      Gap(16),
                      Text(
                        'Generating tax invoice...',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.receipt_outlined, color: Colors.red.shade600, size: 36),
                    ),
                    const Gap(16),
                    const Text(
                      'Invoice Not Available',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                    ),
                    const Gap(8),
                    Text(
                      err.toString().replaceAll('Exception: ', ''),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                    ),
                    const Gap(20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Try Again', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () => ref.invalidate(rideInvoiceProvider(rideId)),
                    ),
                  ],
                ),
              ),
              data: (invoice) => _InvoiceDetailsView(invoice: invoice),
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceDetailsView extends StatelessWidget {
  final RideInvoiceModel invoice;

  const _InvoiceDetailsView({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        // 1. Invoice Header: Number, Date, Paid Badge
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice.invoiceNumber,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          fontFamily: 'monospace',
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (invoice.invoiceDate.isNotEmpty) ...[
                        const Gap(2),
                        Text(
                          invoice.invoiceDate,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF16A34A)),
                        Gap(4),
                        Text(
                          'PAID',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF15803D),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Gap(10),
              Divider(height: 1, color: Colors.grey.shade300),
              const Gap(8),
              Row(
                children: [
                  const Icon(Icons.business_outlined, size: 14, color: AppColors.textSecondary),
                  const Gap(6),
                  Expanded(
                    child: Text(
                      '${invoice.company.name} • GSTIN: ${invoice.company.gstin}',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Gap(16),

        // 2. Trip Route & Captain Section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      invoice.trip.vehicleType.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.person_pin, size: 15, color: AppColors.textSecondary),
                      const Gap(4),
                      Text(
                        '${invoice.driver.name} ${invoice.driver.vehiclePlate.isNotEmpty ? "(${invoice.driver.vehiclePlate})" : ""}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Gap(14),

              // Addresses
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      const Icon(Icons.circle, size: 10, color: Color(0xFF16A34A)),
                      Container(width: 2, height: 26, color: Colors.grey.shade300),
                      const Icon(Icons.location_on, size: 14, color: AppColors.error),
                    ],
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoice.trip.pickupAddress.isNotEmpty ? invoice.trip.pickupAddress : 'Pickup Point',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Gap(16),
                        Text(
                          invoice.trip.dropAddress.isNotEmpty ? invoice.trip.dropAddress : 'Destination',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (invoice.trip.distanceKm > 0 || invoice.trip.durationMins > 0) ...[
                const Gap(12),
                Row(
                  children: [
                    if (invoice.trip.distanceKm > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${invoice.trip.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                        ),
                      ),
                      const Gap(8),
                    ],
                    if (invoice.trip.durationMins > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${invoice.trip.durationMins} mins',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const Gap(16),

        // 3. Itemized Fare Breakdown
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Itemized Fare Breakdown',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const Gap(12),

              // Lines
              for (final line in invoice.lines) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      line.label,
                      style: TextStyle(
                        fontSize: 13,
                        color: line.isDiscount ? const Color(0xFF16A34A) : AppColors.textSecondary,
                        fontWeight: line.isDiscount ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    Text(
                      '${line.isDiscount ? "-" : ""}₹${line.amount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: line.isDiscount ? const Color(0xFF16A34A) : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const Gap(8),
              ],

              Divider(height: 1, color: Colors.grey.shade200),
              const Gap(8),

              // Subtotal
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Net Subtotal', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  Text(
                    '₹${invoice.subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
              const Gap(8),

              // Taxes (0% Exempt for Auto rides)
              if (invoice.gst.totalGst > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('CGST (${invoice.gst.cgstRate}%)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text('₹${invoice.gst.cgstAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
                const Gap(4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('SGST (${invoice.gst.sgstRate}%)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text('₹${invoice.gst.sgstAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ] else
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('GST (0% — Exempt)', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text('₹0.00', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),

              if (invoice.tip > 0) ...[
                const Gap(8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Captain Tip', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    Text(
                      '₹${invoice.tip.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ],
                ),
              ],

              const Gap(12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TOTAL FARE PAID',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                        ),
                        Text(
                          'Paid via ${invoice.payment.method}',
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF16A34A), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Text(
                      '₹${invoice.grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Gap(20),

        // 4. Download / Print PDF Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: Size.zero,
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.print_outlined, size: 20),
            label: const Text(
              'Download / Print Official PDF',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.3),
            ),
            onPressed: () => RideInvoiceLauncher.launchPrintableInvoice(context, invoice.rideId),
          ),
        ),
        const Gap(10),
        const Center(
          child: Text(
            'Digitally generated tax invoice • Valid under Indian GST Laws',
            style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
