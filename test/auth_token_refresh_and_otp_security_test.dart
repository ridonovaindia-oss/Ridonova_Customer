import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/constants/api_endpoints.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/features/auth/data/models/auth_models.dart';
import 'package:ridonova/features/auth/data/repositories/auth_repository.dart';
import 'package:ridonova/features/auth/providers/auth_provider.dart';

class MockAuthRepository implements AuthRepository {
  ApiResponse<LoginResponse>? nextSendOtpResponse;
  ApiResponse<LoginResponse>? nextResendOtpResponse;
  ApiResponse<VerifyOtpResponse>? nextVerifyOtpResponse;
  String? savedToken;
  bool isNewUser = false;

  @override
  Future<ApiResponse<LoginResponse>> sendOtp(Map<String, dynamic> body) async {
    return nextSendOtpResponse ??
        ApiResponse.success(
          LoginResponse(success: true, message: 'OTP Sent', retryAfter: 30),
          statusCode: 200,
        );
  }

  @override
  Future<ApiResponse<LoginResponse>> resendOtp(Map<String, dynamic> body) async {
    return nextResendOtpResponse ??
        ApiResponse.success(
          LoginResponse(success: true, message: 'OTP Resent', retryAfter: 30),
          statusCode: 200,
        );
  }

  @override
  Future<ApiResponse<VerifyOtpResponse>> verifyOtp(Map<String, dynamic> body) async {
    return nextVerifyOtpResponse ??
        ApiResponse.success(
          VerifyOtpResponse(
            success: true,
            message: 'Success',
            token: 'jwt_mock_token',
            user: UserModel(id: 'usr_1', phone: '9899152923', isNewUser: false),
          ),
          statusCode: 200,
        );
  }

  @override
  Future<ApiResponse<UserModel>> getUserProfile() async {
    return ApiResponse.success(
      UserModel(id: 'usr_1', phone: '9899152923'),
      statusCode: 200,
    );
  }

  @override
  Future<ApiResponse<UserModel>> updateProfile(Map<String, dynamic> body) async {
    return ApiResponse.success(
      UserModel(id: 'usr_1', phone: '9899152923', fullName: body['full_name']),
      statusCode: 200,
    );
  }

  @override
  Future<ApiResponse<FcmTokenResponse>> updateFcmToken(String fcmToken) async {
    return ApiResponse.success(
      FcmTokenResponse(success: true, message: 'Updated'),
      statusCode: 200,
    );
  }

  @override
  Future<ApiResponse<bool>> deleteAccount({String? reason}) async {
    savedToken = null;
    isNewUser = false;
    return ApiResponse.success(true, statusCode: 200);
  }

  @override
  Future<void> logout() async {
    savedToken = null;
    isNewUser = false;
  }

  @override
  Future<String?> getSavedToken() async => savedToken;

  @override
  Future<void> saveToken(String token) async => savedToken = token;

  @override
  Future<bool> getSavedIsNewUser() async => isNewUser;

  @override
  Future<void> saveIsNewUser(bool val) async => isNewUser = val;
}

void main() {
  group('API Endpoints & ApiResponse', () {
    test('ApiEndpoints includes refreshToken', () {
      expect(ApiEndpoints.refreshToken, '/api/auth/refresh-token');
    });

    test('ApiResponse supports errors payload', () {
      final res = ApiResponse.failure(
        'Too Many Requests',
        statusCode: 429,
        errors: {'blocked': true, 'retryAfter': 600, 'attemptsLeft': 0},
      );
      expect(res.isSuccess, false);
      expect(res.statusCode, 429);
      expect(res.errors, isA<Map>());
      expect(res.errors['blocked'], true);
      expect(res.errors['attemptsLeft'], 0);
      expect(res.errors['retryAfter'], 600);
    });
  });

  group('Auth Models with Cooldown & Lockout Parsing', () {
    test('LoginResponse correctly parses retryAfter from errors and data', () {
      final jsonWithErrors = {
        'success': false,
        'message': 'Rate limited',
        'errors': {'retryAfter': 25, 'cooldown': true},
      };
      final parsed = LoginResponse.fromJson(jsonWithErrors);
      expect(parsed.retryAfter, 25);
      expect(parsed.errors, isNotNull);
    });

    test('VerifyOtpResponse correctly parses errors map', () {
      final jsonFail = {
        'success': false,
        'message': 'Invalid OTP',
        'errors': {'attemptsLeft': 2},
      };
      final parsed = VerifyOtpResponse.fromJson(jsonFail);
      expect(parsed.success, false);
      expect(parsed.errors['attemptsLeft'], 2);
    });
  });

  group('AuthNotifier OTP Cooldown & Lockout Flow', () {
    late MockAuthRepository mockRepo;
    late AuthNotifier authNotifier;

    setUp(() {
      mockRepo = MockAuthRepository();
      authNotifier = AuthNotifier(mockRepo);
    });

    tearDown(() {
      authNotifier.dispose();
    });

    test('Initial AuthState default values', () {
      expect(authNotifier.state.resendCooldownSeconds, 0);
      expect(authNotifier.state.attemptsLeft, 3);
      expect(authNotifier.state.isBlocked, false);
      expect(authNotifier.state.blockedSecondsRemaining, 0);
    });

    test('sendOtp success starts 30s resend cooldown timer', () async {
      mockRepo.nextSendOtpResponse = ApiResponse.success(
        LoginResponse(success: true, message: 'OTP sent', retryAfter: 30),
        statusCode: 200,
      );

      final success = await authNotifier.sendOtp('9899152923');
      expect(success, true);
      expect(authNotifier.state.phoneNumber, '9899152923');
      expect(authNotifier.state.resendCooldownSeconds, 30);
      expect(authNotifier.state.attemptsLeft, 3);
      expect(authNotifier.state.isBlocked, false);
    });

    test('sendOtp returns 429 cooldown starts cooldown timer with retryAfter', () async {
      mockRepo.nextSendOtpResponse = ApiResponse.failure(
        'Please wait before requesting a new OTP',
        statusCode: 429,
        errors: {'retryAfter': 18, 'cooldown': true},
      );

      final success = await authNotifier.sendOtp('9899152923');
      expect(success, false);
      expect(authNotifier.state.resendCooldownSeconds, 18);
    });

    test('verifyOtp incorrect attempt updates attemptsLeft and warning message', () async {
      authNotifier.state = authNotifier.state.copyWith(phoneNumber: '9899152923');

      mockRepo.nextVerifyOtpResponse = ApiResponse.failure(
        'Invalid OTP',
        statusCode: 400,
        errors: {'attemptsLeft': 2},
      );

      final success = await authNotifier.verifyOtp('000000');
      expect(success, false);
      expect(authNotifier.state.attemptsLeft, 2);
      expect(authNotifier.state.isBlocked, false);
      expect(authNotifier.state.errorMessage, 'Invalid OTP. 2 attempt(s) left.');
    });

    test('verifyOtp 3rd incorrect attempt triggers 10-minute (600s) lockout', () async {
      authNotifier.state = authNotifier.state.copyWith(phoneNumber: '9899152923');

      mockRepo.nextVerifyOtpResponse = ApiResponse.failure(
        'Too many attempts',
        statusCode: 429,
        errors: {'blocked': true, 'attemptsLeft': 0, 'retryAfter': 600},
      );

      final success = await authNotifier.verifyOtp('000000');
      expect(success, false);
      expect(authNotifier.state.isBlocked, true);
      expect(authNotifier.state.attemptsLeft, 0);
      expect(authNotifier.state.blockedSecondsRemaining, 600);
      expect(
        authNotifier.state.errorMessage,
        'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.',
      );

      // Verify that while blocked, subsequent OTP verification attempts are immediately blocked
      final blockedAttempt = await authNotifier.verifyOtp('123456');
      expect(blockedAttempt, false);
      expect(authNotifier.state.isBlocked, true);
    });

    test('resetOtpState clears lockout and resets attemptsLeft to 3', () {
      authNotifier.state = authNotifier.state.copyWith(
        isBlocked: true,
        blockedSecondsRemaining: 400,
        attemptsLeft: 0,
        resendCooldownSeconds: 15,
      );

      authNotifier.resetOtpState();

      expect(authNotifier.state.isBlocked, false);
      expect(authNotifier.state.blockedSecondsRemaining, 0);
      expect(authNotifier.state.attemptsLeft, 3);
      expect(authNotifier.state.resendCooldownSeconds, 0);
    });

    test('verifyOtp success clears timers and resets attempts', () async {
      authNotifier.state = authNotifier.state.copyWith(
        phoneNumber: '9899152923',
        resendCooldownSeconds: 20,
        attemptsLeft: 2,
      );

      mockRepo.nextVerifyOtpResponse = ApiResponse.success(
        VerifyOtpResponse(
          success: true,
          message: 'Login successful',
          token: 'valid_jwt_token',
          user: UserModel(id: 'usr_1', phone: '9899152923'),
        ),
        statusCode: 200,
      );

      final success = await authNotifier.verifyOtp('123456');
      expect(success, true);
      expect(authNotifier.state.isAuthenticated, true);
      expect(authNotifier.state.attemptsLeft, 3);
      expect(authNotifier.state.resendCooldownSeconds, 0);
      expect(authNotifier.state.isBlocked, false);
    });
  });
}

