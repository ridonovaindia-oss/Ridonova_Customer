import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/features/home/data/models/promo_model.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/promo_offers_screen.dart';

/// Stand-in for the server: returns whatever offers exist at the moment of the call.
class _FakeRideRepository implements RideRepository {
  List<String> codes = [];
  int calls = 0;

  @override
  Future<ApiResponse<PromoCatalogResponse>> getPromosCatalog({double? fare, String? vehicleType}) async {
    calls++;
    return ApiResponse(
      isSuccess: true,
      data: PromoCatalogResponse.fromJson({
        'data': {
          'promos': [
            for (final code in codes) {'id': code, 'code': code, 'title': 'Offer', 'isApplicable': true},
          ],
        },
      }),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('a refund coupon issued while the app is open shows the next time offers are opened', (tester) async {
    final repo = _FakeRideRepository()..codes = ['RIDEIT2'];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [rideRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => PromoOffersScreen.show(context, currentFare: 150, vehicleType: 'bike'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('RIDEIT2'), findsOneWidget);
    expect(find.text('RFNDPB67A9'), findsNothing);
    expect(repo.calls, 1);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Admin issues the coupon; the rider opens the same offers sheet again (same fare and vehicle)
    repo.codes = ['RFNDPB67A9', 'RIDEIT2'];
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('RFNDPB67A9'), findsOneWidget);
    expect(repo.calls, 2);
  });
}
