import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/core/network/dio_client.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/presentation/widgets/pending_ride_payment.dart';
import 'package:ridonova/features/home/presentation/widgets/trip_completion_payment_dialog.dart';
import 'package:ridonova/features/home/providers/payment_provider.dart';
import 'package:ridonova/features/home/providers/pending_ride_payment_provider.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

/// Server stand-in: one unpaid ride until it is paid from the wallet
class _Server extends ApiService {
  _Server({this.unpaid = true}) : super(Dio());
  bool unpaid;
  bool online = true;
  bool alreadyPaid = false;
  final double walletBalance = 500;
  final paths = <String>[];

  dynamic _reply(String path) {
    if (path.endsWith('/pending-payment')) {
      final p = unpaid ? {'rideId': 'r1', 'rideNumber': 'RDN-1', 'amount': 234, 'driverName': 'Usama'} : null;
      return {'hasPendingPayment': unpaid, 'pendingPayment': p};
    }
    if (path.endsWith('/rides/r1/payment')) {
      unpaid = false;
      return {'status': 'PAID', 'newBalance': walletBalance - 234, 'transactionId': 't1'};
    }
    return {'balance': walletBalance, 'transactions': []};
  }

  @override
  Future<ApiResponse<T>> request<T>({
    required String path,
    required ApiMethod method,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    T Function(dynamic json)? fromJson,
  }) async {
    paths.add(path);
    if (!online) return ApiResponse.failure('No internet connection.');
    if (path.contains('/rides/book') || path.endsWith('/rides')) {
      return ApiResponse.failure('Please pay ₹234 for your previous ride to book a new one.', statusCode: 409, errors: {'code': 'PREVIOUS_RIDE_UNPAID'});
    }
    if (path.contains('create-order') && alreadyPaid) {
      return ApiResponse.failure('This ride is already paid.', statusCode: 409, errors: {'code': 'RIDE_ALREADY_PAID'});
    }
    final json = {'success': true, 'data': _reply(path)};
    return ApiResponse.success(fromJson != null ? fromJson(json) : json as T, statusCode: 200);
  }
}

Future<ProviderContainer> _pump(WidgetTester tester, _Server server, Widget Function(BuildContext, WidgetRef) builder) async {
  tester.view.physicalSize = const Size(700, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [apiServiceProvider.overrideWithValue(server)]);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: Scaffold(body: Consumer(builder: (context, ref, _) => builder(context, ref)))),
    ),
  );
  return container;
}

Future<void> _pumpFor(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('the app tells the server that it can show a pending ride payment', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(dioProvider).options.headers['x-client-features'], contains('pending-ride-payment'));
  });

  testWidgets('pending payment: no cash option, wallet payment clears it and the reminder goes away', (tester) async {
    final server = _Server();
    final container = await _pump(tester, server, (_, __) => const PendingRidePaymentBanner());
    expect(find.textContaining('payment pending'), findsNothing);
    await container.read(pendingRidePaymentProvider.notifier).refresh();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Previous ride payment pending: ₹234'));
    await tester.pumpAndSettle();
    expect(find.text('Previous ride payment pending'), findsOneWidget);
    expect(find.textContaining('Captain Usama has not received the payment'), findsOneWidget);
    expect(find.text('Pay Cash to Captain'), findsNothing);
    expect(find.text('Already paid in cash? Contact support'), findsOneWidget);
    expect(find.text('Pay ₹234 via UPI / Razorpay'), findsOneWidget);

    await tester.tap(find.text('Ridonova Wallet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay ₹234 via Wallet'));
    await _pumpFor(tester, 5);
    expect(server.paths, contains('/api/rider/rides/r1/payment'));
    expect(container.read(pendingRidePaymentProvider), isNull);
    expect(find.textContaining('payment pending'), findsNothing);
  });

  testWidgets('Later closes it, the reminder stays; a network error does not hide it', (tester) async {
    final server = _Server();
    final container = await _pump(tester, server, (_, __) => const PendingRidePaymentBanner());
    await container.read(pendingRidePaymentProvider.notifier).refresh();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay now'));
    await tester.pumpAndSettle();
    server.online = false;
    await tester.tap(find.byTooltip('Later'));
    await tester.pumpAndSettle();
    expect(find.byType(TripCompletionPaymentDialog), findsNothing);
    expect(find.text('Previous ride payment pending: ₹234'), findsOneWidget);
  });

  testWidgets('ride already paid (app was closed after paying): online payment is not asked again', (tester) async {
    final server = _Server()..alreadyPaid = true;
    final container = await _pump(tester, server, (_, __) => const PendingRidePaymentBanner());
    await container.read(paymentProvider.notifier).initiateRazorpayPayment(amount: 234, rideId: 'r1');
    expect(container.read(paymentProvider).isSuccess, isTrue);
    expect(container.read(paymentProvider).errorMessage, isNull);
  });

  testWidgets('booking refused by the server loads the pending payment', (tester) async {
    final server = _Server();
    final container = await _pump(tester, server, (_, __) => const SizedBox());
    final ride = container.read(rideProvider.notifier);
    ride.setPickupLocation(const LatLng(20.29, 85.8), 'A');
    ride.setDropLocation(const LatLng(20.3, 85.9), 'B');
    expect(await ride.bookRide(), isFalse);
    expect(container.read(pendingRidePaymentProvider)?.amount, 234);
    expect(container.read(rideProvider).errorMessage, contains('₹234'));
    await tester.pumpAndSettle();
  });

  testWidgets('after a trip: cash stays available, back button keeps the fare screen open, one sheet at a time', (tester) async {
    final server = _Server(unpaid: false);
    bool? result;
    final rideModel = RideModel(
      rideId: 'r2', status: RideStatus.completed, pickupAddress: 'A', pickupLat: 0, pickupLng: 0,
      dropAddress: 'B', dropLat: 0, dropLng: 0, rideType: RideType.bike, fare: 100,
    );
    await _pump(tester, server, (context, _) => TextButton(
      onPressed: () async => result = await TripCompletionPaymentDialog.show(context, rideModel),
      child: const Text('open'),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Trip Completed! 🎉'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TripCompletionPaymentDialog), findsOneWidget);
    expect(await TripCompletionPaymentDialog.show(tester.element(find.text('open')), rideModel), isNull);

    await tester.tap(find.text('Pay Cash to Captain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay Cash (₹100) & Rate Captain'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.byType(TripCompletionPaymentDialog), findsNothing);
  });
}
