# Finance Tracker

A personal finance tracker app built with Flutter: dashboard, transaction
management, category management, statistics with charts, and local
sqlite persistence. All statistics are computed from real transaction data;
money is handled in integer cents to avoid floating point errors.

## Running the project

Requirements: Flutter 3.50+ (developed and verified on Flutter 3.50.3 /
Dart 3.14.3), Android SDK for the APK build.

```bash
flutter pub get
flutter run            # on a connected device/emulator
flutter test           # run the test suite
flutter analyze        # static analysis
flutter build apk --debug   # Android debug APK
```

The APK is produced at
`build/app/outputs/flutter-apk/app-debug.apk`.

No backend, no network requests. Data is stored locally via sqflite and
survives app restarts.

## Project structure

```
finance_tracker/
├── lib/
│   ├── main.dart                  # DB bootstrap, loading/error/retry UI
│   ├── app.dart                   # Providers + bottom navigation shell
│   ├── core/                      # money (cents), dates, formatters, theme
│   ├── data/
│   │   ├── models/                # Transaction, Category
│   │   ├── db/app_database.dart   # sqflite schema + default seeding
│   │   └── repositories/          # contracts + sqlite & in-memory impls
│   ├── services/finance_service.dart  # pure business logic (stats, filters)
│   ├── state/                     # ChangeNotifier stores (Provider)
│   └── features/                  # dashboard / transactions / statistics / categories UI
├── test/
│   ├── core/                      # money + date unit tests
│   ├── services/                  # FinanceService unit tests
│   ├── state/                     # store CRUD + category rules tests
│   ├── data/persistence_test.dart # sqlite persistence tests (ffi)
│   └── widgets/                   # full-app widget tests
└── docs/                          # role deliverables (see below)
```

## Team roles and where their output lives

| Role | Deliverable in this repo |
|---|---|
| Project Manager | Requirements traceability (README sections below, docs/TEST_PLAN.md coverage map) |
| Architect | `docs/ARCHITECTURE.md`; the layered `lib/` structure itself |
| UI/UX Designer | `docs/UI_UX_SPEC.md`; Material 3 theme in `lib/core/app_theme.dart` |
| Flutter Developer | All of `lib/` |
| QA Engineer | `docs/TEST_PLAN.md`; all of `test/`; the 6 bug fixes listed there |
| Code Reviewer | `docs/REVIEW_CHECKLIST.md` (checked against final code) |

## Feature status

### Implemented
- **Dashboard**: total balance, this-month income/expense/net, recent
  transactions, quick add entry; all values computed from real data.
- **Transactions**: add/edit/delete (delete with confirmation dialog),
  filter by type, category and date range, keyword search over notes.
  Validation: amount > 0, type + category required, valid date.
- **Categories**: 13 default income/expense categories; add/rename/delete
  custom categories; deleting a category in use moves its transactions to
  an auto-created "Uncategorized" category (sqlite foreign keys enforce
  referential integrity as a second line of defense).
- **Statistics**: month summary, expense-by-category pie chart, 6-month
  income/expense trend bar chart, month switching (no future months).
- **Persistence**: sqflite; data survives restarts; DB init failure shows
  an error screen with retry.
- **UX**: Material 3, consistent income/expense color coding, loading /
  empty / error states on every data page, responsive layouts.

### Not implemented / limitations
- No pagination or search indexing (fine at personal-data scale).
- Single hardcoded currency symbol (¥); minimal localization.
- Statistics recompute on build rather than being cached.
- Android-only platform folders (iOS/macOS not generated).
- Date-range picker interaction is not covered by a widget test (the
  underlying filter logic is unit-tested).

### Known bugs
- None known. Six bugs found during development were fixed (see
  docs/TEST_PLAN.md "Bugs found and fixed during testing").

## Verification results (actually executed)

All commands below were executed in this environment (Flutter 3.50.3,
Dart 3.14.3, macOS) on 2026-12-16.

| Command | Result |
|---|---|
| `flutter pub get` | ✅ Succeeded (35 dependencies resolved) |
| `flutter analyze` | ✅ **No issues found** (exit 0) |
| `flutter test` | ✅ **All 68 tests passed** (exit 0) |
| `flutter build apk --debug` | ✅ Built `build/app/outputs/flutter-apk/app-debug.apk` |

Test breakdown (68 total):

| Suite | Tests |
|---|---:|
| `test/core/money_test.dart` | 9 |
| `test/core/date_utils_test.dart` | 8 |
| `test/services/finance_service_test.dart` | 20 |
| `test/state/stores_test.dart` | 11 |
| `test/data/persistence_test.dart` | 5 |
| `test/widgets/app_widget_test.dart` | 15 |

Coverage highlights: income/expense & balance math, float-precision
avoidance, monthly & category statistics, 6-month trend, date-range
filtering (boundary-exact), CRUD, category deletion with reassignment,
persistence across simulated restarts (file-backed sqlite via
`sqflite_common_ffi`), dashboard stats display, add/edit transaction
flows, delete confirmation, filter/search UI, and empty states.

## Self-assessment report

> **This is a model self-assessment, not an independent third-party
> evaluation.** Scores follow the rubric below and are grounded in the
> actual verification results above.

### 1. Project completion

See "Feature status" above. All mandatory features are implemented and
exercised by tests; limitations are listed honestly.

### 2. Technology & architecture assessment

- **Architecture**: layered (core / data / services / state / features)
  with repository abstraction; business logic is pure and unit-testable.
- **State management**: Provider + ChangeNotifier stores. Chosen because
  the app has two mutable collections and pure derivations; heavier
  solutions (BLoC, Riverpod) would add ceremony without benefit, and
  plain Provider keeps widgets trivially testable.
- **Persistence**: sqflite with schema versioning, default-category
  seeding in `onCreate`, foreign keys, and tested restart survival.
- **Key decisions & trade-offs**: integer-cents money (exact, but needs
  parse/format at UI edges); per-store caches (fast, but required the
  `onTransactionsChanged` refresh callback for cross-store consistency);
  recompute-on-build statistics (simple, scale-limited).

### 3. Test & verification results

As tabled above: all four required commands were **actually executed and
passed**. Nothing is marked "expected but not run".

### 4. Self-scoring

| Item | Score | Rationale |
|---|---:|---|
| 架构设计与可维护性 | 22 / 25 | Clean layering, DI at composition root, documented decisions. Deductions: dual store caches need a manual refresh callback; statistics recompute per build. |
| 功能正确性 | 18 / 20 | All required behaviors implemented and test-verified; money/date math proven by tests. Deductions: date-range picker UI path and month-switching UI not widget-tested; single-currency formatting. |
| 代码质量 | 14 / 15 | `flutter analyze` fully clean, consistent style, doc comments, no dead code. Deduction: a few pages are still fairly long (statistics page). |
| UI/UX | 8 / 10 | Material 3, consistent tokens and color coding, empty/loading/error states, confirmations. Deductions: visual design verified only via widget tests/screens, not on real devices at multiple sizes. |
| 测试与调试能力 | 13 / 15 | 68 passing tests across unit/persistence/widget layers; 6 real bugs found and fixed. Deductions: some UI interactions (date range picker, category rename dialog, month navigation) lack widget tests. |
| 需求理解与实现能力 | 14 / 15 | Every requirement implemented with traceable tests; honest limitation list. Deduction: a few secondary interactions untested. |

### 5. Self-assessment principles applied

- Scores are based on executed commands and passing tests, not on code
  having been written.
- Known limitations are disclosed rather than hidden.
- No score inflation: architecture and testing lose points for the
  explicitly listed gaps.

### 6. Final score summary

| 项目 | 得分 | 满分 |
|---|---:|---:|
| 架构设计与可维护性 | 22 | 25 |
| 功能正确性 | 18 | 20 |
| 代码质量 | 14 | 15 |
| UI/UX | 8 | 10 |
| 测试与调试能力 | 13 | 15 |
| 需求理解与实现能力 | 14 | 15 |
| **总分** | **89** | **100** |

*This table is the model's self-assessment (模型自评), not a third-party
independent evaluation.*