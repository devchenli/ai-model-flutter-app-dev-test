# Test Plan & Results

Role: **QA Engineer**

## Strategy

| Layer | Tooling | Why |
|---|---|---|
| Unit | `flutter_test` | Pure logic: money, dates, FinanceService, stores |
| Persistence | `sqflite_common_ffi` | Real sqlite on the host; file-backed DB to simulate app restarts |
| Widget | `flutter_test` + in-memory repos | Full app pump with fake data; no IO in UI tests |

Widget tests scope assertions with `hitTestable()` because `IndexedStack`
keeps all four pages in the widget tree (hidden pages must not satisfy
finders meant for the visible page).

## Coverage map (requirements → tests)

| Requirement | Test |
|---|---|
| Income/expense & balance calculation | `test/core/money_test.dart`, `finance_service_test.dart` "balance and sums" |
| Float precision avoidance | `money_test.dart` "avoids floating point precision errors" |
| Monthly statistics | `finance_service_test.dart` "monthlySummary" (incl. exact month boundaries) |
| Category statistics | `finance_service_test.dart` "breakdownByCategory" |
| 6-month trend | `finance_service_test.dart` "monthlyTrend" |
| Date range filtering | `finance_service_test.dart` "TransactionFilter" (boundary days included fully) |
| Keyword search | `finance_service_test.dart` "searches notes case-insensitively" |
| Transaction add/edit/delete | `stores_test.dart` "TransactionStore CRUD"; widget "Transactions CRUD" |
| Category delete + related data | `stores_test.dart` "deleting a used category reassigns…"; widget "Categories page deleting…"; persistence "category delete with reassignment" |
| Dashboard stats display | widget "Dashboard shows totals…" |
| Add/edit transaction (UI) | widget "adds a transaction…", "edits an existing transaction" |
| Delete confirmation | widget "deletes a transaction only after confirmation" |
| Filter & search (UI) | widget "Filtering and search" |
| Empty states | widget "shows empty state…", "shows empty state when filters match nothing", statistics empty |
| Persistence across restart | `persistence_test.dart` "data survives close and reopen" |
| Update/delete persisted | same test (update + delete verified after reopen) |
| Re-init consistency | same test + "category delete with reassignment persists correctly" |
| DB validation | `persistence_test.dart` "rejects non-positive transaction amounts", FK test |

## Bugs found and fixed during testing

1. **Provider misuse**: `TransactionStore` (a ChangeNotifier) was
   registered in a plain `Provider` → runtime assertion. Fixed in
   `app.dart` (ChangeNotifierProvider only).
2. **Stale transaction cache after category deletion**: reassignment in
   `CategoryStore` left `TransactionStore`'s cached list referencing the
   deleted category ("Unknown category" in the UI). Fixed with the
   `onTransactionsChanged` callback (see ARCHITECTURE.md #4).
3. **In-memory repo id collision**: seeded ids were not accounted for when
   assigning new ids, so inserted categories could overwrite seeded ones.
   Fixed by initializing `_nextId` from the max seeded id.
4. **Duplicate Hero tags**: two FABs inside `IndexedStack` shared the
   default hero tag, crashing route pushes. Fixed with unique `heroTag`s.
5. **intl locale data**: `DateFormat` threw `LocaleDataException` without
   `initializeDateFormatting`. Replaced with a dependency-free formatter
   (`core/formatters.dart`) and dropped the intl dependency.
6. **Validation message**: amount `0` showed "Enter a valid amount."
   instead of "Amount must be greater than 0." Fixed the form validator.

## Results (actually executed)

- `flutter test` → **68 tests, all passed** (see README for the exact run).
- `flutter analyze` → **No issues found**.