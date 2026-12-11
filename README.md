# Finzy — Offline Personal Expense Manager

**Finzy** is a 100% offline, local-first personal finance and expense tracking app built with **Flutter (Dart)** for **Android** and **iOS**. All financial records live strictly on the device in a local SQLite database with zero backend servers or cloud dependencies.

---

## Key Features

- **100% Offline & Local-First (SQLite WAL + Indexed)**: Powered by `sqflite` in `WAL` journal mode with B-tree indexes and SQL `SUM`/`GROUP BY` aggregations for smooth performance on low-end devices.
- **First-Launch Profile & Opening Balance**: Enter your name and starting/opening balance on first launch (e.g., start mid-month on the 17th with your current balance without logging earlier transactions).
- **Multi-Account Wallets, Quick Templates & Trip Tags**: Separate balances for `Bank Account`, `Cash in Hand`, `Credit Card`, and custom wallets; 1-Tap Quick Log expense templates; and Trip/Event tags (`Goa Trip`, `Home Renovation`) for isolated event tracking.
- **Monthly Category Budgets & Safe-to-Spend Today**: Set category limits with color-coded progress bars, automatic 80%/100% local alerts, and a daily Safe-to-Spend allowance calculator.
- **Savings Goals & Lending Tracker**: Piggy-bank savings goals with contribution tracking, plus an offline Lending & Borrowing ledger (`Lent` / `Borrowed`) with due dates and one-tap Settle.
- **OTTs, EMIs, Card Bills & Warranty Alerts**: Track recurring OTT subscriptions, monthly EMIs, credit card bill due dates, and product warranty expirations with offline 9:00 AM scheduled notifications (`flutter_local_notifications` + `timezone`).
- **Receipt Photo Attachment & Monthly PDF Reports**: Attach receipt images locally (`file_picker`) and export bank-statement-style Monthly PDF Reports (`pdf` + `share_plus`), CSVs, and full JSON/SQLite backups.
- **Security & Gradient Themes**: 4-digit SHA-256 PIN Lock with optional Fingerprint / Face ID (`local_auth`), plus 4 bright gradient theme presets.
- **Indian Rupee (`en_IN`) Formatting**: Native Indian numbering (`₹1,25,000`) via `intl`.

---

## 6-Screen Architecture

| # | Screen | Highlights |
|---|---|---|
| 1 | **Home Dashboard** | Gradient `Total Balance` card (`Income − Expense`), pastel Income & Expense summary cards, `All / Today / Week / Month / Custom` quick filters, and Recent 10 Transactions |
| 2 | **Analytics & Insights** | Period selector, interactive `fl_chart` category Donut chart with `Total Spent` center label, 5-month `Income vs Expense` Bar chart, and Top Spending Category progress bars |
| 3 | **Add / Edit Modal (`+`)** | `Expense / Income` toggle, bold `₹` amount input, 3-column pastel category grid, `UPI / Cash / Card / Bank` chips, date picker, note field, plus future-proof `initialAmount`, `initialMerchant`, and `initialApp` props |
| 4 | **Transactions (History)** | Instant search (category, note, merchant, payment mode/app), `All / Expense / Income / UPI / Cash / Card / Bank` filter chips, date-grouped list, Swipe-to-Delete with Undo, and Tap-to-Edit |
| 5 | **Settings & Profile** | Manage Categories link, default payment mode preference, CSV export, JSON/SQLite backup & restore, `₹ INR` currency info, and live SQLite storage stats |
| 6 | **Manage Categories** | `Expense` & `Income` tabs, 3-column pastel grid, protected default categories, and custom category bottom sheet (name, color palette, release-safe icon picker) |

---

## Local SQLite Schema

Finzy uses a clean 2-table schema designed for both manual entry and future payment automation:

1. **`categories`**
   - `id`, `name`, `type` (`'expense' | 'income'`), `icon_key` (release-safe registry key), `color_hex`, `is_default` (`1 | 0`)
   - Pre-seeded Expense defaults: *Food & Dining, Groceries, Travel & Fuel, Bills & Utils, Shopping, Rent & Home, Health, Entertainment, Other*
   - Pre-seeded Income defaults: *Salary, Freelance, Business, Investment, Refund/Bonus, Other Income*

2. **`transactions`**
   - Manual fields: `id`, `amount`, `type`, `category_id` (`ON DELETE SET NULL`), `payment_mode` (`UPI | Cash | Card | Bank`), `note`, `date` (ISO 8601)
   - Future automation fields: `payment_app`, `merchant_name`, `source` (`'manual' | 'auto_notif' | 'auto_shortcut'`), `status` (`'confirmed' | 'pending_review'`), `dedup_hash`

---

## Project Structure

```text
lib/
├── core/
│   ├── db/database_helper.dart       # SQLite schema, seeding, CRUD, JSON backup/restore
│   ├── services/backup_service.dart  # CSV, JSON, SQLite export & file_picker restore
│   ├── theme/app_theme.dart          # Light Material 3 theme & gradients
│   └── utils/formatters.dart         # en_IN currency & date formatters
├── models/
│   ├── category_model.dart           # Category model + release-safe icon registry
│   └── transaction_model.dart        # Transaction model (manual + automation fields)
├── screens/
│   ├── main_shell.dart               # 4-tab bottom bar + center gradient + FAB
│   ├── home_screen.dart              # Screen 1: Home Dashboard
│   ├── analytics_screen.dart         # Screen 2: Analytics & Insights
│   ├── add_transaction_sheet.dart    # Screen 3: Add / Edit Transaction Modal
│   ├── history_screen.dart           # Screen 4: Transactions History
│   ├── settings_screen.dart          # Screen 5: Settings & Profile
│   └── category_manager_screen.dart  # Screen 6: Manage Categories
├── state/finzy_store.dart            # ChangeNotifier store + FinzyScope
├── widgets/
│   ├── transaction_tile.dart         # Shared transaction row/card widget
│   └── type_segmented_toggle.dart    # Shared Expense / Income pill toggle
└── main.dart
```

---

## Getting Started (Android & iOS)

### Prerequisites
- Flutter SDK (`>= 3.47`, Dart `>= 3.14`)
- Android Studio / Android SDK (for Android)
- Xcode & CocoaPods on macOS (for iOS)

### Install & Run
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Local Release Builds
- **Android APK**:
  ```bash
  flutter build apk --release
  ```
  Output: `build/app/outputs/flutter-apk/app-release.apk`
- **iOS IPA** (on macOS with Xcode):
  ```bash
  flutter build ipa --release
  ```

---

## Git Workflow

- `main`: Stable base/release branch (PR merges only — never push directly).
- `dev`: Active development branch with issue-linked commits (`Closes #<issue>`), merged into `main` via Pull Request.

---

## Future Roadmap (Phase 3 — Automatic Payment Detection)

The database schema, `TransactionModel`, and `AddTransactionSheet` (`initialAmount`, `initialMerchant`, `initialApp`) are already prepared for Phase 3:

- **Android Automation**
  - Implement a Kotlin `NotificationListenerService` bridged via Flutter `MethodChannel`.
  - Apply a **4-Layer Strict Success Filter** to capture only confirmed debits (ignoring failed, pending, cashback, received, and promotional notifications).
  - Add a **60-second `dedup_hash` lock** to prevent duplicate entries across overlapping bank/UPI alerts.
- **iOS Automation**
  - Implement Swift `AppIntents` + Apple Shortcuts **Transaction Automation** so Apple Pay taps deep-link directly into the pre-filled `AddTransactionSheet`.
- **Pending Review Queue**
  - Surface auto-captured entries (`status = 'pending_review'`) on Home/History for one-tap category confirmation.
