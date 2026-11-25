import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/auth_models.dart';
import '../data/repositories/auth_repository.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final String? phoneNumber;
  final String countryCode;
  final int retryAfter;
  final UserModel? user;
  final String? successMessage;
  final String? errorMessage;
  final int resendCooldownSeconds;
  final int attemptsLeft;
  final bool isBlocked;
  final int blockedSecondsRemaining;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.phoneNumber,
    this.countryCode = '+91',
    this.retryAfter = 30,
    this.user,
    this.successMessage,
    this.errorMessage,
    this.resendCooldownSeconds = 0,
    this.attemptsLeft = 3,
    this.isBlocked = false,
    this.blockedSecondsRemaining = 0,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    String? phoneNumber,
    String? countryCode,
    int? retryAfter,
    UserModel? user,
    String? successMessage,
    String? errorMessage,
    bool clearSuccessMessage = false,
    bool clearErrorMessage = false,
    int? resendCooldownSeconds,
    int? attemptsLeft,
    bool? isBlocked,
    int? blockedSecondsRemaining,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      countryCode: countryCode ?? this.countryCode,
      retryAfter: retryAfter ?? this.retryAfter,
      user: user ?? this.user,
      successMessage: clearSuccessMessage ? null : (successMessage ?? this.successMessage),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      resendCooldownSeconds: resendCooldownSeconds ?? this.resendCooldownSeconds,
      attemptsLeft: attemptsLeft ?? this.attemptsLeft,
      isBlocked: isBlocked ?? this.isBlocked,
      blockedSecondsRemaining: blockedSecondsRemaining ?? this.blockedSecondsRemaining,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  Timer? _cooldownTimer;
  Timer? _lockoutTimer;

  AuthNotifier(this._authRepository) : super(const AuthState()) {
    checkAuthStatus();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _lockoutTimer?.cancel();
    super.dispose();
  }

  void _startCooldownTimer(int seconds) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      state = state.copyWith(resendCooldownSeconds: 0);
      return;
    }
    state = state.copyWith(resendCooldownSeconds: seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (state.resendCooldownSeconds <= 1) {
        timer.cancel();
        state = state.copyWith(resendCooldownSeconds: 0);
      } else {
        state = state.copyWith(resendCooldownSeconds: state.resendCooldownSeconds - 1);
      }
    });
  }

  void _startLockoutTimer(int seconds) {
    _lockoutTimer?.cancel();
    if (seconds <= 0) {
      state = state.copyWith(
        isBlocked: false,
        blockedSecondsRemaining: 0,
        attemptsLeft: 3,
      );
      return;
    }
    state = state.copyWith(
      isBlocked: true,
      blockedSecondsRemaining: seconds,
      attemptsLeft: 0,
    );
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (state.blockedSecondsRemaining <= 1) {
        timer.cancel();
        state = state.copyWith(
          isBlocked: false,
          blockedSecondsRemaining: 0,
          attemptsLeft: 3,
          clearErrorMessage: true,
        );
      } else {
        state = state.copyWith(
          blockedSecondsRemaining: state.blockedSecondsRemaining - 1,
        );
      }
    });
  }

  Map<String, dynamic>? _extractErrorsMap(dynamic errors) {
    if (errors == null) return null;
    if (errors is Map<String, dynamic>) return errors;
    if (errors is Map) return Map<String, dynamic>.from(errors);
    return null;
  }

  /// Check if rider user has an existing saved auth token locally on app launch (No network delay)
  Future<void> checkAuthStatus() async {
    final token = await _authRepository.getSavedToken();
    final isNewUser = await _authRepository.getSavedIsNewUser();
    if (token != null && token.isNotEmpty) {
      state = state.copyWith(
        isAuthenticated: true,
        user: UserModel(id: '', phone: '', isNewUser: isNewUser),
      );
    }
  }

  /// Fetch user profile from API in background (called on Home / Dashboard screen)
  Future<void> fetchUserProfile() async {
    final profileRes = await _authRepository.getUserProfile();
    if (profileRes.isSuccess && profileRes.data != null) {
      state = state.copyWith(user: profileRes.data);
    }
  }

  /// Request Rider OTP from backend API (`/api/auth/send-otp`)
  Future<bool> sendOtp(String phone, {String countryCode = '+91'}) async {
    if (state.isBlocked && state.blockedSecondsRemaining > 0) {
      state = state.copyWith(
        errorMessage: 'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.',
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final body = {'phone': phone, 'countryCode': countryCode, 'role': 'rider'};
    final response = await _authRepository.sendOtp(body);

    if (response.isSuccess) {
      final retryAfter = response.data?.retryAfter ?? 30;
      _startCooldownTimer(retryAfter);

      state = state.copyWith(
        isLoading: false,
        phoneNumber: phone,
        countryCode: countryCode,
        retryAfter: retryAfter,
        attemptsLeft: 3,
        isBlocked: false,
        blockedSecondsRemaining: 0,
        successMessage: response.data?.message ?? response.message,
      );
      return true;
    } else {
      final errors = _extractErrorsMap(response.errors);
      final isBlocked = errors?['blocked'] == true ||
          (response.statusCode == 429 && errors?['blocked'] == true);

      if (isBlocked) {
        final retryAfter = (errors?['retryAfter'] as num?)?.toInt() ?? 600;
        _startLockoutTimer(retryAfter);
        state = state.copyWith(
          isLoading: false,
          phoneNumber: phone,
          countryCode: countryCode,
          isBlocked: true,
          attemptsLeft: 0,
          blockedSecondsRemaining: retryAfter,
          errorMessage: 'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.',
        );
        return false;
      }

      if (response.statusCode == 429 || errors?['cooldown'] == true) {
        final retryAfter = (errors?['retryAfter'] as num?)?.toInt() ?? 30;
        _startCooldownTimer(retryAfter);
        state = state.copyWith(
          isLoading: false,
          phoneNumber: phone,
          countryCode: countryCode,
          errorMessage: response.message ?? 'Please wait ${retryAfter}s before requesting a new OTP.',
        );
        return false;
      }

      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Failed to send OTP',
      );
      return false;
    }
  }

  /// Resend Rider OTP (`/api/auth/resend-otp`)
  Future<bool> resendOtp() async {
    if (state.phoneNumber == null) return false;

    if (state.isBlocked && state.blockedSecondsRemaining > 0) {
      state = state.copyWith(
        errorMessage: 'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.',
      );
      return false;
    }

    if (state.resendCooldownSeconds > 0) {
      state = state.copyWith(
        errorMessage: 'Please wait ${state.resendCooldownSeconds}s before requesting a new OTP.',
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final body = {'phone': state.phoneNumber!, 'countryCode': state.countryCode};
    final response = await _authRepository.resendOtp(body);

    if (response.isSuccess) {
      final retryAfter = response.data?.retryAfter ?? 30;
      _startCooldownTimer(retryAfter);

      state = state.copyWith(
        isLoading: false,
        retryAfter: retryAfter,
        successMessage: response.data?.message ?? response.message,
      );
      return true;
    } else {
      final errors = _extractErrorsMap(response.errors);
      final isBlocked = errors?['blocked'] == true ||
          (response.statusCode == 429 && errors?['blocked'] == true);

      if (isBlocked) {
        final retryAfter = (errors?['retryAfter'] as num?)?.toInt() ?? 600;
        _startLockoutTimer(retryAfter);
        state = state.copyWith(
          isLoading: false,
          isBlocked: true,
          attemptsLeft: 0,
          blockedSecondsRemaining: retryAfter,
          errorMessage: 'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.',
        );
        return false;
      }

      if (response.statusCode == 429 || errors?['cooldown'] == true) {
        final retryAfter = (errors?['retryAfter'] as num?)?.toInt() ?? 30;
        _startCooldownTimer(retryAfter);
        state = state.copyWith(
          isLoading: false,
          errorMessage: response.message ?? 'Please wait ${retryAfter}s before resending OTP.',
        );
        return false;
      }

      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Failed to resend OTP',
      );
      return false;
    }
  }

  /// Verify Rider OTP with backend API (`/api/auth/verify-otp`)
  Future<bool> verifyOtp(String otp, {String? fcmToken}) async {
    if (state.phoneNumber == null) {
      state = state.copyWith(errorMessage: 'Phone number not found. Please resend OTP.');
      return false;
    }

    if (state.isBlocked && state.blockedSecondsRemaining > 0) {
      state = state.copyWith(
        errorMessage: 'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.',
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final platform = Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'mobile');

    final body = <String, dynamic>{
      'phone': state.phoneNumber!,
      'otp': otp,
      'role': 'rider',
      'deviceId': 'rider_device_${state.phoneNumber}',
      'deviceName': Platform.operatingSystem,
      'devicePlatform': platform,
    };
    if (fcmToken != null) {
      body['fcmToken'] = fcmToken;
    }

    final response = await _authRepository.verifyOtp(body);

    if (response.isSuccess) {
      _cooldownTimer?.cancel();
      _lockoutTimer?.cancel();
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: response.data?.user,
        attemptsLeft: 3,
        isBlocked: false,
        blockedSecondsRemaining: 0,
        resendCooldownSeconds: 0,
        successMessage: response.data?.message ?? response.message,
      );
      return true;
    } else {
      final errors = _extractErrorsMap(response.errors);
      final isBlocked = errors?['blocked'] == true ||
          response.statusCode == 429 ||
          (errors?['attemptsLeft'] != null && (errors!['attemptsLeft'] as num).toInt() == 0);

      if (isBlocked) {
        final retryAfter = (errors?['retryAfter'] as num?)?.toInt() ?? 600;
        _startLockoutTimer(retryAfter);
        const warning = 'Account temporarily blocked for 10 minutes due to 3 incorrect attempts.';
        state = state.copyWith(
          isLoading: false,
          isBlocked: true,
          attemptsLeft: 0,
          blockedSecondsRemaining: retryAfter,
          errorMessage: warning,
        );
        return false;
      }

      final attempts = (errors?['attemptsLeft'] as num?)?.toInt();
      if (attempts != null) {
        final warning = 'Invalid OTP. $attempts attempt(s) left.';
        state = state.copyWith(
          isLoading: false,
          attemptsLeft: attempts,
          errorMessage: warning,
        );
        return false;
      }

      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Invalid OTP code',
      );
      return false;
    }
  }

  /// Reset OTP state and timers (called when user edits phone number)
  void resetOtpState() {
    _cooldownTimer?.cancel();
    _lockoutTimer?.cancel();
    state = state.copyWith(
      resendCooldownSeconds: 0,
      attemptsLeft: 3,
      isBlocked: false,
      blockedSecondsRemaining: 0,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );
  }

  void clearErrorMessage() {
    state = state.copyWith(clearErrorMessage: true);
  }

  /// Update user profile details (`PUT /api/users/me`)
  Future<bool> updateProfile(Map<String, dynamic> body) async {
    state = state.copyWith(
      isLoading: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final response = await _authRepository.updateProfile(body);

    if (response.isSuccess && response.data != null) {
      final updatedUser = UserModel(
        id: response.data!.id,
        phone: response.data!.phone,
        fullName: response.data!.fullName,
        email: response.data!.email,
        role: response.data!.role,
        gender: response.data!.gender,
        dateOfBirth: response.data!.dateOfBirth,
        profilePhoto: response.data!.profilePhoto,
        isNewUser: false, // Mark profile setup as completed
        totalRides: response.data!.totalRides,
        averageRating: response.data!.averageRating,
        referralCode: response.data!.referralCode,
      );

      state = state.copyWith(isLoading: false, user: updatedUser, successMessage: 'Profile updated successfully!');
      return true;
    } else {
      state = state.copyWith(isLoading: false, errorMessage: response.message ?? 'Failed to update profile');
      return false;
    }
  }

  /// Logout rider user and clear credentials
  Future<void> logout() async {
    _cooldownTimer?.cancel();
    _lockoutTimer?.cancel();
    await _authRepository.logout();
    state = const AuthState();
  }

  /// Permanently delete account
  Future<bool> deleteAccount({String? reason}) async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    final response = await _authRepository.deleteAccount(reason: reason);
    if (response.isSuccess) {
      _cooldownTimer?.cancel();
      _lockoutTimer?.cancel();
      state = const AuthState();
      return true;
    } else {
      state = state.copyWith(isLoading: false, errorMessage: response.message ?? 'Failed to delete account');
      return false;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return AuthNotifier(authRepository);
});
