# Code Review Checklist

Role: **Code Reviewer**

Review performed against the final codebase. Status as of delivery:

## Architecture & maintainability
- [x] Layers separated; no widget imports in `core`/`services`.
- [x] Repositories abstracted; UI depends on contracts, not sqlite.
- [x] Business logic in one testable place (`FinanceService`), not spread
      across widgets.
- [x] No page file contains data access or calculation logic.
- [x] Cross-store consistency handled at the composition root.

## Correctness
- [x] All money math in integer cents; no `double` for amounts.
- [x] Month boundaries via `MonthKey`/`startOfNextMonth`; date-range filter
      is start-inclusive / end-exclusive and tested at boundaries.
- [x] Transaction amounts validated > 0 at UI, store and DB layers.
- [x] Category deletion cannot orphan transactions (reassignment + FK).
- [x] Default categories protected from rename/delete.

## Code quality
- [x] `flutter analyze` clean (0 issues, including lints).
- [x] Consistent naming, const constructors where possible, doc comments
      on public APIs.
- [x] No dead code / unused imports (enforced by analyzer warnings).
- [x] Errors surfaced to users (error views, snack bars, inline messages)
      instead of silent failures.

## UI/UX
- [x] Material 3 throughout; unified tokens in `AppTheme`.
- [x] Income/expense color coding consistent across pages.
- [x] Loading / empty / error states present on every data page.
- [x] Destructive actions require confirmation dialogs.

## Known limitations (not blockers)
- No pagination; fine for personal-scale data.
- Statistics recompute on build (acceptable scale).
- Single currency symbol (¥) hardcoded in formatting; localization of
  numbers/dates is minimal by design.
- No iOS/macOS platform folders were generated (Android-only delivery).