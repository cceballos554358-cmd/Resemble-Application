# Changelog

## 2026-12-13

- Fixed payment confirmation dialog controller disposal (`_RecordPaymentDialog` owns and disposes its `TextEditingController` in `State.dispose`) and made the cash payment method check in `ReservationRepository.confirmPaymentReceived` case-insensitive/tolerant of unset legacy values.
- Affected: `lib/views/business_owner/reservations_view.dart`, `lib/repositories/reservation_repository.dart`.
- Validation: `flutter analyze` on both modified files reported no issues; `flutter test --no-pub` passed all 33 tests.
- Fixed `ReservationView` compile errors, enforced walk-in store pickup with Cash-only payment selection and a "Currently Unavailable" warning that blocks GCash submission, preserved business identity (`businessId`, `businessName`) during chat sends, and added an in-app `ReceiptView` accessible via "View Receipt" in `BookingsView`.
- Affected: `lib/views/customer/reservation_view.dart`, `lib/repositories/message_repository.dart`, `lib/views/customer/receipt_view.dart`, `lib/views/customer/bookings_view.dart`.
- Validation: targeted `flutter analyze` on the 4 modified files reported 0 errors (2 pre-existing `info` items in `bookings_view.dart`); `flutter test --no-pub` passed all 33 tests.
- Fixed blocked chat sends and read receipts by permitting only validated message metadata, recipient unread-count increments, and each participant's own read marker; added coverage for separate customer conversations across business owners.
- Completed the manual payment path: Cash selection is saved, owners can verify submitted proof or record cash/remaining-balance collections, and each received amount is written to the transaction ledger with method, reference, status, date, and reservation details. Improved payment guidance and transaction-history readability.
- Affected: `firestore.rules`, `lib/repositories/message_repository.dart`, `lib/repositories/reservation_repository.dart`, `lib/controllers/reservation_controller.dart`, `lib/providers/reservation_provider.dart`, `lib/views/customer/payment_view.dart`, `lib/views/business_owner/reservations_view.dart`, `lib/views/business_owner/reports_view.dart`, `test/message_controller_test.dart`, `test/reservation_workflow_test.dart`.
- Validation: all 33 Flutter tests passed; targeted `flutter analyze` reported no issues; Firestore emulator started and compiled the rules; `flutter build apk --debug` succeeded.

## 2026-12-08

- Completed booking-rule integration: added owner-managed store/payment/delivery settings, city/province zone matching, unavailable-payment guards, manual proof uploads, expiring reservation holds, local renter reminders, in-app owner alerts, and owner-only audit records. Added app lifecycle expiry checks and documented FCM as future work.
- Resolved `flutter_local_notifications` 22.3.3 and `permission_handler` 12.0.3, the newest versions compatible with the installed Android SDK; enabled core library desugaring required by scheduled notifications.
- Affected: `pubspec.yaml`, `pubspec.lock`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `firestore.rules`, `README.md`, `lib/app.dart`, `lib/controllers/reservation_controller.dart`, `lib/models/reservation_model.dart`, `lib/models/store_settings_model.dart`, `lib/providers/inventory_provider.dart`, `lib/providers/reservation_provider.dart`, `lib/providers/store_settings_provider.dart`, `lib/repositories/reservation_repository.dart`, `lib/repositories/store_settings_repository.dart`, `lib/services/expiry_monitor_service.dart`, `lib/services/local_notification_service.dart`, `lib/services/secure_session_service.dart`, `lib/views/business_owner/business_main_shell.dart`, `lib/views/business_owner/reservations_view.dart`, `lib/views/business_owner/store_settings_view.dart`, `lib/views/customer/payment_view.dart`, `lib/views/customer/profile_view.dart`, `lib/views/customer/reservation_view.dart`, `test/reservation_provider_test.dart`, `test/store_settings_model_test.dart`.
- Validation: `flutter pub get` succeeded; targeted `flutter analyze` passed; `flutter test --no-pub` passed all 31 tests; `flutter build apk --debug` succeeded. The Firestore emulator confirmed unauthenticated reservation listing is denied; role-specific read/write scenarios still need dedicated rule tests.

- Updated the existing Dark Mode palette to plum and mauve across shared customer/owner UI, including surfaces, navigation, inputs, text, buttons, logo gradients, dialogs, tables, filters, and selected states. Light styling and saved System/Light/Dark preferences remain unchanged.
- Affected: `lib/theme/colors.dart`, `lib/theme/app_theme.dart`, `lib/views/shared/widgets/resemble_logo.dart`, `lib/views/shared/widgets/category_chip.dart`, `lib/views/customer/bookings_view.dart`, `lib/views/customer/costume_details_view.dart`, `lib/views/customer/reservation_view.dart`, `lib/views/business_owner/reservations_view.dart`, `test/app_theme_test.dart`.
- Validation: all 27 tests passed; targeted analysis found no errors (7 informational diagnostics), and the debug APK built successfully. No dedicated Admin dashboard/view files are present in this checkout; shared dark Material themes now cover tables and dialogs.
- Extended the Figma plum-navy palette across customer, authentication/onboarding, and business-owner/admin screens. Replaced remaining fixed light card and page surfaces, removed duplicated home/category colors, and made the dark component theme use the shared palette tokens.
- Affected: `lib/theme/app_theme.dart`, `lib/theme/colors.dart`, `lib/views/**/*.dart`, `test/app_theme_test.dart`.
- Validation: `flutter test --no-pub` passed all 24 tests; `flutter analyze lib/views lib/theme test/app_theme_test.dart` reported no errors and 46 info-level diagnostics. Emulator launch was attempted, but the Medium Phone emulator remained offline.
- Fixed the mixed light/dark customer home screenshot by making the home scaffold, search surface, category chips, costume cards, and navigation colors follow the active theme; deferred customer/business stream bindings until after the first frame to avoid startup provider notifications during build.
- Affected: `lib/views/customer/home_view.dart`, `lib/views/shared/widgets/costume_card.dart`, `lib/views/shared/widgets/category_chip.dart`, `lib/views/customer/customer_main_shell.dart`, `lib/views/business_owner/business_main_shell.dart`.
- Validation: theme and app smoke tests passed; shell widget tests passed; targeted analysis found no errors; hot restart succeeded with no runtime errors.
- Replaced the dark theme with the supplied Figma plum-navy schema: `#101018` background, `#181020` surfaces, `#201828` cards, `#302038` borders, and mauve-pink actions.
- Affected: `lib/theme/app_theme.dart`, `test/app_theme_test.dart`.
- Validation: Figma-derived dark theme test passed.
- Added persisted System, Light, and Dark theme preferences, a dark color scheme, profile photo upload/change support, unread message badges, and unread booking-response badges for customer and owner navigation.
- Affected: `lib/app.dart`, `lib/theme/app_theme.dart`, `lib/providers/theme_provider.dart`, `lib/providers/auth_provider.dart`, `lib/views/customer/profile_view.dart`, `lib/models/conversation_model.dart`, `lib/repositories/message_repository.dart`, `lib/providers/message_provider.dart`, `lib/controllers/message_controller.dart`, `lib/providers/reservation_provider.dart`, `lib/views/customer/customer_main_shell.dart`, `lib/views/business_owner/business_main_shell.dart`, `test/business_owner_settings_test.dart`.
- Validation: targeted theme, booking, messaging, profile settings, and widget tests passed; targeted `flutter analyze` reported no errors and only existing/preferred-style informational diagnostics.

## 2026-12-07

- Added a complementary terracotta accent for primary button fills and pressed states, retained violet for secondary/navigation controls, and used the accent in the logo wordmark.
- Affected: `lib/theme/colors.dart`, `lib/theme/app_theme.dart`, `lib/views/shared/widgets/resemble_logo.dart`, `test/app_theme_test.dart`.
- Validation: theme interaction test passed; targeted analysis passed; white text on the accent passes 4.5:1 contrast.
- Added a business-owner report PDF export with live revenue, reservation, inventory, popular costume, and transaction data; it opens the platform print/save preview and reports export errors in the UI.
- Affected: `pubspec.yaml`, `pubspec.lock`, `lib/services/report_pdf_service.dart`, `lib/views/business_owner/reports_view.dart`, `test/report_pdf_service_test.dart`.
- Validation: focused PDF tests and targeted analysis passed.
- Removed the undeclared `resemble_r_purple.svg` asset entry; the business-owner logo already uses the available PNG asset.
- Affected: `pubspec.yaml`.
- Validation: focused tests passed with normal asset bundling; `flutter build apk --debug` passed.
- Applied an initial Figma-board alignment to the customer home and business-owner flows: updated screen copy, made Reports a primary owner tab, and kept owner settings available from the dashboard.
- Affected: `lib/views/customer/home_view.dart`, `lib/views/business_owner/business_main_shell.dart`, `lib/views/business_owner/dashboard_view.dart`, `lib/views/business_owner/inventory_view.dart`.
- Validation: targeted `flutter analyze` and all 22 tests passed.

## 2026-12-02

- Fixed the shell animation feedback loop that redirected distant tab selections to intermediate pages, leaving content partially shifted. Tab selection now stays on the tapped destination; the paged content continues to preserve inactive screen state.
- Replaced the Business Owner Reports navigation slot with Profile/Settings while keeping reports reachable from the dashboard. The customer and owner shells continue to use full-width page content with their existing consistent screen padding.
- Completed customer-to-business messaging from Costume Details, with sign-in gating for guests, existing-conversation reuse, deterministic conversation IDs, costume context, owner/customer profiles, live chat streams, message validation, send/loading/error states, and preview timestamps.
- Kept the existing `conversations/{id}/messages/{id}` Firestore structure. New conversation documents include `businessOwnerId` and optional profile image fields; older `biz_<uid>` conversations remain readable. Tightened Firestore rules for customer creation, business ownership, participant-only reads, immutable membership, and validated message sender/receiver/content/timestamps.
- Affected: `firestore.rules`; `lib/controllers/message_controller.dart`; `lib/models/conversation_model.dart`; `lib/providers/message_provider.dart`; `lib/repositories/message_repository.dart`; `lib/services/messaging_service.dart`; `lib/views/business_owner/business_main_shell.dart`, `business_messages_view.dart`, `dashboard_view.dart`; `lib/views/customer/chat_detail_view.dart`, `costume_details_view.dart`, `messages_view.dart`; `lib/views/shared/widgets/smooth_tab_view.dart`; `test/message_controller_test.dart`; `test/smooth_tab_view_test.dart`.
- Validation: all 19 tests in `flutter test --no-pub` passed; `flutter build apk --debug` passed; `flutter analyze` reported 23 info-level diagnostics and no errors. Local Auth/Firestore emulator checks passed for customer/owner list queries and replies, conversation creation/access, denial of unrelated conversation/message reads and sends, and immutable membership. No physical device UI test was run.
- Added a business-owner settings entry for account and business profiles, sign-out, onboarding preferences, and clear availability notes for unsupported theme and notification settings.
- Guarded reservation status changes against stale states and made pickup/return status and stock updates atomic; reused reservation request IDs to prevent duplicate records on retries.
- Corrected owner/customer reservation filters and verified the supported lifecycle: Pending → Approved/Rejected, Approved → Ready for Pickup → Active → Returned, and Pending → Cancelled.
- Validation: focused and full `flutter test --no-pub` passed; `flutter build apk --debug` passed. `flutter analyze` reported 24 informational diagnostics and no errors. Host DNS and TCP 443 to Firestore resolved, but no Android device/emulator was connected for device-side DNS verification.
- Removed duplicate costume-creation entry points from inventory and clarified the remaining action.
- Clarified that customer reservations require sign-in and remain unconfirmed until boutique approval; added a login action for guests and bound bookings when authentication becomes available.
- Added confirmation dialogs, duplicate-submit protection, and visible success or failure feedback for customer cancellations and business reservation lifecycle actions.
- Validation: `flutter test --no-pub` and `flutter build apk --debug` passed. `flutter analyze` found only existing informational diagnostics, including two deprecated `withOpacity` calls in `inventory_view.dart`.
