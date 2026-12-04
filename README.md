
1. The ASCII project tree at the bottom wasn't closed with a closing `````, so the sections after it lost Markdown headings (`##`) and code blocks.
2. `git clone [https://github.com/](https://github.com/VirajTambare1204/Rent-Management.git` has a broken Markdown link inside the command—it should just be `git clone https://github.com/VirajTambare1204/Rent-Management.git`.
3. The `### Quick Tip Before Committing` note at the bottom got cut off mid-sentence.

Here is the cleaned-up, properly formatted `README.md` ready to paste:

```markdown
# Rent Manager (`rent_manager_app`)

A cross-platform property, tenant, utility, and rent management mobile application built with Flutter and Firebase, designed to simplify day-to-day rental operations for property owners and tenants with an English and Marathi interface.

---

## Key Features

### 1. Authentication & Role-Based Routing
- Owner vs. Tenant Login: Dedicated role selection (`Owner` or `Tenant`) backed by Firebase Phone Authentication.
- Self-Service Owner Onboarding: New owners can enter their name and mobile number, verify via OTP, and automatically initialize their `owner` profile in Cloud Firestore.
- Protected Tenant Access: Tenants authenticate with their registered mobile number after being onboarded by a property owner.
- Bilingual Support: Instant toggle between English and Marathi (`मराठी`) across dashboards, dialogs, alerts, and utility workflows.

### 2. Properties, Flats & Rental Agreements
- Property & Flat CRUD: Add, view, edit, and delete buildings/properties and individual flats with safety confirmation modals.
- Tenant Onboarding & Vacating: Assign tenants to flats with monthly rent (`baseRent`), security deposit, annual rent hike percentage, lock-in period (months), renewal date, and advance wallet balance.
- Advance Wallet & Bulk Rent: Add advance/bulk rent credits directly to an agreement's wallet balance.
- Renewal Alerts: Automatic 30-, 15-, and 5-day (plus expired) agreement renewal warnings and session pop-ups.

### 3. Billing, OCR Scanning & UPI Receipt Approvals
- Previous-Month Billing Cycle: Displays dues for the prior billing month so tenants and owners have clear monthly visibility.
- ML Kit OCR Light Bill Scanner: Scan electricity/light bills using Google ML Kit text recognition (`google_mlkit_text_recognition`) to extract bill figures and assign charges.
- Tenant Payment Submissions: Tenants can select payment type (`Total`, `Rent`, `Light`, `Water`, or `Maintenance`), enter the amount paid, pick a compressed UPI screenshot (`image_picker`), and submit for owner approval.
- Zero-Cost Receipt Storage: Compressed images are stored as Base64 strings inside Firestore documents rather than using paid Cloud Storage buckets, keeping the app usable on Firebase's free Spark tier.
- Owner Approval Flow & Transaction History: Owners can review pending receipts, approve or reject payments, view full-size receipts, and inspect per-flat transaction history.

### 4. Water Tanker Manager
- Tanker Logging: Record tanker date, capacity in liters, and total cost per property.
- Flexible Cost Splitting: Split tanker costs across Equal (All Occupied Flats), Selected Flats Only (Equal), or Custom Ratio / Weight with a live ₹ share preview per flat.
- Tenant-Paid Reimbursement Modes: When a tenant pays for a tanker, reimburse them either by auto-crediting their Advance Wallet (default) or tracking the balance under "Owner Owes Tenant" with a one-tap settlement action.

### 5. Maintenance Log
- Expense Tracking: Log building-wide (common area) or flat-specific maintenance work, vendor/worker name, date, amount, and who paid.
- Optional Tenant Billing: Optionally add flat-specific owner-paid maintenance costs directly to that tenant's pending dues.

### 6. Analytics & Smooth UI Animations
- Interactive Charts (`fl_chart`):
  - Owner Dashboard: Animated Rent Collection Goal Ring and an interactive Pie Chart (tap slices to highlight amounts) covering collected rent, pending rent, water tankers, and maintenance.
  - Tenant Dashboard: Animated Payment Progress Ring and dues breakdown visualization.
- Smooth Entrance Animations: Custom `FadeSlideIn` and animated progress indicators for a responsive UI.

---

## Tech Stack

- Framework: Flutter (Dart)
- Backend & Auth: Firebase Authentication, Cloud Firestore
- OCR & Media: Google ML Kit Text Recognition, `image_picker`
- Charts & Utilities: `fl_chart`, `url_launcher`

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point & Firebase initialization
├── models/
│   └── app_models.dart           # Property, Flat, Agreement, Transaction, WaterTanker, Maintenance models
├── services/
│   └── firestore_service.dart    # Firestore streams, batch writes, billing & settlement logic
├── screens/
│   ├── auth_wrapper.dart         # Auth state & role-based routing
│   ├── login_screen.dart         # Owner/Tenant login & new owner OTP onboarding
│   ├── owner_dashboard.dart      # Analytics, alerts, drawer navigation & property management
│   ├── property_detail_screen.dart
│   ├── flat_detail_screen.dart   # Agreement details, wallet, vacating & transaction receipts
│   ├── tenant_dashboard.dart     # Previous-month dues, payment submission & analytics
│   ├── approvals_screen.dart     # Pending receipt review & approval
│   ├── ocr_scanner_screen.dart   # ML Kit OCR bill scanning
│   ├── water_tanker_screen.dart  # Water tanker splitting & settlements
│   └── maintenance_screen.dart   # Maintenance expense log
└── widgets/
    └── dashboard_charts.dart     # Collection goal rings, pie charts & animations

```

---

## Firebase Spark Plan & Real SMS OTP Setup

* Current Free-Tier Behavior (Spark Plan): Sending real SMS OTPs to arbitrary unconfigured phone numbers in Firebase Authentication requires linking a Google Cloud Billing account (Blaze plan). On the free Spark plan without billing enabled, attempting to send SMS to a new unconfigured number can trigger a `[ BILLING_NOT_ENABLED ]` error.
* Testing Without Billing: Add test phone numbers and fixed 6-digit verification codes under Firebase Console -> Authentication -> Sign-in method -> Phone -> Phone numbers for testing.
* Enabling Live SMS OTPs Later:
1. Link a Google Cloud Billing account to your Firebase project (upgrade to the Blaze plan).
2. Add your Android app's SHA-1 and SHA-256 signing fingerprints in Firebase Console -> Project Settings -> General, then download and replace `android/app/google-services.json` (or run `flutterfire configure`).
3. Enable the Google Play Integrity API in Google Cloud Console.
4. Remove test-only numbers from Phone numbers for testing before testing live SMS delivery on those numbers.



---

## Getting Started (For Developers)

1. Clone the repository:
```bash
git clone https://github.com/VirajTambare1204/Rent-Management.git
cd rent_manager_app

```


2. Install dependencies:
```bash
flutter pub get

```


3. Configure Firebase:
* Create a Firebase project and enable Phone sign-in under Authentication and Cloud Firestore.
* Place `android/app/google-services.json` (and run `flutterfire configure` if generating `lib/firebase_options.dart`).


4. Run the app:
```bash
flutter run



## Installing the Prebuilt APK (For End Users)

1. Go to the Releases section of this repository and download `app-release.apk`.
2. Transfer `app-release.apk` to your Android device and tap it to install (enable Install from unknown sources if prompted by Android).
3. Open Rent Manager, choose Owner or Tenant, and sign in.

---

## Release & Update Workflow

When publishing a new version:

1. Increment `version` in `pubspec.yaml` (for example, `1.0.0+1` -> `1.1.0+2`).
2. Update `README.md` and `CHANGELOG.md`.
3. Build the release APK:
```bash
flutter build apk --release


