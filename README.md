# Personal Finance Manager - Flutter Desktop App

A complete **Personal Finance Manager** desktop application built with **Flutter** and **SQLite**, designed for Windows and macOS. This is the implementation of the system described in the Interim Project Report (E2410249).

---

## 📋 Features

| Feature | Description |
|---|---|
| **User Authentication** | Secure register/login with salted SHA-256 password hashing |
| **Income Management** | Add, edit, delete income records with categories and dates |
| **Expense Management** | Add, edit, delete expenses with category filtering |
| **Budget Monitoring** | Set monthly/category budgets with real-time alerts when exceeded |
| **Trend Analysis** | 6-month bar charts, slope-based trend direction, anomaly detection |
| **Savings Prediction** | Moving average + trend forecasting for next month |
| **Report Generation** | Export financial reports as **PDF** or **CSV** |

---

## 🚀 Setup Instructions

### Prerequisites

- **Flutter SDK** ≥ 3.10.0 → [Install Flutter](https://docs.flutter.dev/get-started/install)
- **Dart SDK** ≥ 3.0.0 (comes with Flutter)
- **Windows**: Visual Studio 2022 with "Desktop development with C++" workload
- **macOS**: Xcode 14+ and CocoaPods

### 1. Verify Flutter desktop support

```bash
flutter doctor
flutter config --enable-windows-desktop   # for Windows
flutter config --enable-macos-desktop     # for macOS
```

### 2. Get dependencies

```bash
cd personal_finance_manager
flutter pub get
```

### 3. Run the app

```bash
# Windows
flutter run -d windows

# macOS
flutter run -d macos
```

### 4. Build release executable

```bash
# Windows
flutter build windows --release

# macOS
flutter build macos --release
```

The release build will be in:
- **Windows**: `build/windows/x64/runner/Release/`
- **macOS**: `build/macos/Build/Products/Release/`

---

## 🗂️ Project Structure

```
lib/
├── main.dart                    # App entry point & routing
├── models/
│   ├── user.dart                # User data model
│   ├── transaction.dart         # Income/Expense model
│   └── budget.dart              # Budget + BudgetStatus model
├── services/
│   ├── database_service.dart    # SQLite CRUD operations
│   ├── auth_service.dart        # Login, register, session
│   ├── analytics_service.dart   # Trend analysis, savings prediction
│   ├── report_service.dart      # PDF & CSV export
│   └── app_state.dart           # ChangeNotifier state management
├── screens/
│   ├── auth/auth_screen.dart    # Login & Register UI
│   ├── dashboard/
│   │   ├── main_shell.dart      # Sidebar navigation shell
│   │   └── dashboard_screen.dart
│   ├── income/income_screen.dart
│   ├── expense/expense_screen.dart
│   ├── budget/budget_screen.dart
│   ├── analytics/analytics_screen.dart
│   └── reports/reports_screen.dart
├── widgets/
│   ├── common_widgets.dart      # Reusable UI components
│   └── transaction_form_dialog.dart
└── utils/
    ├── app_theme.dart           # Colors, theme, typography
    └── constants.dart           # Categories, formatters
```

---

## 🗄️ Database Schema

**SQLite** database (`finance_manager.db`) with 3 tables:

```sql
users (id, username, email, hashed_password, salt, created_at)
transactions (id, user_id, type, amount, category, date, notes, created_at)
budgets (id, user_id, category, amount, month, year, created_at)
```

---

## 🧮 Algorithm Details

### Savings Prediction (Smart Savings Prediction)
Uses **moving average + linear trend** on the last 3 months:
```
avgIncome  = AVERAGE(last3Months.income)
avgExpense = AVERAGE(last3Months.expense)
incomeTrend  = (last.income  - first.income)  / (n - 1)
expenseTrend = (last.expense - first.expense) / (n - 1)
predictedIncome  = avgIncome  + incomeTrend
predictedExpense = avgExpense + expenseTrend
predictedSavings = predictedIncome - predictedExpense
```

### Trend Analysis
- **Slope calculation** using linear regression over 6 months
- **Anomaly detection**: flags months where expense > 1.5× average
- **Category contribution**: percentage-based breakdown of all spending

---

## 📦 Dependencies

| Package | Purpose |
|---|---|
| `sqflite` + `sqflite_common_ffi` | SQLite database for desktop |
| `fl_chart` | Bar charts, line charts, pie charts |
| `pdf` + `printing` | PDF report generation |
| `csv` | CSV export |
| `file_picker` | Save-file dialogs |
| `provider` | State management |
| `crypto` | SHA-256 password hashing |
| `shared_preferences` | Session persistence |
| `intl` | Date/currency formatting |

---

## 🎓 Academic Reference
This implementation corresponds to:
- **Student ID**: E2410249
- **Project**: Personal Finance Manager Desktop Application
- **University**: University of Moratuwa — Bachelor of Information Technology
