import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/features/auth/data/repositories/auth_repository.dart';
import 'package:ridonova/features/auth/presentation/login_screen.dart';

import 'auth_token_refresh_and_otp_security_test.dart';

void main() {
  testWidgets('LoginScreen shows cooldown on Resend OTP and Lockout banner on block', (tester) async {
    final mockRepo = MockAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    // Initial state: phone field and Continue button visible
    expect(find.text('Get Started with Ridonova'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // Enter valid phone number
    final phoneField = find.byType(TextField);
    await tester.enterText(phoneField, '9899152923');
    await tester.pump();

    // Tap Continue -> Triggers sendOtp
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Now OTP input should be visible and cooldown should show
    expect(find.text('Enter OTP Code'), findsOneWidget);
    expect(find.byType(Pinput), findsOneWidget);
    expect(find.textContaining('Resend OTP in'), findsOneWidget);

    // Simulate incorrect OTP (attempt 1 -> 2 attempts left)
    mockRepo.nextVerifyOtpResponse = ApiResponse.failure(
      'Invalid OTP',
      statusCode: 400,
      errors: {'attemptsLeft': 2},
    );

    final verifyButton = find.text('Verify & Proceed');
    await tester.enterText(find.byType(Pinput), '111111');
    await tester.tap(verifyButton);
    await tester.pumpAndSettle();

    expect(find.text('Invalid OTP. 2 attempt(s) left.'), findsOneWidget);
    expect(find.text('2 attempts remaining before lockout'), findsOneWidget);

    // Simulate 3rd wrong attempt -> 10-min lockout
    mockRepo.nextVerifyOtpResponse = ApiResponse.failure(
      'Account locked',
      statusCode: 429,
      errors: {'blocked': true, 'attemptsLeft': 0, 'retryAfter': 600},
    );

    await tester.tap(verifyButton);
    await tester.pumpAndSettle();

    // Lockout alert banner should appear
    expect(find.text('Account Temporarily Locked'), findsOneWidget);
    expect(
      find.textContaining('Account temporarily blocked for 10 minutes due to 3 incorrect attempts.'),
      findsOneWidget,
    );

    // Verify & Proceed button and Pinput should now be disabled
    final pinputWidget = tester.widget<Pinput>(find.byType(Pinput));
    expect(pinputWidget.enabled, false);
    expect(pinputWidget.readOnly, true);
  });
}

