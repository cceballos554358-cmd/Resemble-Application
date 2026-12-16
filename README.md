# resemble

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Notifications

Bookings keep in-app notification records and use local device notifications for expiry and return reminders. Push notifications to another device while the app is closed require FCM with Cloud Functions; that is a future plan, not part of this implementation. Notification delivery is kept behind a service boundary so an FCM adapter can be added later without changing booking flows.
