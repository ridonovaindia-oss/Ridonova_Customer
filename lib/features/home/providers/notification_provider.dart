import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/notification_model.dart';
import '../data/repositories/ride_repository.dart';

class NotificationState {
  final bool isLoading;
  final bool isMarkingRead;
  final String? errorMessage;
  final List<NotificationModel> notifications;
  final int unreadCount;
  final String selectedFilter; // 'all', 'ride', 'promo'

  const NotificationState({
    this.isLoading = false,
    this.isMarkingRead = false,
    this.errorMessage,
    this.notifications = const [],
    this.unreadCount = 0,
    this.selectedFilter = 'all',
  });

  NotificationState copyWith({
    bool? isLoading,
    bool? isMarkingRead,
    String? errorMessage,
    bool clearError = false,
    List<NotificationModel>? notifications,
    int? unreadCount,
    String? selectedFilter,
  }) {
    return NotificationState(
      isLoading: isLoading ?? this.isLoading,
      isMarkingRead: isMarkingRead ?? this.isMarkingRead,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      selectedFilter: selectedFilter ?? this.selectedFilter,
    );
  }

  List<NotificationModel> get filteredNotifications {
    if (selectedFilter == 'ride') {
      return notifications.where((n) => n.category == 'ride').toList();
    } else if (selectedFilter == 'promo') {
      return notifications.where((n) => n.category == 'promo').toList();
    }
    return notifications;
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  final RideRepository _repository;

  NotificationNotifier(this._repository) : super(const NotificationState()) {
    fetchNotifications();
  }

  Future<void> fetchNotifications({bool refresh = false}) async {
    if (!refresh && state.notifications.isEmpty) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final response = await _repository.getNotifications();
    if (response.isSuccess && response.data != null) {
      final data = response.data!;
      state = state.copyWith(
        isLoading: false,
        notifications: data.notifications,
        unreadCount: data.unreadCount,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Failed to load notifications',
      );
    }
  }

  void setFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Future<void> markAsRead(String id) async {
    // Optimistic update
    final updatedList = state.notifications.map((n) {
      if (n.id == id) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();

    final newUnread = updatedList.where((n) => !n.isRead).length;
    state = state.copyWith(notifications: updatedList, unreadCount: newUnread);

    await _repository.markNotificationAsRead(id);
  }

  Future<void> markAllAsRead() async {
    if (state.notifications.isEmpty || !state.notifications.any((n) => !n.isRead)) {
      return;
    }

    // Optimistic update
    final updatedList = state.notifications.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(
      isMarkingRead: true,
      notifications: updatedList,
      unreadCount: 0,
    );

    final response = await _repository.markAllNotificationsAsRead();
    state = state.copyWith(isMarkingRead: false);
    if (!response.isSuccess) {
      // Re-fetch to sync
      fetchNotifications(refresh: true);
    }
  }
}

final notificationProvider = StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  final repository = ref.watch(rideRepositoryProvider);
  return NotificationNotifier(repository);
});
