import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import '../constants/api_endpoints.dart';
import '../network/auth_interceptor.dart';

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Centralized Socket.IO Service for managing real-time driver tracking & ride status updates
class SocketService {
  final FlutterSecureStorage _secureStorage;
  socket_io.Socket? _socket;

  final _locationUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  final _rideStatusController = StreamController<Map<String, dynamic>>.broadcast();
  final _routeUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  final _lostItemUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  final _chatMessageController = StreamController<Map<String, dynamic>>.broadcast();
  final _chatTypingController = StreamController<Map<String, dynamic>>.broadcast();
  final _chatReadController = StreamController<Map<String, dynamic>>.broadcast();
  final _walletUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  final _ridePaymentController = StreamController<Map<String, dynamic>>.broadcast();
  final _connectionStateController = StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get locationUpdates => _locationUpdateController.stream;
  Stream<Map<String, dynamic>> get rideStatusUpdates => _rideStatusController.stream;
  Stream<Map<String, dynamic>> get routeUpdates => _routeUpdateController.stream;
  Stream<Map<String, dynamic>> get lostItemUpdates => _lostItemUpdateController.stream;
  Stream<Map<String, dynamic>> get chatMessageUpdates => _chatMessageController.stream;
  Stream<Map<String, dynamic>> get chatTypingUpdates => _chatTypingController.stream;
  Stream<Map<String, dynamic>> get chatReadUpdates => _chatReadController.stream;
  Stream<Map<String, dynamic>> get walletUpdates => _walletUpdateController.stream;
  Stream<Map<String, dynamic>> get ridePaymentUpdates => _ridePaymentController.stream;
  Stream<bool> get connectionState => _connectionStateController.stream;

  bool get isConnected => _socket?.connected ?? false;
  String? _currentJoinedRideId;
  bool _isInitializing = false;

  SocketService({FlutterSecureStorage? secureStorage}) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  ///Initialize and connect socket client using saved JWT auth token
  Future<void> initSocket() async {
    if (_socket != null && _socket!.connected) {
      print('⚡ [Socket] Socket already connected with ID: ${_socket!.id}');
      return;
    }
    if (_isInitializing) return;
    _isInitializing = true;

    try {
      // Clean up any stale disconnected socket instance before creating a fresh one
      if (_socket != null) {
        _socket!.dispose();
        _socket = null;
      }

      final token = await _secureStorage.read(key: AuthInterceptor.tokenKey);
      final baseUrl = ApiEndpoints.baseUrl;

      print('⚡ [Socket] Initializing Socket.IO connection to: $baseUrl (Token: ${token != null ? "Present" : "Missing"})');

      final optionsBuilder = socket_io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setAuth({'token': token ?? ''})
          .setQuery({'token': token ?? ''})
          .enableForceNew()
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(15)
          .setReconnectionDelay(2000);

      if (token != null && token.isNotEmpty) {
        optionsBuilder.setExtraHeaders({'Authorization': 'Bearer $token'});
      }

      _socket = socket_io.io(baseUrl, optionsBuilder.build());

      _socket!.onConnect((_) {
        print('✅ [Socket] Rider Socket Connected! ID: ${_socket!.id}');
        _connectionStateController.add(true);

        // Re-join active ride room whenever connected/reconnected
        if (_currentJoinedRideId != null && _currentJoinedRideId!.isNotEmpty) {
          _emitJoinRide(_currentJoinedRideId!);
        }
      });

      _socket!.onConnectError((err) {
        print('❌ [Socket] Connection Error: $err');
        _connectionStateController.add(false);
      });

      _socket!.onDisconnect((reason) {
        print('⚠️ [Socket] Disconnected: $reason');
        _connectionStateController.add(false);
      });

      _socket!.on('ride_joined', (data) {
        print('🎉 [Socket] Successfully joined tracking room: $data');
      });

      // 1. Driver Location Updates Stream (listen to all backend aliases)
      void handleLocationUpdate(dynamic data) {
        print('📍 [Socket] Driver Location Update: $data');
        if (data is Map<String, dynamic>) {
          _locationUpdateController.add(data);
        } else if (data is Map) {
          _locationUpdateController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('driver:location_updated', handleLocationUpdate);
      _socket!.on('driver_location_update', handleLocationUpdate);
      _socket!.on('driverLocation', handleLocationUpdate);

      // 2. Ride Status Transition Stream
      void handleStatusEvent(dynamic data) {
        print('🔄 [Socket] Ride Status Changed: $data');
        if (data is Map<String, dynamic>) {
          _rideStatusController.add(data);
        } else if (data is Map) {
          _rideStatusController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('ride:status_changed', handleStatusEvent);
      _socket!.on('ride.status_changed', handleStatusEvent);
      _socket!.on('ride_status_updated', handleStatusEvent);
      _socket!.on('ride_status_change', handleStatusEvent);
      _socket!.on('ride_status', handleStatusEvent);
      _socket!.on('ride:completed', handleStatusEvent);
      _socket!.on('ride_completed', handleStatusEvent);
      _socket!.on('ride:updated', handleStatusEvent);
      _socket!.on('ride_updated', handleStatusEvent);

      // 2b. Canonical Locked Route Updates from Backend / Driver reroute
      void handleRouteUpdate(dynamic data) {
        if (data is Map<String, dynamic>) {
          _routeUpdateController.add(data);
        } else if (data is Map) {
          _routeUpdateController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('ride:route_updated', handleRouteUpdate);
      _socket!.on('ride_route_updated', handleRouteUpdate);

      // 3. Lost Item Real-Time Resolution Updates (`lost_item:updated`)
      void handleLostItemEvent(dynamic data) {
        if (data is Map<String, dynamic>) {
          _lostItemUpdateController.add(data);
        } else if (data is Map) {
          _lostItemUpdateController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('lost_item:updated', handleLostItemEvent);
      _socket!.on('lost_item_updated', handleLostItemEvent);

      // 4. In-Ride Real-Time Chat Updates
      void handleChatMessage(dynamic data) {
        print('💬 [Socket] In-Ride Chat Message received: $data');
        if (data is Map<String, dynamic>) {
          _chatMessageController.add(data);
        } else if (data is Map) {
          _chatMessageController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('chat:message', handleChatMessage);
      _socket!.on('chat_message', handleChatMessage);
      _socket!.on('ride:chat_message', handleChatMessage);
      _socket!.on('chat:new_message', handleChatMessage);
      _socket!.on('new_message', handleChatMessage);
      _socket!.on('receive_message', handleChatMessage);
      _socket!.on('chatMessage', handleChatMessage);

      void handleChatTyping(dynamic data) {
        if (data is Map<String, dynamic>) {
          _chatTypingController.add(data);
        } else if (data is Map) {
          _chatTypingController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('chat:typing', handleChatTyping);
      _socket!.on('chat_typing', handleChatTyping);
      _socket!.on('ride:chat_typing', handleChatTyping);

      void handleChatRead(dynamic data) {
        if (data is Map<String, dynamic>) {
          _chatReadController.add(data);
        } else if (data is Map) {
          _chatReadController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('chat:read', handleChatRead);
      _socket!.on('chat_read', handleChatRead);
      _socket!.on('ride:chat_read', handleChatRead);
      _socket!.on('chat:messages_read', handleChatRead);

      // 5. Real-Time Rider Wallet Balance Updates (`rider_wallet_updated`)
      void handleWalletUpdate(dynamic data) {
        if (data is Map<String, dynamic>) {
          _walletUpdateController.add(data);
        } else if (data is Map) {
          _walletUpdateController.add(Map<String, dynamic>.from(data));
        }
      }
      _socket!.on('rider_wallet_updated', handleWalletUpdate);
      _socket!.on('wallet:updated', handleWalletUpdate);

      // 6. Captain reported the fare as not received, or that report was settled
      void handleRidePayment(dynamic data) {
        if (data is Map) _ridePaymentController.add(Map<String, dynamic>.from(data));
      }
      _socket!.on('ride_payment_pending', handleRidePayment);
      _socket!.on('ride_payment_cleared', handleRidePayment);

      _socket!.connect();
    } catch (e) {
      print('❌ [Socket] Failed to initialize socket: $e');
    } finally {
      _isInitializing = false;
    }
  }

  /// Subscribe to driver location stream for a specific ride
  void joinRide(String rideId) {
    if (rideId.isEmpty) return;
    _currentJoinedRideId = rideId;

    if (_socket == null || !_socket!.connected) {
      print('⚡ [Socket] Socket not connected yet. Connecting before joining room for ride: $rideId');
      initSocket();
    } else {
      _emitJoinRide(rideId);
    }
  }

  void _emitJoinRide(String rideId) {
    if (_socket == null || !_socket!.connected) return;
    print('🚀 [Socket Emit] Emitting join_ride for rideId: $rideId');
    _socket?.emit('join_ride', {'rideId': rideId});
  }

  /// Leave ride tracking room and unsubscribe
  void leaveRide(String rideId) {
    if (rideId.isEmpty) return;
    print('🚪 [Socket Emit] Emitting leave_ride for rideId: $rideId');
    if (_socket?.connected == true) {
      _socket?.emit('leave_ride', {'rideId': rideId});
    }
    if (_currentJoinedRideId == rideId) {
      _currentJoinedRideId = null;
    }
  }

  /// Emit cancel ride event to socket server
  void cancelRide(String rideId, {String? reason}) {
    if (rideId.isEmpty) return;
    print('🚀 [Socket Emit] Emitting cancel_ride for rideId: $rideId');
    _socket?.emit('cancel_ride', {'rideId': rideId, 'reason': reason ?? 'Rider cancelled'});
    _socket?.emit('rider:cancel_ride', {'rideId': rideId, 'reason': reason ?? 'Rider cancelled'});
  }

  /// Send real-time typing status to captain
  void sendChatTyping(String rideId, bool isTyping) {
    if (rideId.isEmpty || _socket?.connected != true) return;
    _socket?.emit('chat:typing', {'rideId': rideId, 'isTyping': isTyping});
  }

  /// Mark chat messages as read via socket
  void markChatRead(String rideId) {
    if (rideId.isEmpty || _socket?.connected != true) return;
    _socket?.emit('chat:read', {'rideId': rideId});
  }

  /// Disconnect socket client completely
  void disconnect() {
    print('🔌 [Socket] Disconnecting socket...');
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _currentJoinedRideId = null;
  }

  void dispose() {
    disconnect();
    _locationUpdateController.close();
    _rideStatusController.close();
    _routeUpdateController.close();
    _lostItemUpdateController.close();
    _chatMessageController.close();
    _chatTypingController.close();
    _chatReadController.close();
    _walletUpdateController.close();
    _ridePaymentController.close();
    _connectionStateController.close();
  }
}
