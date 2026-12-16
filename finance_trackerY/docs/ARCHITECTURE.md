# Architecture

Role: **Architect** (with Project Manager requirements input)

## Layering

```
lib/
├── main.dart                 # App bootstrap: DB open, error/retry UI
├── app.dart                  # FinanceApp: providers + navigation shell
├── core/                     # Framework-agnostic building blocks
│   ├── money.dart            # Integer-cents money parsing/formatting
│   ├── date_utils.dart       # Month boundaries, MonthKey
│   ├── formatters.dart       # Dependency-free date formatting
│   └── app_theme.dart        # Material 3 theme + design tokens
├── data/
│   ├── models/               # Transaction, Category (pure data + map IO)
│   ├── db/app_database.dart  # sqflite schema, seeding, SQL access
│   └── repositories/         # Repository contracts + sqlite & in-memory impls
├── services/
│   └── finance_service.dart  # Pure business logic: sums, stats, filtering
├── state/
│   ├── transaction_store.dart# ChangeNotifier over TransactionRepository
│   └── category_store.dart   # ChangeNotifier + category lifecycle rules
└── features/                 # UI per feature (dashboard/transactions/statistics/categories)
```

Dependency rule: `features → state/services → data → models/core`.
`core` and `services` never import Flutter widgets (services import only
models), which is what makes them unit-testable without a widget binding.

## Key decisions

1. **Money as integer cents.** All amounts are stored and summed as `int`
   cents; decimal conversion happens only at the UI boundary
   (`MoneyCents.parse` / `MoneyCents.format`). This eliminates floating
   point drift (e.g. 0.1 + 0.2) by construction.

2. **Repository pattern with two implementations.** `TransactionRepository`
   / `CategoryRepository` are interfaces; sqlite and in-memory
   implementations share the contract. Widget tests run against the
   in-memory implementation (fast, no IO), persistence tests run against
   real sqlite via `sqflite_common_ffi`.

3. **Provider + ChangeNotifier stores.** State management is deliberately
   minimal: two `ChangeNotifier` stores hold the cached lists, a stateless
   `FinanceService` computes everything else. Rationale: the app has two
   mutable collections and pure derivations; a full BLoC/Riverpod setup
   would add ceremony without benefit. `context.watch` in pages keeps
   dashboard/statistics automatically in sync with CRUD.

4. **Cross-store consistency via composition root.** Deleting a category
   reassigns its transactions inside the repository, which invalidates
   `TransactionStore`'s cache. `CategoryStore` exposes an
   `onTransactionsChanged` callback wired in `main.dart` (and in tests) to
   `TransactionStore.refresh()`. The alternative (stores aware of each
   other) would couple them; the callback keeps the dependency at the
   composition root.

5. **Category deletion safety.** Default categories are immutable.
   Deleting a custom category in use moves its transactions to an
   auto-created "Uncategorized" category of the same type, so no
   transaction ever references a missing category. The sqlite schema also
   enforces this with a foreign key as a second line of defense.

6. **Database bootstrap with explicit failure handling.** `main.dart`
   opens sqflite inside a `FutureBuilder`: loading spinner while opening,
   error screen with retry if the DB cannot be initialized. Schema
   creation and default-category seeding happen in `onCreate`.

## Trade-offs

- In-memory cache per store means two sources of truth until refresh;
  mitigated by the callback above and by stores owning their own writes.
- `FinanceService` recomputes on build; fine at personal-app data scales
  (thousands of rows). For much larger data, monthly summaries would be
  precomputed or indexed.