import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/services/location_service.dart';
import 'package:ridonova/core/theme/app_theme.dart';
import 'package:ridonova/features/home/data/models/emergency_contact_model.dart';
import 'package:ridonova/features/home/data/repositories/emergency_repository.dart';
import 'package:ridonova/features/home/presentation/safety_toolkit_screen.dart';

import 'emergency_contacts_and_sos_test.dart';

void main() {
  testWidgets('SafetyToolkitScreen displays contacts count, call buttons, and contacts list', (tester) async {
    final mockRepo = MockEmergencyRepository();
    mockRepo.storedContacts = [
      const EmergencyContactModel(
        id: '1',
        name: 'Father',
        phone: '9876543210',
        formattedPhone: '+91 98765 43210',
        relation: 'Parent',
        shareRideAutomatically: true,
      ),
      const EmergencyContactModel(
        id: '2',
        name: 'Mother',
        phone: '9876543211',
        formattedPhone: '+91 98765 43211',
        relation: 'Parent',
        shareRideAutomatically: false,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          emergencyRepositoryProvider.overrideWithValue(mockRepo),
          locationServiceProvider.overrideWithValue(MockLocationService()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SafetyToolkitScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Title & Hero Banner
    expect(find.text('Safety Toolkit & SOS'), findsOneWidget);
    expect(find.text('Your Safety is Our Top Priority'), findsOneWidget);

    // Verify Police & Helpline buttons
    expect(find.text('Police (112)'), findsOneWidget);
    expect(find.text('Safety Helpline'), findsOneWidget);

    // Verify Contacts Counter
    expect(find.text('2 / 5 Contacts Added'), findsOneWidget);
    expect(find.text('Add Contact'), findsOneWidget);

    // Verify Contact tiles rendered
    expect(find.text('Father'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('Auto-shares ride tracking'), findsOneWidget);

    expect(find.text('Mother'), findsOneWidget);
    expect(find.text('+91 98765 43211'), findsOneWidget);

    // Test Opening Add Contact Bottom Sheet
    await tester.tap(find.text('Add Contact'));
    await tester.pumpAndSettle();

    // BottomSheet title and submit button both say 'Add Emergency Contact'
    expect(find.text('Add Emergency Contact'), findsNWidgets(2));
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Mobile Number (10 digits)'), findsOneWidget);
    expect(find.text('Relationship'), findsOneWidget);
    expect(find.text('Auto-Share Ride Live Tracking'), findsOneWidget);
  });
}
