# Changelog

All notable changes to Rent Manager (`rent_manager_app`) are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and uses semantic versioning aligned with `pubspec.yaml`.

---

## [Unreleased]
### Planned for v1.1.0+2
- Tenant Profile module: ID proof upload (compressed Base64 storage) with owner document viewer.
- Tenant family details tracking (total members, member names, gender breakdown, and age groups: adults, seniors, and children).

---

## [1.0.0+1] - 2026-12-04

### Added
- Authentication & Role Routing:
  - Owner vs. Tenant role selector on the login screen backed by Firebase Phone Authentication.
  - Self-service Owner onboarding (new owners enter name + mobile number, verify via OTP, and auto-create an `owner` profile in Cloud Firestore).
  - Protected Tenant login restricted to mobile numbers onboarded by a property owner.
- Bilingual Interface: Instant English and Marathi (`मराठी`) language toggle across Owner and Tenant dashboards, dialogs, alerts, and utility screens.
- Property, Flat & Agreement Management:
  - Full CRUD for buildings/properties and flats with warning confirmation dialogs before edits or deletions.
  - Tenant onboarding and vacating flows with monthly rent, security deposit, annual rent hike percentage, lock-in period, renewal date, and advance wallet balance.
  - Add Advance / Bulk Rent credit directly to a tenant's agreement wallet.
  - Automated 30-day, 15-day, and 5-day (plus expired) agreement renewal alerts and session pop-ups.
- Billing, OCR & Receipt Approvals:
  - Previous-month billing cycle display on the Tenant Dashboard.
  - Google ML Kit OCR light bill scanner (`google_mlkit_text_recognition`) to extract electricity bill amounts.
  - Tenant payment submission dialog supporting `Total`, `Rent`, `Light`, `Water`, and `Maintenance` with compressed UPI screenshot uploads (`image_picker`) stored as Base64 strings in Firestore (zero Cloud Storage cost).
  - Owner approval queue (`ApprovalsScreen`) and per-flat transaction history with full-size receipt previews.
- Water Tanker Manager:
  - Log tanker date, capacity (liters), and total cost per property.
  - Three cost-splitting modes: Equal (All Occupied Flats), Selected Flats Only (Equal), and Custom Ratio with live ₹ share previews.
  - Tenant-paid reimbursement modes: Auto-Credit Advance Wallet (default) or track separately as "Owner Owes Tenant" with one-tap settlement.
- Maintenance Log:
  - Track common-area or flat-specific repairs, worker/vendor details, date, amount, and payer, with an option to add flat-specific costs to the tenant's pending dues.
- Dashboard Analytics & UI Animations:
  - Animated Rent Collection Goal Ring and interactive `fl_chart` Pie Chart on the Owner Dashboard.
  - Animated Payment Progress Ring and dues breakdown chart on the Tenant Dashboard.
  - Custom `FadeSlideIn` entrance animations across dashboard cards.
- Android Release Build:
  - Configured ProGuard rules (`android/app/proguard-rules.pro`) for ML Kit text recognition and generated `app-release.apk`.

### Known Notes
- Firebase Spark Plan OTP: Live SMS OTP delivery to arbitrary phone numbers requires linking a Google Cloud Billing account (Blaze plan). On the free Spark plan, sign-in works using test phone numbers configured in Firebase Console.