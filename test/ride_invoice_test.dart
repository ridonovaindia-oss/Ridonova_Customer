import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/features/home/data/models/ride_invoice_model.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/tabs/my_rides_tab.dart';
import 'package:ridonova/features/home/presentation/widgets/ride_invoice_bottom_sheet.dart';
import 'package:ridonova/features/home/presentation/widgets/trip_completion_payment_dialog.dart';
import 'package:ridonova/features/home/providers/ride_invoice_provider.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

class MockApiService implements ApiService {
  ApiResponse<dynamic>? nextResponse;

  @override
  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic)? fromJson,
  }) async {
    final resp = nextResponse!;
    if (resp.isSuccess) {
      final parsed = fromJson != null ? fromJson(resp.data) : resp.data as T;
      return ApiResponse.success(parsed, statusCode: resp.statusCode);
    } else {
      return ApiResponse.failure(resp.message ?? 'Error', statusCode: resp.statusCode);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('RideInvoiceModel Tests', () {
    test('parses full backend JSON accurately', () {
      final json = {
        'invoiceNumber': 'INV-2026-89412',
        'invoiceDate': '14 Nov 2026, 10:30 PM',
        'trip': {
          'pickupAddress': 'Connaught Place, New Delhi',
          'dropAddress': 'Indira Gandhi International Airport, Terminal 3',
          'distanceKm': 18.5,
          'durationMins': 35,
          'vehicleType': 'cab',
        },
        'lines': [
          {'label': 'Base Fare', 'amount': 80.0, 'isDiscount': false},
          {'label': 'Distance Fare (18.5 km)', 'amount': 250.0, 'isDiscount': false},
          {'label': 'Time Fare (35 mins)', 'amount': 50.0, 'isDiscount': false},
          {'label': 'Promo Discount (WELCOME50)', 'amount': 50.0, 'isDiscount': true},
        ],
        'subtotal': 330.0,
        'gst': {
          'cgstRate': 2.5,
          'cgstAmount': 8.25,
          'sgstRate': 2.5,
          'sgstAmount': 8.25,
          'totalGst': 16.5,
        },
        'tip': 20.0,
        'grandTotal': 366.5,
        'payment': {
          'method': 'UPI / Razorpay',
          'status': 'PAID',
          'transactionId': 'pay_test_9921',
        },
        'driver': {
          'name': 'Rajesh Sharma',
          'vehiclePlate': 'DL 1Z AB 1234',
        },
        'company': {
          'name': 'Ridonova Mobility Private Limited',
          'gstin': '07AAAAA0000A1Z5',
          'address': 'New Delhi, India',
        },
      };

      final invoice = RideInvoiceModel.fromJson(json, fallbackRideId: 'ride_123');

      expect(invoice.rideId, 'ride_123');
      expect(invoice.invoiceNumber, 'INV-2026-89412');
      expect(invoice.invoiceDate, '14 Nov 2026, 10:30 PM');
      expect(invoice.trip.pickupAddress, 'Connaught Place, New Delhi');
      expect(invoice.trip.dropAddress, 'Indira Gandhi International Airport, Terminal 3');
      expect(invoice.trip.distanceKm, 18.5);
      expect(invoice.trip.durationMins, 35);
      expect(invoice.trip.vehicleType, 'cab');

      expect(invoice.lines.length, 4);
      expect(invoice.lines[0].label, 'Base Fare');
      expect(invoice.lines[0].amount, 80.0);
      expect(invoice.lines[3].isDiscount, true);
      expect(invoice.lines[3].amount, 50.0);

      expect(invoice.subtotal, 330.0);
      expect(invoice.gst.cgstRate, 2.5);
      expect(invoice.gst.cgstAmount, 8.25);
      expect(invoice.gst.sgstRate, 2.5);
      expect(invoice.gst.sgstAmount, 8.25);
      expect(invoice.gst.totalGst, 16.5);

      expect(invoice.tip, 20.0);
      expect(invoice.grandTotal, 366.5);
      expect(invoice.payment.method, 'UPI / Razorpay');
      expect(invoice.payment.status, 'PAID');
      expect(invoice.payment.transactionId, 'pay_test_9921');

      expect(invoice.driver.name, 'Rajesh Sharma');
      expect(invoice.driver.vehiclePlate, 'DL 1Z AB 1234');
      expect(invoice.company.name, 'Ridonova Mobility Private Limited');
      expect(invoice.company.gstin, '07AAAAA0000A1Z5');
    });

    test('generates fallbacks and derived values gracefully when backend fields are sparse', () {
      final json = <String, dynamic>{
        'fare': 150.0,
      };

      final invoice = RideInvoiceModel.fromJson(json, fallbackRideId: 'ride_abc_999');

      expect(invoice.rideId, 'ride_abc_999');
      expect(invoice.invoiceNumber, contains('INV-'));
      expect(invoice.lines.isNotEmpty, true);
      expect(invoice.payment.status, 'PAID');
      expect(invoice.company.gstin, isNotEmpty);
      expect(invoice.grandTotal, 150.0);
      expect(invoice.subtotal, closeTo(142.85, 0.1));
      expect(invoice.gst.totalGst, closeTo(7.14, 0.1));
    });

    test('toJson produces expected structure', () {
      final invoice = RideInvoiceModel(
        rideId: 'ride_xyz',
        invoiceNumber: 'INV-TEST-001',
        invoiceDate: '10 Nov 2026',
        trip: const InvoiceTripDetails(pickupAddress: 'Point A', dropAddress: 'Point B'),
        lines: const [InvoiceLineItem(label: 'Ride Fare', amount: 100.0)],
        subtotal: 95.24,
        gst: const InvoiceGstDetails(cgstAmount: 2.38, sgstAmount: 2.38, totalGst: 4.76),
        tip: 0.0,
        grandTotal: 100.0,
        payment: const InvoicePaymentDetails(method: 'Cash', status: 'PAID'),
        driver: const InvoiceDriverDetails(name: 'Captain A'),
        company: const InvoiceCompanyDetails(name: 'Ridonova', gstin: '07TEST'),
      );

      final map = invoice.toJson();
      expect(map['invoiceNumber'], 'INV-TEST-001');
      expect(map['grandTotal'], 100.0);
      expect(map['lines'], isA<List>());
      expect((map['lines'] as List).length, 1);
    });
  });

  group('RideRepository.getRideInvoice Integration Tests', () {
    test('calls riderInvoice API and parses successful invoice response', () async {
      final mockApi = MockApiService();
      final repo = RideRepositoryImpl(apiService: mockApi);

      mockApi.nextResponse = ApiResponse.success({
        'invoiceNumber': 'INV-2026-12345',
        'invoiceDate': '14 Nov 2026',
        'subtotal': 190.48,
        'gst': {'cgstAmount': 4.76, 'sgstAmount': 4.76, 'totalGst': 9.52},
        'grandTotal': 200.0,
        'payment': {'method': 'Wallet', 'status': 'PAID'},
      }, statusCode: 200);

      final response = await repo.getRideInvoice('ride_test_id');

      expect(response.isSuccess, true);
      expect(response.data?.invoiceNumber, 'INV-2026-12345');
      expect(response.data?.grandTotal, 200.0);
      expect(response.data?.payment.method, 'Wallet');
    });

    test('returns failure when ride is not completed (HTTP 400)', () async {
      final mockApi = MockApiService();
      final repo = RideRepositoryImpl(apiService: mockApi);

      mockApi.nextResponse = ApiResponse.failure(
        'Invoice is only available once the trip is completed.',
        statusCode: 400,
      );

      final response = await repo.getRideInvoice('active_ride_id');

      expect(response.isSuccess, false);
      expect(response.statusCode, 400);
      expect(response.message, contains('only available once the trip is completed'));
    });
  });

  group('RideInvoiceBottomSheet Widget Tests', () {
    testWidgets('renders itemized tax invoice correctly on data loaded', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockInvoice = RideInvoiceModel(
        rideId: 'ride_101',
        invoiceNumber: 'INV-2026-99001',
        invoiceDate: '14 Nov 2026, 09:15 PM',
        trip: const InvoiceTripDetails(
          pickupAddress: 'Sector 62, Noida',
          dropAddress: 'Cyber City, Gurugram',
          distanceKm: 42.0,
          durationMins: 60,
          vehicleType: 'cab',
        ),
        lines: const [
          InvoiceLineItem(label: 'Base Fare', amount: 100.0),
          InvoiceLineItem(label: 'Distance Fare (42 km)', amount: 600.0),
          InvoiceLineItem(label: 'Discount', amount: 50.0, isDiscount: true),
        ],
        subtotal: 650.0,
        gst: const InvoiceGstDetails(
          cgstRate: 2.5,
          cgstAmount: 16.25,
          sgstRate: 2.5,
          sgstAmount: 16.25,
          totalGst: 32.5,
        ),
        tip: 50.0,
        grandTotal: 732.5,
        payment: const InvoicePaymentDetails(
          method: 'Ridonova Wallet',
          status: 'PAID',
        ),
        driver: const InvoiceDriverDetails(
          name: 'Sunil Kumar',
          vehiclePlate: 'UP 16 CD 4567',
        ),
        company: const InvoiceCompanyDetails(
          name: 'Ridonova Mobility Private Limited',
          gstin: '07AAAAA0000A1Z5',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideInvoiceProvider('ride_101').overrideWith((ref) => Future.value(mockInvoice)),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: RideInvoiceBottomSheet(rideId: 'ride_101'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header assertions
      expect(find.text('Trip Tax Invoice'), findsOneWidget);
      expect(find.text('INV-2026-99001'), findsOneWidget);
      expect(find.text('PAID'), findsOneWidget);
      expect(find.textContaining('UP 16 CD 4567'), findsOneWidget);

      // Route assertions
      expect(find.text('Sector 62, Noida'), findsOneWidget);
      expect(find.text('Cyber City, Gurugram'), findsOneWidget);
      expect(find.text('42.0 km'), findsOneWidget);

      // Lines assertions
      expect(find.text('Base Fare'), findsOneWidget);
      expect(find.text('Distance Fare (42 km)'), findsOneWidget);
      expect(find.text('Discount'), findsOneWidget);
      expect(find.text('-₹50.00'), findsOneWidget);

      // Tax & Total assertions
      expect(find.text('CGST (2.5%)'), findsOneWidget);
      expect(find.text('₹16.25'), findsNWidgets(2)); // CGST and SGST amounts
      expect(find.text('Captain Tip'), findsOneWidget);
      expect(find.text('₹732.50'), findsOneWidget);
      expect(find.text('Paid via Ridonova Wallet'), findsOneWidget);

      // Action button
      expect(find.text('Download / Print Official PDF'), findsOneWidget);
    });

    testWidgets('shows descriptive error when trip is not completed', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideInvoiceProvider('in_progress_ride').overrideWith(
              (ref) => Future.error(Exception('Invoice is only available once the trip is completed.')),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: RideInvoiceBottomSheet(rideId: 'in_progress_ride'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Invoice Not Available'), findsOneWidget);
      expect(find.text('Invoice is only available once the trip is completed.'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });

    testWidgets('TripCompletionPaymentDialog displays View Trip Receipt link', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockRide = RideModel(
        rideId: 'ride_comp_1',
        status: RideStatus.completed,
        pickupAddress: 'Origin',
        pickupLat: 28.6,
        pickupLng: 77.2,
        dropAddress: 'Destination',
        dropLat: 28.7,
        dropLng: 77.3,
        rideType: RideType.cab,
        fare: 250.0,
        captain: CaptainModel(
          id: 'cap_1',
          name: 'Vikram Singh',
          phone: '9876543210',
          rating: 4.9,
          vehicleNumber: 'DL 1Z AB 1234',
          vehicleModel: 'Swift Dzire',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: TripCompletionPaymentDialog(ride: mockRide),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('View Trip Receipt & Tax Invoice'), findsOneWidget);
      expect(find.text('Total Ride Fare'), findsOneWidget);
      expect(find.text('₹250'), findsOneWidget);
    });

    testWidgets('MyRidesTab shows Receipt button on completed ride and opens options bottom sheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final historyResponse = RideHistoryResponse(
        rides: [
          RideHistoryItemModel(
            id: 'ride_hist_1',
            tripId: 'TRIP-9988',
            vehicleType: 'cab',
            pickupAddress: 'Connaught Place',
            dropAddress: 'Hauz Khas',
            distance: 12.0,
            duration: '25 mins',
            paymentMethod: 'WALLET',
            fare: 320.0,
            driverName: 'Vikram Singh',
            driverPhone: '9876543210',
            vehicleNumber: 'DL 1Z AB 1234',
            rating: 4.8,
            status: 'completed',
            createdAt: '2026-11-14T20:00:00.000Z',
          ),
        ],
        totalRides: 1,
        currentPage: 1,
        totalPages: 1,
        limit: 10,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideHistoryProvider('complete').overrideWith(
              (ref) => Future.value(historyResponse),
            ),
            rideHistoryProvider('cancel').overrideWith(
              (ref) => Future.value(RideHistoryResponse(
                rides: [],
                totalRides: 0,
                currentPage: 1,
                totalPages: 0,
                limit: 10,
              )),
            ),
          ],
          child: const MaterialApp(
            home: MyRidesTab(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify ride card is displayed
      expect(find.text('₹320'), findsOneWidget);
      expect(find.text('Receipt'), findsOneWidget);

      // Tap Receipt button
      await tester.tap(find.text('Receipt'));
      await tester.pumpAndSettle();

      // Verify bottom sheet options appear
      expect(find.text('Trip Invoice & Receipt'), findsOneWidget);
      expect(find.text('View Breakdown'), findsOneWidget);
      expect(find.text('Download / Print PDF'), findsOneWidget);
    });
  });
}
