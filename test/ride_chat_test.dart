import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/constants/api_endpoints.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/core/services/socket_service.dart';
import 'package:ridonova/features/home/data/models/ride_chat_model.dart';
import 'package:ridonova/features/home/data/repositories/ride_chat_repository.dart';
import 'package:ridonova/features/home/presentation/ride_chat_screen.dart';
import 'package:ridonova/features/home/providers/ride_chat_provider.dart';

class MockApiService implements ApiService {
  ApiResponse<dynamic>? nextResponse;
  String? lastPath;
  dynamic lastData;

  @override
  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic)? fromJson,
  }) async {
    lastPath = path;
    final resp = nextResponse!;
    if (resp.isSuccess) {
      final parsed = fromJson != null ? fromJson(resp.data) : resp.data as T;
      return ApiResponse.success(parsed, statusCode: resp.statusCode, message: resp.message);
    } else {
      return ApiResponse.failure(resp.message ?? 'Error', statusCode: resp.statusCode, errors: resp.errors);
    }
  }

  @override
  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic)? fromJson,
  }) async {
    lastPath = path;
    lastData = data;
    final resp = nextResponse!;
    if (resp.isSuccess) {
      final parsed = fromJson != null ? fromJson(resp.data) : resp.data as T;
      return ApiResponse.success(parsed, statusCode: resp.statusCode, message: resp.message);
    } else {
      return ApiResponse.failure(resp.message ?? 'Error', statusCode: resp.statusCode, errors: resp.errors);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSocketService extends SocketService {
  final _testChatMessageController = StreamController<Map<String, dynamic>>.broadcast();
  final _testChatTypingController = StreamController<Map<String, dynamic>>.broadcast();
  final _testChatReadController = StreamController<Map<String, dynamic>>.broadcast();
  final _testConnectionController = StreamController<bool>.broadcast();

  String? lastJoinedRideId;
  String? lastTypingRideId;
  bool? lastTypingStatus;
  String? lastReadRideId;

  @override
  Stream<Map<String, dynamic>> get chatMessageUpdates => _testChatMessageController.stream;

  @override
  Stream<Map<String, dynamic>> get chatTypingUpdates => _testChatTypingController.stream;

  @override
  Stream<Map<String, dynamic>> get chatReadUpdates => _testChatReadController.stream;

  @override
  Stream<bool> get connectionState => _testConnectionController.stream;

  @override
  void joinRide(String rideId) {
    lastJoinedRideId = rideId;
  }

  void emitChatMessage(Map<String, dynamic> data) {
    _testChatMessageController.add(data);
  }

  void emitChatTyping(Map<String, dynamic> data) {
    _testChatTypingController.add(data);
  }

  void emitChatRead(Map<String, dynamic> data) {
    _testChatReadController.add(data);
  }

  void emitConnectionState(bool connected) {
    _testConnectionController.add(connected);
  }

  @override
  void sendChatTyping(String rideId, bool isTyping) {
    lastTypingRideId = rideId;
    lastTypingStatus = isTyping;
  }

  @override
  void markChatRead(String rideId) {
    lastReadRideId = rideId;
  }

  @override
  void dispose() {
    _testChatMessageController.close();
    _testChatTypingController.close();
    _testChatReadController.close();
    _testConnectionController.close();
    super.dispose();
  }
}

class MockRideChatRepository implements RideChatRepository {
  RideChatHistoryResponse? historyToReturn;
  List<ChatMessageModel> sentMessages = [];
  bool shouldFailSend = false;

  @override
  Future<ApiResponse<RideChatHistoryResponse>> getChatHistory(String rideId) async {
    final resp = historyToReturn ??
        RideChatHistoryResponse(
          rideId: rideId,
          status: 'arrived',
          canChat: true,
          quickReplies: const [
            'I am at the pickup location',
            'Where are you?',
          ],
          messages: [],
        );
    return ApiResponse.success(resp, statusCode: 200);
  }

  @override
  Future<ApiResponse<ChatMessageModel>> sendMessage(String rideId, String text) async {
    if (shouldFailSend) {
      return ApiResponse.failure('Network timeout', statusCode: 500);
    }
    final msg = ChatMessageModel(
      id: 'server_msg_${DateTime.now().millisecondsSinceEpoch}',
      rideId: rideId,
      senderId: 'usr-rider',
      senderRole: 'rider',
      senderName: 'Rider',
      message: text,
      isRead: false,
      createdAt: DateTime.now().toIso8601String(),
    );
    sentMessages.add(msg);
    return ApiResponse.success(msg, statusCode: 201);
  }

  @override
  Future<ApiResponse<bool>> markAsRead(String rideId) async {
    return ApiResponse.success(true, statusCode: 200);
  }
}

void main() {
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('razorpay_flutter'),
      (methodCall) async => null,
    );
  });

  group('ChatMessageModel & RideChatHistoryResponse Model Tests', () {
    test('ChatMessageModel parses snake_case backend JSON properly', () {
      final json = {
        'id': 'msg-101',
        'ride_id': 'RIDE-1234',
        'sender_id': 'driver_99',
        'sender_role': 'driver',
        'sender_name': 'Ramesh Kumar',
        'message': 'I have arrived at pickup point',
        'is_read': true,
        'created_at': '2026-11-15T14:40:00.000Z',
      };

      final model = ChatMessageModel.fromJson(json);

      expect(model.id, 'msg-101');
      expect(model.rideId, 'RIDE-1234');
      expect(model.senderId, 'driver_99');
      expect(model.senderRole, 'driver');
      expect(model.senderName, 'Ramesh Kumar');
      expect(model.message, 'I have arrived at pickup point');
      expect(model.isRead, true);
      expect(model.isFromDriver, true);
      expect(model.isFromRider, false);
      expect(model.createdAt, '2026-11-15T14:40:00.000Z');
    });

    test('ChatMessageModel parses camelCase JSON properly', () {
      final json = {
        'id': 'msg-102',
        'rideId': 'RIDE-1234',
        'senderId': 'rider_1',
        'senderRole': 'rider',
        'senderName': 'Me',
        'message': 'Coming in 1 minute',
        'isRead': false,
        'createdAt': '2026-11-15T14:41:00.000Z',
      };

      final model = ChatMessageModel.fromJson(json);

      expect(model.id, 'msg-102');
      expect(model.isFromRider, true);
      expect(model.isFromDriver, false);
      expect(model.isRead, false);
    });

    test('RideChatHistoryResponse parses JSON with messages and quickReplies', () {
      final json = {
        'rideId': 'RIDE-1234',
        'status': 'arrived',
        'canChat': true,
        'role': 'rider',
        'quickReplies': [
          'I am at the pickup location',
          'Where are you?',
        ],
        'messages': [
          {
            'id': 'msg-1',
            'ride_id': 'RIDE-1234',
            'sender_role': 'driver',
            'message': 'Hello',
          },
        ],
      };

      final history = RideChatHistoryResponse.fromJson(json);

      expect(history.rideId, 'RIDE-1234');
      expect(history.status, 'arrived');
      expect(history.canChat, true);
      expect(history.quickReplies.length, 2);
      expect(history.messages.length, 1);
      expect(history.messages.first.message, 'Hello');
    });
  });

  group('RideChatRepositoryImpl Tests', () {
    late MockApiService mockApi;
    late RideChatRepository repository;

    setUp(() {
      mockApi = MockApiService();
      repository = RideChatRepositoryImpl(apiService: mockApi);
    });

    test('getChatHistory calls correct endpoint and parses response', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': true,
          'data': {
            'rideId': 'RIDE-555',
            'canChat': true,
            'quickReplies': ['Near ATM'],
            'messages': [],
          },
        },
        statusCode: 200,
      );

      final result = await repository.getChatHistory('RIDE-555');

      expect(result.isSuccess, true);
      expect(result.data?.rideId, 'RIDE-555');
      expect(mockApi.lastPath, ApiEndpoints.rideChat('RIDE-555'));
    });

    test('sendMessage sends message payload and parses returned ChatMessageModel', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': true,
          'data': {
            'message': {
              'id': 'msg-200',
              'ride_id': 'RIDE-555',
              'sender_role': 'rider',
              'message': 'I am near the gate',
              'is_read': false,
            },
          },
        },
        statusCode: 201,
      );

      final result = await repository.sendMessage('RIDE-555', 'I am near the gate');

      expect(result.isSuccess, true);
      expect(result.data?.id, 'msg-200');
      expect(result.data?.message, 'I am near the gate');
      expect(mockApi.lastPath, ApiEndpoints.rideChat('RIDE-555'));
      expect(mockApi.lastData['message'], 'I am near the gate');
    });
    test('sendMessage preserves rider role and message text when server omits sender_role', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': true,
          'data': {
            'id': 'msg-201',
            'ride_id': 'RIDE-555',
          },
        },
        statusCode: 201,
      );

      final result = await repository.sendMessage('RIDE-555', 'On my way down');

      expect(result.isSuccess, true);
      expect(result.data?.id, 'msg-201');
      expect(result.data?.isFromRider, true);
      expect(result.data?.message, 'On my way down');
    });

    test('sendMessage returns failure when server responds 200 with success: false', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': false,
          'message': 'Chat is closed for this ride',
        },
        statusCode: 200,
      );

      final result = await repository.sendMessage('RIDE-555', 'Hello');

      expect(result.isSuccess, false);
      expect(result.message, 'Chat is closed for this ride');
    });
  });

  group('RideChatNotifier & Socket Events Tests', () {
    late MockRideChatRepository mockRepo;
    late FakeSocketService fakeSocket;

    setUp(() {
      mockRepo = MockRideChatRepository();
      fakeSocket = FakeSocketService();
    });

    tearDown(() {
      fakeSocket.dispose();
    });

    test('loadChat joins ride room, tracks unread count, and marks read when screen opens', () async {
      mockRepo.historyToReturn = const RideChatHistoryResponse(
        rideId: 'RIDE-777',
        canChat: true,
        quickReplies: ['Waiting at gate'],
        messages: [
          ChatMessageModel(
            id: 'm1',
            rideId: 'RIDE-777',
            senderId: 'driver1',
            senderRole: 'driver',
            senderName: 'Captain',
            message: 'On my way',
            isRead: false,
          ),
        ],
      );

      final notifier = RideChatNotifier(mockRepo, fakeSocket, 'RIDE-777');
      await Future.delayed(Duration.zero);

      expect(fakeSocket.lastJoinedRideId, 'RIDE-777');
      expect(notifier.state.messages.length, 1);
      expect(notifier.state.messages.first.message, 'On my way');
      expect(notifier.state.canChat, true);
      expect(notifier.state.unreadCount, 1);
      expect(fakeSocket.lastReadRideId, isNull);

      notifier.setChatScreenActive(true);
      await Future.delayed(Duration.zero);

      expect(notifier.state.unreadCount, 0);
      expect(fakeSocket.lastReadRideId, 'RIDE-777');
      notifier.dispose();
    });

    test('incoming rider typing echo is ignored while driver typing updates state', () async {
      final notifier = RideChatNotifier(mockRepo, fakeSocket, 'RIDE-777');
      await Future.delayed(Duration.zero);

      fakeSocket.emitChatTyping({
        'rideId': 'RIDE-777',
        'senderRole': 'rider',
        'isTyping': true,
      });
      await Future.delayed(Duration.zero);
      expect(notifier.state.isDriverTyping, false);

      fakeSocket.emitChatTyping({
        'rideId': 'RIDE-777',
        'senderRole': 'driver',
        'isTyping': true,
      });
      await Future.delayed(Duration.zero);
      expect(notifier.state.isDriverTyping, true);

      notifier.dispose();
    });

    test('sendMessage optimistically adds message and replaces with server confirmation', () async {
      final notifier = RideChatNotifier(mockRepo, fakeSocket, 'RIDE-777');
      await Future.delayed(Duration.zero);

      final success = await notifier.sendMessage('Hello Captain');

      expect(success, true);
      expect(notifier.state.messages.length, 1);
      expect(notifier.state.messages.first.id.startsWith('server_msg_'), true);
      expect(notifier.state.messages.first.message, 'Hello Captain');
      notifier.dispose();
    });

    test('incoming socket chat:message appends and deduplicates', () async {
      final notifier = RideChatNotifier(mockRepo, fakeSocket, 'RIDE-777');
      await Future.delayed(Duration.zero);

      fakeSocket.emitChatMessage({
        'rideId': 'RIDE-777',
        'message': {
          'id': 'driver_msg_1',
          'ride_id': 'RIDE-777',
          'sender_role': 'driver',
          'sender_name': 'Captain Rajesh',
          'message': 'Reached outside building',
        },
      });
      await Future.delayed(Duration.zero);

      expect(notifier.state.messages.length, 1);
      expect(notifier.state.messages.first.message, 'Reached outside building');

      // Emitting same message again should not duplicate
      fakeSocket.emitChatMessage({
        'rideId': 'RIDE-777',
        'message': {
          'id': 'driver_msg_1',
          'ride_id': 'RIDE-777',
          'sender_role': 'driver',
          'sender_name': 'Captain Rajesh',
          'message': 'Reached outside building',
        },
      });
      await Future.delayed(Duration.zero);

      expect(notifier.state.messages.length, 1);
      notifier.dispose();
    });

    test('incoming socket chat:typing updates isDriverTyping state', () async {
      final notifier = RideChatNotifier(mockRepo, fakeSocket, 'RIDE-777');
      await Future.delayed(Duration.zero);

      expect(notifier.state.isDriverTyping, false);

      fakeSocket.emitChatTyping({
        'rideId': 'RIDE-777',
        'isTyping': true,
      });
      await Future.delayed(Duration.zero);

      expect(notifier.state.isDriverTyping, true);

      fakeSocket.emitChatTyping({
        'rideId': 'RIDE-777',
        'isTyping': false,
      });
      await Future.delayed(Duration.zero);

      expect(notifier.state.isDriverTyping, false);
      notifier.dispose();
    });
  });

  group('RideChatScreen Widget Tests', () {
    testWidgets('renders driver header, messages, quick reply chips, and sends text message', (tester) async {
      final mockRepo = MockRideChatRepository();
      final fakeSocket = FakeSocketService();

      mockRepo.historyToReturn = const RideChatHistoryResponse(
        rideId: 'RIDE-999',
        canChat: true,
        quickReplies: [
          'I am at the pickup location',
          'Where are you?',
        ],
        messages: [
          ChatMessageModel(
            id: 'm1',
            rideId: 'RIDE-999',
            senderId: 'driver1',
            senderRole: 'driver',
            senderName: 'Rajesh Kumar',
            message: 'I have arrived at Gate 2',
            isRead: true,
            createdAt: '2026-11-15T14:40:00.000Z',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideChatRepositoryProvider.overrideWithValue(mockRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
          child: const MaterialApp(
            home: RideChatScreen(
              rideId: 'RIDE-999',
              driverName: 'Rajesh Kumar',
              driverPhone: '9876543210',
              vehiclePlate: 'DL 01 AB 1234',
              vehicleModel: 'White Swift',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header details
      expect(find.text('Rajesh Kumar'), findsAtLeastNWidgets(1));
      expect(find.text('Captain'), findsOneWidget);
      expect(find.textContaining('DL 01 AB 1234'), findsOneWidget);

      // Existing message
      expect(find.text('I have arrived at Gate 2'), findsOneWidget);

      // Quick reply chips
      expect(find.text('I am at the pickup location'), findsOneWidget);
      expect(find.text('Where are you?'), findsOneWidget);

      // Tap quick reply chip to send
      await tester.tap(find.text('I am at the pickup location'));
      await tester.pumpAndSettle();

      // The sent message should be rendered
      expect(find.text('I am at the pickup location'), findsAtLeastNWidgets(1));

      // Type text into input field and tap send button
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Coming right now!');
      await tester.pumpAndSettle();

      final sendButton = find.byIcon(Icons.send_rounded);
      await tester.tap(sendButton);
      await tester.pumpAndSettle();

      expect(find.text('Coming right now!'), findsOneWidget);

      fakeSocket.dispose();
    });

    testWidgets('shows trip ended closed banner when canChat is false', (tester) async {
      final mockRepo = MockRideChatRepository();
      final fakeSocket = FakeSocketService();

      mockRepo.historyToReturn = const RideChatHistoryResponse(
        rideId: 'RIDE-888',
        canChat: false,
        messages: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideChatRepositoryProvider.overrideWithValue(mockRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
          child: const MaterialApp(
            home: RideChatScreen(
              rideId: 'RIDE-888',
              driverName: 'Amit Verma',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Trip ended. Chat is closed for this ride.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      fakeSocket.dispose();
    });

    testWidgets('shows error snackbar and restores typed text when sendMessage fails', (tester) async {
      final mockRepo = MockRideChatRepository()..shouldFailSend = true;
      final fakeSocket = FakeSocketService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideChatRepositoryProvider.overrideWithValue(mockRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
          child: const MaterialApp(
            home: RideChatScreen(
              rideId: 'RIDE-ERR',
              driverName: 'Suresh',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Please call me');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Network timeout'),
        ),
        findsOneWidget,
      );
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, 'Please call me');

      fakeSocket.dispose();
    });
  });
}
