import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/socket_service.dart';
import '../data/models/pending_ride_payment_model.dart';
import '../data/repositories/payment_repository.dart';

/// Unpaid fare of a previous ride (null = nothing pending). It has to be paid before the next booking.
final pendingRidePaymentProvider = StateNotifierProvider<PendingRidePaymentNotifier, PendingRidePaymentModel?>((ref) {
  return PendingRidePaymentNotifier(ref.watch(paymentRepositoryProvider), ref.watch(socketServiceProvider));
});

class PendingRidePaymentNotifier extends StateNotifier<PendingRidePaymentModel?> {
  final PaymentRepository _repository;
  late final StreamSubscription<Map<String, dynamic>> _subscription;

  PendingRidePaymentNotifier(this._repository, SocketService socketService) : super(null) {
    _subscription = socketService.ridePaymentUpdates.listen((_) => refresh());
  }

  /// [reset] forgets the last known value first (another user may have logged in on this phone)
  Future<void> refresh({bool reset = false}) async {
    if (reset) state = null;
    final response = await _repository.getPendingRidePayment();
    // On a network error keep what we know; the server checks again while booking
    if (mounted && response.isSuccess) state = response.data;
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
