import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/socket_service.dart';
import '../data/models/ride_chat_model.dart';
import '../data/repositories/ride_chat_repository.dart';

class RideChatState {
  final List<ChatMessageModel> messages;
  final List<String> quickReplies;
  final bool isLoading;
  final bool isSending;
  final bool isDriverTyping;
  final bool canChat;
  final int unreadCount;
  final String? errorMessage;

  const RideChatState({
    this.messages = const [],
    this.quickReplies = const [],
    this.isLoading = false,
    this.isSending = false,
    this.isDriverTyping = false,
    this.canChat = true,
    this.unreadCount = 0,
    this.errorMessage,
  });

  RideChatState copyWith({
    List<ChatMessageModel>? messages,
    List<String>? quickReplies,
    bool? isLoading,
    bool? isSending,
    bool? isDriverTyping,
    bool? canChat,
    int? unreadCount,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RideChatState(
      messages: messages ?? this.messages,
      quickReplies: quickReplies ?? this.quickReplies,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      isDriverTyping: isDriverTyping ?? this.isDriverTyping,
      canChat: canChat ?? this.canChat,
      unreadCount: unreadCount ?? this.unreadCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class RideChatNotifier extends StateNotifier<RideChatState> {
  final RideChatRepository _repository;
  final SocketService _socketService;
  final String rideId;

  static const List<String> _defaultQuickReplies = [
    'I am at the pickup location',
    'Please wait, reaching in 2 mins',
    'Where are you?',
    'Waiting near the main gate / lobby',
    'I am on the road opposite to you',
  ];

  StreamSubscription? _msgSub;
  StreamSubscription? _typingSub;
  StreamSubscription? _readSub;
  StreamSubscription? _connSub;
  Timer? _typingResetTimer;
  Timer? _typingDebounceTimer;
  Timer? _pollTimer;

  bool _isChatScreenActive = false;
  bool _isRefreshing = false;

  RideChatNotifier(this._repository, this._socketService, this.rideId)
      : super(const RideChatState()) {
    _initSocketSubscriptions();
    _socketService.joinRide(rideId);
    loadChat();
  }

  void setChatScreenActive(bool active) {
    _isChatScreenActive = active;
    if (active) {
      _socketService.joinRide(rideId);
      loadChat(silent: state.messages.isNotEmpty);
      markAsRead();
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted && _isChatScreenActive && state.canChat) {
        loadChat(silent: true);
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _initSocketSubscriptions() {
    // 1. Live Chat Message received
    _msgSub = _socketService.chatMessageUpdates.listen((data) {
      _handleIncomingSocketMessage(data);
    });

    // 2. Captain Typing indicator
    _typingSub = _socketService.chatTypingUpdates.listen((data) {
      _handleIncomingTyping(data);
    });

    // 3. Captain read receipt
    _readSub = _socketService.chatReadUpdates.listen((data) {
      _handleIncomingReadReceipt(data);
    });

    // 4. Catch up missed messages whenever socket connects / reconnects
    _connSub = _socketService.connectionState.listen((connected) {
      if (connected && mounted) {
        _socketService.joinRide(rideId);
        loadChat(silent: true);
      }
    });
  }

  void _handleIncomingSocketMessage(Map<String, dynamic> data) {
    Map<String, dynamic> rawMsg = data;
    if (data['message'] is Map) {
      rawMsg = Map<String, dynamic>.from(data['message'] as Map);
    } else if (data['chatMessage'] is Map) {
      rawMsg = Map<String, dynamic>.from(data['chatMessage'] as Map);
    } else if (data['chat'] is Map) {
      rawMsg = Map<String, dynamic>.from(data['chat'] as Map);
    } else if (data['data'] is Map) {
      final inner = Map<String, dynamic>.from(data['data'] as Map);
      if (inner['message'] is Map) {
        rawMsg = Map<String, dynamic>.from(inner['message'] as Map);
      } else if (inner['chatMessage'] is Map) {
        rawMsg = Map<String, dynamic>.from(inner['chatMessage'] as Map);
      } else if (inner['chat'] is Map) {
        rawMsg = Map<String, dynamic>.from(inner['chat'] as Map);
      } else {
        rawMsg = inner;
      }
    }

    final incomingRideId =
        data['rideId']?.toString() ??
        data['ride_id']?.toString() ??
        rawMsg['rideId']?.toString() ??
        rawMsg['ride_id']?.toString() ??
        '';
    if (incomingRideId.isNotEmpty && incomingRideId != rideId) return;

    final newMsg = ChatMessageModel.fromJson(rawMsg);
    if (newMsg.message.trim().isEmpty) return;

    // Deduplicate by message ID
    if (newMsg.id.isNotEmpty && state.messages.any((m) => m.id == newMsg.id)) {
      return;
    }

    // Check if there is an optimistic temp message matching this text & side
    final tempIndex = state.messages.indexWhere(
      (m) =>
          m.id.startsWith('temp_') &&
          m.message.trim() == newMsg.message.trim() &&
          m.isFromRider == newMsg.isFromRider,
    );

    List<ChatMessageModel> updatedList;
    if (tempIndex != -1) {
      updatedList = List<ChatMessageModel>.from(state.messages);
      updatedList[tempIndex] = newMsg;
    } else {
      updatedList = [...state.messages, newMsg];
    }

    final newUnread = (newMsg.isFromDriver && !_isChatScreenActive)
        ? state.unreadCount + 1
        : state.unreadCount;

    state = state.copyWith(
      messages: updatedList,
      unreadCount: newUnread,
      isDriverTyping: newMsg.isFromDriver ? false : state.isDriverTyping,
    );

    if (newMsg.isFromDriver && _isChatScreenActive) {
      markAsRead();
    }
  }

  void _handleIncomingTyping(Map<String, dynamic> data) {
    final incomingRideId =
        data['rideId']?.toString() ?? data['ride_id']?.toString() ?? '';
    if (incomingRideId.isNotEmpty && incomingRideId != rideId) return;

    // Ignore rider's own typing echoes broadcasted back to the ride room
    final senderRole = (data['senderRole'] ?? data['sender_role'] ?? data['role'])
        ?.toString()
        .trim()
        .toLowerCase();
    if (senderRole == 'rider' ||
        senderRole == 'customer' ||
        senderRole == 'user' ||
        senderRole == 'passenger') {
      return;
    }

    final isTyping = data['isTyping'] == true || data['typing'] == true;
    _typingResetTimer?.cancel();

    if (isTyping) {
      state = state.copyWith(isDriverTyping: true);
      _typingResetTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) {
          state = state.copyWith(isDriverTyping: false);
        }
      });
    } else {
      state = state.copyWith(isDriverTyping: false);
    }
  }

  void _handleIncomingReadReceipt(Map<String, dynamic> data) {
    final incomingRideId =
        data['rideId']?.toString() ?? data['ride_id']?.toString() ?? '';
    if (incomingRideId.isNotEmpty && incomingRideId != rideId) return;

    // Ignore self-echoed read receipts (only mark rider messages read when driver read them)
    final readByRole = (data['readByRole'] ?? data['role'] ?? '').toString().toLowerCase().trim();
    if (readByRole == 'rider' || readByRole == 'customer' || readByRole == 'user') {
      return;
    }

    final updated = state.messages.map((m) {
      if (m.isFromRider && !m.isRead) {
        return m.copyWith(isRead: true);
      }
      return m;
    }).toList();

    state = state.copyWith(messages: updated);
  }

  /// Load or silently refresh chat history & quick replies
  Future<void> loadChat({bool silent = false}) async {
    if (silent && _isRefreshing) return;
    _isRefreshing = true;

    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final response = await _repository.getChatHistory(rideId);
    _isRefreshing = false;

    if (!mounted) return;

    if (response.isSuccess && response.data != null) {
      final history = response.data!;
      final fallbackQuickReplies = history.quickReplies.isNotEmpty
          ? history.quickReplies
          : (state.quickReplies.isNotEmpty
                ? state.quickReplies
                : _defaultQuickReplies);

      // Preserve any in-flight optimistic temp messages that have not yet appeared in server history
      final pendingTempMessages = state.messages.where((m) {
        if (!m.id.startsWith('temp_')) return false;
        final alreadySaved = history.messages.any(
          (serverMsg) =>
              serverMsg.isFromRider == m.isFromRider &&
              serverMsg.message.trim() == m.message.trim(),
        );
        return !alreadySaved;
      }).toList();

      final mergedMessages = [...history.messages, ...pendingTempMessages];

      final hasUnreadDriverMessages =
          mergedMessages.any((m) => m.isFromDriver && !m.isRead);
      final computedUnread = _isChatScreenActive
          ? 0
          : mergedMessages.where((m) => m.isFromDriver && !m.isRead).length;

      state = state.copyWith(
        isLoading: false,
        messages: mergedMessages,
        quickReplies: fallbackQuickReplies,
        canChat: history.canChat,
        unreadCount: computedUnread,
        clearError: true,
      );

      if (_isChatScreenActive && hasUnreadDriverMessages) {
        markAsRead();
      }
    } else if (!silent) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Failed to load chat history.',
        quickReplies:
            state.quickReplies.isNotEmpty ? state.quickReplies : _defaultQuickReplies,
      );
    }
  }

  /// Send message with optimistic UI update and server confirmation
  Future<bool> sendMessage(String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || !state.canChat) return false;

    final tempId = 'temp_${DateTime.now().microsecondsSinceEpoch}';
    final tempMsg = ChatMessageModel(
      id: tempId,
      rideId: rideId,
      senderId: 'rider',
      senderRole: 'rider',
      senderName: 'Me',
      message: cleanText,
      isRead: false,
      createdAt: DateTime.now().toIso8601String(),
    );

    // Optimistically update list
    state = state.copyWith(
      messages: [...state.messages, tempMsg],
      isSending: true,
      clearError: true,
    );

    setTyping(false);

    final response = await _repository.sendMessage(rideId, cleanText);
    if (!mounted) return false;

    if (response.isSuccess && response.data != null) {
      final serverMsg = response.data!;
      final alreadyHasServerId = serverMsg.id.isNotEmpty &&
          state.messages.any((m) => m.id == serverMsg.id && m.id != tempId);
      final hasTemp = state.messages.any((m) => m.id == tempId);

      List<ChatMessageModel> updatedList;
      if (alreadyHasServerId) {
        updatedList = state.messages.where((m) => m.id != tempId).toList();
      } else if (hasTemp) {
        updatedList = state.messages
            .map((m) => m.id == tempId ? serverMsg : m)
            .toList();
      } else {
        updatedList = [...state.messages, serverMsg];
      }

      state = state.copyWith(
        messages: updatedList,
        isSending: false,
        clearError: true,
      );
      return true;
    } else {
      // Revert optimistic message on failure and surface the exact error
      final updatedList =
          state.messages.where((m) => m.id != tempId).toList();
      state = state.copyWith(
        messages: updatedList,
        isSending: false,
        errorMessage: response.message ?? 'Failed to send message.',
      );
      return false;
    }
  }

  /// Emit typing indicator with auto-timeout debounce
  void setTyping(bool isTyping) {
    if (!state.canChat) return;

    if (isTyping) {
      _socketService.sendChatTyping(rideId, true);
      _typingDebounceTimer?.cancel();
      _typingDebounceTimer = Timer(const Duration(seconds: 2), () {
        _socketService.sendChatTyping(rideId, false);
      });
    } else {
      _typingDebounceTimer?.cancel();
      _socketService.sendChatTyping(rideId, false);
    }
  }

  /// Mark chat as read locally and remotely
  Future<void> markAsRead() async {
    state = state.copyWith(unreadCount: 0);
    _socketService.markChatRead(rideId);
    await _repository.markAsRead(rideId);
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _typingSub?.cancel();
    _readSub?.cancel();
    _connSub?.cancel();
    _typingResetTimer?.cancel();
    _typingDebounceTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }
}

final rideChatProvider = StateNotifierProvider.family<RideChatNotifier, RideChatState, String>((ref, rideId) {
  final repository = ref.watch(rideChatRepositoryProvider);
  final socketService = ref.watch(socketServiceProvider);
  return RideChatNotifier(repository, socketService, rideId);
});
