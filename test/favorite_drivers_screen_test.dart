import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/features/home/data/models/favorite_driver_model.dart';
import 'package:ridonova/features/home/presentation/favorite_drivers_screen.dart';
import 'package:ridonova/features/home/providers/favorite_drivers_provider.dart';

void main() {
  testWidgets(
    'FavoriteDriversScreen renders driver card without infinite-width crash, shows photo/rating/vehicleType, hides total rides',
    (tester) async {
      // 1x1 transparent PNG base64
      const tinyPngDataUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      final mockDriver = FavoriteDriverModel.fromJson({
        'id': 'fav-1',
        'favoriteId': 'fav-1',
        'driverId': 'drv-1',
        'fullName': 'Usama',
        'phone': '98991****23',
        'profilePhotoUrl': tinyPngDataUri,
        'rating': '4.86',
        'totalRides': 340,
        'vehicleType': 'Bike (App Legacy)',
        'vehicleModel': 'Honda Activa',
        'vehicleNumber': 'DL01AB1234',
        'isOnline': true,
        'isAvailable': true,
        'status': 'online',
        'statusText': 'Available Now',
        'canRequestDirectly': true,
      });

      final mockList = FavoriteDriversListResponse(
        total: 1,
        totalFavorites: 1,
        availableCount: 1,
        favorites: [mockDriver],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            favoriteDriversProvider.overrideWith((ref) async => mockList),
          ],
          child: MaterialApp(
            // Reproduce the app's full-width ElevatedButton theme that triggered infinite-width crash
            theme: ThemeData(
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
            ),
            home: const FavoriteDriversScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Card renders cleanly with driver name, live rating, and cleaned vehicle type
      expect(find.text('Usama'), findsOneWidget);
      expect(find.text('4.9'), findsOneWidget); // 4.85 rounded to 1 decimal
      expect(find.text('Bike'), findsOneWidget);
      expect(find.text('Honda Activa • DL01AB1234'), findsOneWidget);
      expect(find.text('Book Ride'), findsOneWidget);

      // Total rides count MUST NOT be shown
      expect(find.textContaining('340'), findsNothing);
      expect(find.textContaining('rides)'), findsNothing);

      // Avatar uses MemoryImage decoded from Base64 data URI (not NetworkImage)
      final avatar = tester.widget<CircleAvatar>(
        find.byWidgetPredicate((w) => w is CircleAvatar && w.radius == 28),
      );
      expect(avatar.backgroundImage, isA<MemoryImage>());
    },
  );
}
