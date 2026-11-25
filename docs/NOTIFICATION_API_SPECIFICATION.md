# Requirements Document: Firebase Push Notifications & Notifications REST API

## Objective
Implement a complete Notification System for the Ridonova Customer Mobile App. The system must support:
1. Storing in-app notification history in the database.
2. Sending real-time Firebase Push Notifications (FCM v1 HTTP API) to mobile devices.
3. Exposing REST APIs for fetching, filtering, and marking notifications as read.

---

## 1. Firebase Cloud Messaging (FCM) Integration
- Integrate Firebase Admin SDK (`firebase-admin` for Node.js / Python / Java / Laravel).
- Register and save device FCM tokens per user when they log in.
- Send FCM Push Notifications for key triggers (Ride updates, Offers, Safety alerts).

### FCM Payload Structure
Every FCM message must contain both `notification` and custom `data` payloads:

```json
{
  "message": {
    "token": "<USER_FCM_TOKEN>",
    "notification": {
      "title": "Captain Arrived! 🚗",
      "body": "Rahul Sharma has arrived at your pickup location."
    },
    "data": {
      "click_action": "FLUTTER_NOTIFICATION_CLICK",
      "type": "RIDE_UPDATE",
      "category": "ride",
      "rideId": "65b214a9c...",
      "notificationId": "65c92f1b..."
    }
  }
}
```

---

## 2. Database Schema (`notifications` collection / table)
Fields required in database:
- `_id` / `id` (String / ObjectId)
- `userId` (String / Ref User ID)
- `title` (String, required)
- `message` (String, required)
- `category` (Enum: `ride` | `promo` | `system`)
- `isRead` (Boolean, default: `false`)
- `dataPayload` (Object / JSON, optional: `{ "rideId": "...", "couponCode": "..." }`)
- `createdAt` (Timestamp)
- `updatedAt` (Timestamp)

---

## 3. Database Schema (`users` FCM Token field)
Add `fcmToken` and `deviceType` fields to the `users` collection/table:
- `fcmToken` (String, optional)
- `deviceType` (Enum: `android` | `ios`, optional)

---

## 4. REST API Endpoints Specification

### A. Register / Update FCM Token
- **Endpoint**: `POST /api/users/fcm-token`
- **Headers**: `Authorization: Bearer <JWT_TOKEN>`
- **Request Body**:
```json
{
  "fcmToken": "eXz8kL92mNO...",
  "deviceType": "android"
}
```
- **Response**: `200 OK`
```json
{
  "success": true,
  "message": "FCM Token registered successfully"
}
```

---

### B. Get Notifications List (Paginated & Filtered)
- **Endpoint**: `GET /api/notifications`
- **Headers**: `Authorization: Bearer <JWT_TOKEN>`
- **Query Params**:
  - `page` (optional, default: 1)
  - `limit` (optional, default: 20)
  - `category` (optional: `all` | `ride` | `promo` | `system`)
- **Response**: `200 OK`
```json
{
  "success": true,
  "message": "Notifications fetched successfully",
  "data": {
    "unreadCount": 2,
    "totalCount": 15,
    "notifications": [
      {
        "id": "65c92f1b10a2b3c4d5e6f7a8",
        "title": "Welcome to Ridonova!",
        "message": "Get 20% off on your first 3 rides with code FIRST20.",
        "category": "promo",
        "isRead": false,
        "createdAt": "2025-02-21T10:30:00.000Z",
        "dataPayload": {
          "promoCode": "FIRST20"
        }
      },
      {
        "id": "65c92f1b10a2b3c4d5e6f7a9",
        "title": "Ride Completed",
        "message": "Your trip to Tech Park has been completed successfully.",
        "category": "ride",
        "isRead": true,
        "createdAt": "2025-02-20T18:15:00.000Z",
        "dataPayload": {
          "rideId": "65b214a9c"
        }
      }
    ]
  }
}
```

---

### C. Mark Single Notification as Read
- **Endpoint**: `PATCH /api/notifications/:id/read`
- **Headers**: `Authorization: Bearer <JWT_TOKEN>`
- **Response**: `200 OK`
```json
{
  "success": true,
  "message": "Notification marked as read"
}
```

---

### D. Mark All Notifications as Read
- **Endpoint**: `PUT /api/notifications/read-all`
- **Headers**: `Authorization: Bearer <JWT_TOKEN>`
- **Response**: `200 OK`
```json
{
  "success": true,
  "message": "All notifications marked as read"
}
```

---

## 5. Automatic Trigger Events Matrix

| Event | Category | Push Notification Title | Message Example |
| :--- | :--- | :--- | :--- |
| **Captain Assigned** | `ride` | Captain Assigned 🚕 | `[Captain Name] has accepted your ride request.` |
| **Captain Arrived** | `ride` | Captain Arrived 📍 | `Your driver is waiting at the pickup location.` |
| **Trip Started** | `ride` | Trip Started 🏁 | `Your trip to [Destination] has started. Have a safe journey!` |
| **Trip Completed** | `ride` | Trip Completed 🎉 | `You have arrived at [Destination]. Total fare: ₹[Amount].` |
| **Ride Cancelled** | `ride` | Ride Cancelled ❌ | `Your ride was cancelled by the driver/system.` |
| **Promotions** | `promo` | Special Discount Offer 🎁 | `Get flat ₹50 OFF on your next ride today!` |
