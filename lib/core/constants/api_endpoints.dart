/// Centralized class for managing API Base URLs and Endpoints.
///
/// The server origin comes from the build environment:
///   flutter run --dart-define-from-file=env/dev.json
/// (env/*.json is gitignored; copy env/example.json)
class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://admin.ridonova.in',
  );

  // Auth Endpoints
  static const String sendOtp = '/api/auth/send-otp';
  static const String verifyOtp = '/api/auth/verify-otp';
  static const String resendOtp = '/api/auth/resend-otp';
  static const String refreshToken = '/api/auth/refresh-token';
  static const String logout = '/api/auth/logout';

  // User & Profile Endpoints
  static const String profile = '/api/users/me';
  static const String updateProfile = '/api/users/me';
  static const String updateFcmToken = '/api/fcm-token';
  static const String deleteAccount = '/api/rider/account';

  // Unpaid fare of a previous ride
  static const String pendingRidePayment = '/api/rider/rides/pending-payment';

  // Saved Addresses Endpoints
  static const String addresses = '/api/rider/addresses';
  static String addressDetail(String id) => '/api/rider/addresses/$id';

  // 1. Places & Route Endpoints
  static const String placesAutocomplete = '/api/places/autocomplete';
  static const String placesRoute = '/api/places/route';
  static const String nearbyDrivers = '/api/places/nearby-drivers';

  // 2. Fare & Promo Endpoints
  static const String riderFareEstimate = '/api/rider/fareestimate';
  static const String promoValidate = '/api/promo/validate';

  // 3. Booking Endpoints
  static const String riderBookRide = '/api/rider/rides/book';
  static const String riderAdvanceBookRide = '/api/rider/rides/book/advance';

  // 4. Post-Booking & Driver Details
  static const String riderActiveRide = '/api/rider/rides/active';
  static String riderDriverProfile(String rideId) =>
      '/api/rider/rides/$rideId/driver';

  // 5. Plate Verify & OTP
  static String riderVerifyPlate(String rideId) =>
      '/api/rider/rides/$rideId/plate-verify';
  static String riderGetOtp(String rideId) => '/api/rider/rides/$rideId/otp';
  static String riderWaitingDetails(String rideId) =>
      '/api/rider/rides/$rideId/waiting';

  // 6. Cancellation & History Endpoints
  static const String riderCancellationPolicy = '/api/rider/cancellation-policy';
  static String riderCancelPreview(String rideId) =>
      '/api/rider/rides/$rideId/cancel-preview';
  static String riderCancelRide(String rideId) =>
      '/api/rider/rides/$rideId/cancel';
  static const String riderCancelReasons = '/api/rider/cancel-reasons';
  static const String riderRidesHistory = '/api/rider/rides';
  static String riderRideDetails(String rideId) => '/api/rider/rides/$rideId';

  // 7. Spending Summary Endpoint
  static const String riderSpendingSummary = '/api/rider/spending-summary';

  // 8. Favorite Drivers & Rating Endpoints
  static const String riderFavoriteDrivers = '/api/rider/drivers/favorites';
  static String riderFavoriteDriver(String driverId) =>
      '/api/rider/drivers/$driverId/favorite';
  static String riderDriverAvailability(String driverId) =>
      '/api/rider/drivers/$driverId/availability';
  static String riderRateRide(String rideId) => '/api/rider/rides/$rideId/rate';

  // 9. Customer Referral Program Endpoints
  static const String riderReferral = '/api/rider/referral';
  static const String riderReferralApply = '/api/rider/referral/apply';
  static const String riderReferralValidate = '/api/rider/referral/validate';

  // 10. Help, Support & AI Chat Endpoints
  static const String riderSupportCategories = '/api/rider/support/categories';
  static const String riderSupportTickets = '/api/rider/support/tickets';
  static String riderSupportTicketDetail(String id) =>
      '/api/rider/support/tickets/$id';
  static String riderSupportTicketReply(String id) =>
      '/api/rider/support/tickets/$id/reply';
  static const String riderSupportAiChat = '/api/rider/support/ai-chat';

  // 11. Promos & Offers Endpoints
  static const String riderPromosCatalog = '/api/rider/promos';
  static const String riderPromosValidate = '/api/rider/promos/validate';

  // 12. Razorpay Payment, Wallet & Refund Endpoints
  static const String razorpayCreateOrder =
      '/api/rider/payment/razorpay/create-order';
  static const String razorpayVerify = '/api/rider/payment/razorpay/verify';
  static String razorpayStatus(String orderId) =>
      '/api/rider/payment/razorpay/status/$orderId';
  static const String paymentHistory = '/api/rider/payment/history';
  static const String razorpayRefund = '/api/rider/payment/razorpay/refund';

  // Customer Wallet, Top-Up & Cancellation Dues Endpoints
  static const String walletRazorpayCreateOrder =
      '/api/rider/wallet/razorpay/create-order';
  static const String walletRazorpayVerify =
      '/api/rider/wallet/razorpay/verify';
  static const String walletDues = '/api/rider/wallet/dues';
  static const String walletDuesPayWithWallet =
      '/api/rider/wallet/dues/pay-with-wallet';
  static const String walletDuesRazorpayCreateOrder =
      '/api/rider/wallet/dues/create-order';
  static const String walletDuesRazorpayVerify =
      '/api/rider/wallet/dues/verify';
  static const String walletBalance = '/api/rider/wallet';
  static const String walletTransactions = '/api/rider/wallet/transactions';

  // 13. Saved Passengers Endpoints
  static const String riderPassengers = '/api/rider/passengers';
  static String riderPassengerDetail(String id) => '/api/rider/passengers/$id';

  // 13.1 Emergency Contacts & SOS Endpoints
  static const String emergencyContacts = '/api/rider/emergency-contacts';
  static String emergencyContactDetail(String id) =>
      '/api/rider/emergency-contacts/$id';
  static String triggerSos(String rideId) => '/api/rider/rides/$rideId/sos';

  // 13.2 Ride Invoice & Printable Receipt Endpoints
  static String riderInvoice(String rideId) =>
      '/api/rider/rides/$rideId/invoice';
  static String riderInvoiceLink(String rideId) => '/api/rider/rides/$rideId/invoice-link';
  static String riderInvoiceHtml(String rideId) =>
      '$baseUrl/api/rider/rides/$rideId/invoice.html';

  // 13.3 Ride Tip Endpoints (Optional Captain Tipping)
  static String riderTip(String rideId) => '/api/rider/rides/$rideId/tip';
  static String riderTipVerify(String rideId) =>
      '/api/rider/rides/$rideId/tip/verify';

  // 13.4 Lost Item Endpoints (Lost & Found Module)
  static String riderReportLostItem(String rideId) =>
      '/api/rider/rides/$rideId/lost-item';
  static const String riderLostItems = '/api/rider/lost-items';
  static String riderConfirmLostItemReturn(String lostItemId) =>
      '/api/rider/lost-items/$lostItemId/confirm-return';

  // 13.5 In-Ride Live Chat Endpoints (Uber / Rapido Style)
  static String rideChat(String rideId) => '/api/rides/$rideId/chat';
  static String rideChatRead(String rideId) => '/api/rides/$rideId/chat/read';
  static const String rideChatQuickReplies = '/api/rides/chat/quick-replies?role=rider';

  // 14. Notifications Endpoints
  static const String notifications = '/api/notifications';
  static String notificationRead(String id) => '/api/notifications/$id/read';
  static const String notificationsReadAll = '/api/notifications/read-all';

  // Recent Places Endpoints
  static const String recentPlaces = '/api/places/recent';
  static String recentPlaceFavorite(String id) =>
      '/api/places/recent/$id/favorite';
  static String recentPlaceDetail(String id) => '/api/places/recent/$id';

  // Legacy compatibility aliases
  static const String searchLocation = placesAutocomplete;
  static const String calculateFare = riderFareEstimate;
  static const String bookRide = riderBookRide;
  static const String rideStatus = '/api/rides/status';
  static const String cancelRide = '/api/rider/rides/cancel';
  static const String rideHistory = '/api/rides/history';
}
