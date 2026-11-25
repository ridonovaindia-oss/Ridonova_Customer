import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/services/location_service.dart';
import 'package:ridonova/features/home/data/models/emergency_contact_model.dart';
import 'package:ridonova/features/home/data/repositories/emergency_repository.dart';
import 'package:ridonova/features/home/providers/emergency_provider.dart';

class MockEmergencyRepository implements EmergencyRepository {
  List<EmergencyContactModel> storedContacts = [];
  ApiResponse<SosAlertResponseModel>? nextSosResponse;

  @override
  Future<ApiResponse<EmergencyContactsResponseModel>> getEmergencyContacts() async {
    return ApiResponse.success(
      EmergencyContactsResponseModel(
        contacts: List.from(storedContacts),
        total: storedContacts.length,
        maxAllowed: 5,
      ),
      statusCode: 200,
    );
  }

  @override
  Future<ApiResponse<EmergencyContactModel>> addEmergencyContact(Map<String, dynamic> data) async {
    if (storedContacts.length >= 5) {
      return ApiResponse.failure('Maximum 5 emergency contacts allowed.', statusCode: 400);
    }
    final contact = EmergencyContactModel(
      id: 'contact_${DateTime.now().millisecondsSinceEpoch}',
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      formattedPhone: '+91 ${data['phone']}',
      relation: data['relation'] ?? 'Other',
      shareRideAutomatically: data['shareRideAutomatically'] == true,
    );
    storedContacts.add(contact);
    return ApiResponse.success(contact, statusCode: 201);
  }

  @override
  Future<ApiResponse<EmergencyContactModel>> updateEmergencyContact(String id, Map<String, dynamic> data) async {
    final index = storedContacts.indexWhere((c) => c.id == id);
    if (index == -1) {
      return ApiResponse.failure('Contact not found', statusCode: 404);
    }
    final updated = EmergencyContactModel(
      id: id,
      name: data['name'] ?? storedContacts[index].name,
      phone: data['phone'] ?? storedContacts[index].phone,
      formattedPhone: '+91 ${data['phone']}',
      relation: data['relation'] ?? storedContacts[index].relation,
      shareRideAutomatically: data['shareRideAutomatically'] ?? storedContacts[index].shareRideAutomatically,
    );
    storedContacts[index] = updated;
    return ApiResponse.success(updated, statusCode: 200);
  }

  @override
  Future<ApiResponse<bool>> deleteEmergencyContact(String id) async {
    storedContacts.removeWhere((c) => c.id == id);
    return ApiResponse.success(true, statusCode: 200);
  }

  @override
  Future<ApiResponse<SosAlertResponseModel>> triggerSos({
    required String rideId,
    required double lat,
    required double lng,
    String? reason,
  }) async {
    return nextSosResponse ??
        ApiResponse.success(
          const SosAlertResponseModel(
            alertId: 'SOS-1794673588783',
            contactsNotified: 2,
            emergencyNumber: '112',
            status: 'active',
            trackingUrl: 'https://ridonova.in/public/trip/test_ride',
            message: '🚨 SOS Emergency Alert triggered successfully! Control Room & Police alerted.',
          ),
          statusCode: 200,
        );
  }
}

class MockLocationService extends LocationService {
  @override
  Future<Position?> getCurrentLocation() async {
    return Position(
      latitude: 28.6139,
      longitude: 77.2090,
      timestamp: DateTime.now(),
      accuracy: 5.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );
  }
}

void main() {
  group('Emergency Contact & SOS Models', () {
    test('EmergencyContactModel parses correctly from JSON', () {
      final json = {
        'id': 'contact_123',
        'name': 'Father',
        'phone': '9876543210',
        'relation': 'Parent',
        'shareRideAutomatically': true,
      };

      final model = EmergencyContactModel.fromJson(json);
      expect(model.id, 'contact_123');
      expect(model.name, 'Father');
      expect(model.phone, '9876543210');
      expect(model.formattedPhone, '+91 98765 43210');
      expect(model.relation, 'Parent');
      expect(model.shareRideAutomatically, true);
    });

    test('EmergencyContactsResponseModel parses list and maxAllowed limit', () {
      final json = {
        'success': true,
        'data': {
          'contacts': [
            {'id': '1', 'name': 'Mom', 'phone': '9811111111', 'relation': 'Parent'},
            {'id': '2', 'name': 'Brother', 'phone': '9822222222', 'relation': 'Sibling'},
          ],
          'total': 2,
          'maxAllowed': 5,
        }
      };

      final response = EmergencyContactsResponseModel.fromJson(json);
      expect(response.contacts.length, 2);
      expect(response.total, 2);
      expect(response.maxAllowed, 5);
      expect(response.contacts.first.name, 'Mom');
    });

    test('SosAlertResponseModel parses live SOS response', () {
      final json = {
        'success': true,
        'data': {
          'alertId': 'SOS-999888',
          'contactsNotified': 3,
          'emergencyNumber': '112',
          'status': 'active',
          'trackingUrl': 'https://ridonova.in/track/123',
        },
        'message': 'Alert sent',
      };

      final sos = SosAlertResponseModel.fromJson(json);
      expect(sos.alertId, 'SOS-999888');
      expect(sos.contactsNotified, 3);
      expect(sos.emergencyNumber, '112');
      expect(sos.status, 'active');
      expect(sos.trackingUrl, 'https://ridonova.in/track/123');
    });
  });

  group('EmergencyNotifier State Management & Business Rules', () {
    late MockEmergencyRepository mockRepo;
    late MockLocationService mockLocation;
    late EmergencyNotifier notifier;

    setUp(() {
      mockRepo = MockEmergencyRepository();
      mockLocation = MockLocationService();
      notifier = EmergencyNotifier(mockRepo, mockLocation);
    });

    test('Loads emergency contacts on initialization', () async {
      mockRepo.storedContacts = [
        const EmergencyContactModel(
          id: 'c1',
          name: 'Sister',
          phone: '9876500001',
          formattedPhone: '+91 98765 00001',
          relation: 'Sibling',
        ),
      ];

      await notifier.loadContacts();

      expect(notifier.state.contacts.length, 1);
      expect(notifier.state.contacts.first.name, 'Sister');
      expect(notifier.state.total, 1);
    });

    test('Validates phone number format on addContact', () async {
      final invalidPhone = await notifier.addContact(
        name: 'Friend',
        phone: '12345', // Not 10 digits starting with 6-9
      );

      expect(invalidPhone, false);
      expect(notifier.state.errorMessage, 'Please enter a valid 10-digit mobile number.');
    });

    test('Validates non-empty name on addContact', () async {
      final invalidName = await notifier.addContact(
        name: '   ',
        phone: '9876543210',
      );

      expect(invalidName, false);
      expect(notifier.state.errorMessage, 'Please enter a contact name.');
    });

    test('Enforces duplicate phone number rule', () async {
      mockRepo.storedContacts = [
        const EmergencyContactModel(
          id: 'c1',
          name: 'Mom',
          phone: '9876543210',
          formattedPhone: '+91 98765 43210',
        ),
      ];
      await notifier.loadContacts();

      final duplicate = await notifier.addContact(
        name: 'Mother 2',
        phone: '9876543210',
      );

      expect(duplicate, false);
      expect(notifier.state.errorMessage, 'A contact with this phone number already exists.');
    });

    test('Enforces Max 5 emergency contacts rule', () async {
      mockRepo.storedContacts = [
        const EmergencyContactModel(id: '1', name: 'A', phone: '9800000001', formattedPhone: '+91 9800000001'),
        const EmergencyContactModel(id: '2', name: 'B', phone: '9800000002', formattedPhone: '+91 9800000002'),
        const EmergencyContactModel(id: '3', name: 'C', phone: '9800000003', formattedPhone: '+91 9800000003'),
        const EmergencyContactModel(id: '4', name: 'D', phone: '9800000004', formattedPhone: '+91 9800000004'),
        const EmergencyContactModel(id: '5', name: 'E', phone: '9800000005', formattedPhone: '+91 9800000005'),
      ];
      await notifier.loadContacts();
      expect(notifier.state.contacts.length, 5);

      final sixthContact = await notifier.addContact(
        name: 'F',
        phone: '9800000006',
      );

      expect(sixthContact, false);
      expect(notifier.state.errorMessage, 'Maximum 5 emergency contacts allowed.');
    });

    test('Successfully updates and deletes contact', () async {
      mockRepo.storedContacts = [
        const EmergencyContactModel(
          id: 'c1',
          name: 'Brother',
          phone: '9876543210',
          formattedPhone: '+91 98765 43210',
          relation: 'Sibling',
          shareRideAutomatically: false,
        ),
      ];
      await notifier.loadContacts();

      final updated = await notifier.updateContact(
        id: 'c1',
        name: 'My Brother',
        phone: '9876543210',
        relation: 'Sibling',
        shareRideAutomatically: true,
      );

      expect(updated, true);
      expect(notifier.state.contacts.first.name, 'My Brother');
      expect(notifier.state.contacts.first.shareRideAutomatically, true);

      final deleted = await notifier.deleteContact('c1');
      expect(deleted, true);
      expect(notifier.state.contacts.isEmpty, true);
    });

    test('Trigger SOS successfully obtains alert and updates state', () async {
      final alert = await notifier.triggerSos(
        rideId: 'ride_123',
        lat: 28.6139,
        lng: 77.2090,
      );

      expect(alert, isNotNull);
      expect(alert!.alertId, 'SOS-1794673588783');
      expect(alert.contactsNotified, 2);
      expect(alert.emergencyNumber, '112');
      expect(notifier.state.activeSosAlert, isNotNull);
      expect(notifier.state.isTriggeringSos, false);
    });
  });
}

