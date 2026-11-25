import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/location_service.dart';
import '../data/models/emergency_contact_model.dart';
import '../data/repositories/emergency_repository.dart';

class EmergencyState {
  final List<EmergencyContactModel> contacts;
  final int total;
  final int maxAllowed;
  final bool isLoading;
  final bool isSubmitting;
  final bool isTriggeringSos;
  final SosAlertResponseModel? activeSosAlert;
  final String? errorMessage;
  final String? successMessage;

  const EmergencyState({
    this.contacts = const [],
    this.total = 0,
    this.maxAllowed = 5,
    this.isLoading = false,
    this.isSubmitting = false,
    this.isTriggeringSos = false,
    this.activeSosAlert,
    this.errorMessage,
    this.successMessage,
  });

  EmergencyState copyWith({
    List<EmergencyContactModel>? contacts,
    int? total,
    int? maxAllowed,
    bool? isLoading,
    bool? isSubmitting,
    bool? isTriggeringSos,
    SosAlertResponseModel? activeSosAlert,
    bool clearActiveSosAlert = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? successMessage,
    bool clearSuccessMessage = false,
  }) {
    return EmergencyState(
      contacts: contacts ?? this.contacts,
      total: total ?? this.total,
      maxAllowed: maxAllowed ?? this.maxAllowed,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isTriggeringSos: isTriggeringSos ?? this.isTriggeringSos,
      activeSosAlert: clearActiveSosAlert ? null : (activeSosAlert ?? this.activeSosAlert),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccessMessage ? null : (successMessage ?? this.successMessage),
    );
  }
}

class EmergencyNotifier extends StateNotifier<EmergencyState> {
  final EmergencyRepository _repository;
  final LocationService _locationService;

  EmergencyNotifier(this._repository, this._locationService) : super(const EmergencyState()) {
    loadContacts();
  }

  /// Load all emergency contacts for current rider
  Future<void> loadContacts() async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    final response = await _repository.getEmergencyContacts();
    if (response.isSuccess && response.data != null) {
      state = state.copyWith(
        isLoading: false,
        contacts: response.data!.contacts,
        total: response.data!.total,
        maxAllowed: response.data!.maxAllowed,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Failed to load emergency contacts.',
      );
    }
  }

  /// Add a new emergency contact (Validates <= 5 rule and 10-digit phone)
  Future<bool> addContact({
    required String name,
    required String phone,
    String relation = 'Other',
    bool shareRideAutomatically = false,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();

    if (trimmedName.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter a contact name.');
      return false;
    }

    final phoneRegex = RegExp(r'^[6-9]\d{9}$');
    if (!phoneRegex.hasMatch(trimmedPhone)) {
      state = state.copyWith(errorMessage: 'Please enter a valid 10-digit mobile number.');
      return false;
    }

    // Client-side rule: Maximum 5 contacts
    if (state.contacts.length >= state.maxAllowed) {
      state = state.copyWith(
        errorMessage: 'Maximum ${state.maxAllowed} emergency contacts allowed.',
      );
      return false;
    }

    // Client-side duplicate phone check
    if (state.contacts.any((c) => c.phone == trimmedPhone)) {
      state = state.copyWith(
        errorMessage: 'A contact with this phone number already exists.',
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final payload = {
      'name': trimmedName,
      'phone': trimmedPhone,
      'relation': relation,
      'shareRideAutomatically': shareRideAutomatically,
    };

    final response = await _repository.addEmergencyContact(payload);

    if (response.isSuccess) {
      await loadContacts();
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Emergency contact added successfully.',
      );
      return true;
    } else {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: response.message ?? 'Failed to add emergency contact.',
      );
      return false;
    }
  }

  /// Update an existing emergency contact
  Future<bool> updateContact({
    required String id,
    required String name,
    required String phone,
    String relation = 'Other',
    required bool shareRideAutomatically,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();

    if (trimmedName.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter a contact name.');
      return false;
    }

    final phoneRegex = RegExp(r'^[6-9]\d{9}$');
    if (!phoneRegex.hasMatch(trimmedPhone)) {
      state = state.copyWith(errorMessage: 'Please enter a valid 10-digit mobile number.');
      return false;
    }

    // Duplicate check on other contacts
    if (state.contacts.any((c) => c.id != id && c.phone == trimmedPhone)) {
      state = state.copyWith(
        errorMessage: 'Another contact with this phone number already exists.',
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final payload = {
      'name': trimmedName,
      'phone': trimmedPhone,
      'relation': relation,
      'shareRideAutomatically': shareRideAutomatically,
    };

    final response = await _repository.updateEmergencyContact(id, payload);

    if (response.isSuccess) {
      await loadContacts();
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Emergency contact updated successfully.',
      );
      return true;
    } else {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: response.message ?? 'Failed to update emergency contact.',
      );
      return false;
    }
  }

  /// Delete an emergency contact by ID
  Future<bool> deleteContact(String id) async {
    state = state.copyWith(
      isSubmitting: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final response = await _repository.deleteEmergencyContact(id);

    if (response.isSuccess) {
      final updatedList = state.contacts.where((c) => c.id != id).toList();
      state = state.copyWith(
        isSubmitting: false,
        contacts: updatedList,
        total: updatedList.length,
        successMessage: 'Emergency contact deleted.',
      );
      return true;
    } else {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: response.message ?? 'Failed to delete emergency contact.',
      );
      return false;
    }
  }

  /// Trigger Real-Time SOS Alert for an active ride
  Future<SosAlertResponseModel?> triggerSos({
    required String rideId,
    double? lat,
    double? lng,
    String? reason,
  }) async {
    state = state.copyWith(
      isTriggeringSos: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    double resolvedLat = lat ?? 28.6139;
    double resolvedLng = lng ?? 77.2090;

    if (lat == null || lng == null) {
      try {
        final position = await _locationService.getCurrentLocation();
        if (position != null) {
          resolvedLat = position.latitude;
          resolvedLng = position.longitude;
        }
      } catch (_) {}
    }

    final response = await _repository.triggerSos(
      rideId: rideId,
      lat: resolvedLat,
      lng: resolvedLng,
      reason: reason ?? 'Emergency SOS triggered by passenger',
    );

    if (response.isSuccess && response.data != null) {
      state = state.copyWith(
        isTriggeringSos: false,
        activeSosAlert: response.data,
        successMessage: response.message ?? '🚨 SOS Alert triggered successfully!',
      );
      return response.data;
    } else {
      state = state.copyWith(
        isTriggeringSos: false,
        errorMessage: response.message ?? 'Failed to trigger SOS alert. Please call 112 directly.',
      );
      return null;
    }
  }

  void clearActiveAlert() {
    state = state.copyWith(clearActiveSosAlert: true);
  }

  void clearMessages() {
    state = state.copyWith(clearErrorMessage: true, clearSuccessMessage: true);
  }
}

final emergencyProvider = StateNotifierProvider<EmergencyNotifier, EmergencyState>((ref) {
  final repository = ref.watch(emergencyRepositoryProvider);
  final locationService = ref.watch(locationServiceProvider);
  return EmergencyNotifier(repository, locationService);
});

