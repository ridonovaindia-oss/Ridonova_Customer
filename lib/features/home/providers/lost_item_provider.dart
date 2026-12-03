import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/socket_service.dart';
import '../data/models/lost_item_model.dart';
import '../data/repositories/lost_item_repository.dart';

class LostItemState {
  final List<LostItemModel> items;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  const LostItemState({
    this.items = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  LostItemState copyWith({
    List<LostItemModel>? items,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return LostItemState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

class LostItemNotifier extends StateNotifier<LostItemState> {
  final LostItemRepository _repository;
  final SocketService _socketService;
  StreamSubscription? _socketSubscription;

  LostItemNotifier(this._repository, this._socketService) : super(const LostItemState()) {
    _initSocketSubscription();
    loadLostItems();
  }

  void _initSocketSubscription() {
    _socketSubscription = _socketService.lostItemUpdates.listen((data) {
      handleSocketUpdate(data);
    });
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    super.dispose();
  }

  /// Fetch all lost item reports submitted by the rider
  Future<void> loadLostItems() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final response = await _repository.getLostItems();
    if (response.isSuccess && response.data != null) {
      state = state.copyWith(
        isLoading: false,
        items: response.data!,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: response.message ?? 'Failed to load reported lost items',
      );
    }
  }

  /// Submit a new lost item report on a completed ride
  Future<bool> reportLostItem({
    required String rideId,
    required String description,
    String? category,
    String? contactPhone,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true);
    final response = await _repository.reportLostItem(
      rideId: rideId,
      description: description,
      category: category,
      contactPhone: contactPhone,
    );

    if (response.isSuccess && response.data != null) {
      final newItem = response.data!;
      final updatedList = [
        newItem,
        ...state.items.where((item) => item.id != newItem.id && item.rideId != newItem.rideId),
      ];
      state = state.copyWith(
        isSubmitting: false,
        items: updatedList,
        successMessage: response.message ?? 'Lost item reported successfully. Captain has been alerted.',
      );
      return true;
    } else {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: response.message ?? 'Failed to report lost item.',
      );
      return false;
    }
  }

  /// Confirm receipt of a found lost item to close pending handover
  Future<bool> confirmItemReturned({
    required String lostItemId,
    String? note,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true);
    final response = await _repository.confirmItemReturned(
      lostItemId: lostItemId,
      note: note,
    );

    if (response.isSuccess) {
      final nowIso = DateTime.now().toIso8601String();
      final updatedList = state.items.map((item) {
        if (item.id == lostItemId) {
          return item.copyWith(
            status: LostItemStatus.returned,
            driverFound: true,
            updatedAt: nowIso,
          );
        }
        return item;
      }).toList();

      state = state.copyWith(
        isSubmitting: false,
        items: updatedList,
        successMessage: response.message ?? 'Item marked as received! Handover closed.',
      );
      return true;
    } else {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: response.message ?? 'Could not confirm item return.',
      );
      return false;
    }
  }

  /// Real-time resolution socket updates from Captain (`lost_item:updated`)
  void handleSocketUpdate(Map<String, dynamic> data) {
    final itemId = data['id']?.toString() ?? data['lostItemId']?.toString() ?? '';
    final rideId = data['rideId']?.toString() ?? '';

    if (itemId.isEmpty && rideId.isEmpty) return;

    final index = state.items.indexWhere((item) =>
        (itemId.isNotEmpty && item.id == itemId) ||
        (rideId.isNotEmpty && item.rideId == rideId));

    if (index != -1) {
      final existing = state.items[index];
      final updatedStatus = data['status'] != null
          ? LostItemStatus.fromString(data['status'].toString())
          : existing.status;
      final updatedDriverFound = data['driverFound'] == true ||
          data['found'] == true ||
          data['status'] == 'driver_found' ||
          existing.driverFound;

      final updatedItem = existing.copyWith(
        status: updatedStatus,
        driverFound: updatedDriverFound,
        driverNote: data['driverNote']?.toString() ?? existing.driverNote,
        adminNote: data['adminNote']?.toString() ?? existing.adminNote,
        updatedAt: data['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
      );

      final updatedList = List<LostItemModel>.from(state.items);
      updatedList[index] = updatedItem;
      state = state.copyWith(items: updatedList);
    } else {
      loadLostItems();
    }
  }
}

final lostItemProvider = StateNotifierProvider<LostItemNotifier, LostItemState>((ref) {
  final repository = ref.watch(lostItemRepositoryProvider);
  final socketService = ref.watch(socketServiceProvider);
  return LostItemNotifier(repository, socketService);
});
