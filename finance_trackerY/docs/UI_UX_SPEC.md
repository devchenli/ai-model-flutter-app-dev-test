# UI/UX Specification

Role: **UI/UX Designer**

## Design tokens

| Token | Value | Usage |
|---|---|---|
| Seed color | `#3F51B5` | Material 3 color scheme (light + dark) |
| Income color | `#2E7D32` (green 800) | Income amounts, icons, chips |
| Expense color | `#C62828` (red 800) | Expense amounts, icons, chips |
| Spacing | 16 / 8 | Card padding / small gaps |
| Card radius | 16 | All cards |
| Button radius | 12 | Filled buttons, min height 48 |

Income vs expense is color-coded consistently everywhere: dashboard cards,
transaction tiles (arrow icons + signed amounts), filter chips, pie chart
legend, trend bars.

## Navigation

Bottom `NavigationBar` (Material 3) with 4 destinations:
Dashboard · Transactions · Statistics · Categories.
`IndexedStack` preserves each tab's state (scroll position, filters).

## Pages

1. **Dashboard** — balance hero card (primary container), this-month
   income/expense/net cards, recent 5 transactions, extended FAB
   "Add Transaction".
2. **Transactions** — search field (notes), type chips (All/Income/Expense),
   category dropdown, date-range picker, clear-filters button; list tiles
   with tap-to-edit and delete-with-confirm; empty states distinguish
   "no data" from "no matches".
3. **Statistics** — month selector (← Dec 2026 →, no future months),
   income/expense/net cards, expense-by-category pie chart with legend
   (name + amount + %), 6-month grouped bar trend (green=income,
   red=expense).
4. **Categories** — two sections (expense/income); default categories show
   a lock icon and cannot be edited/deleted; custom categories support
   rename and delete; delete dialog states how many transactions will be
   moved to "Uncategorized".

## States

- **Loading**: centered spinner while stores/DB initialize.
- **Empty**: icon + title + hint per page (dashboard, transactions,
  statistics all have distinct empty states).
- **Error**: full-area error view with retry where recovery is possible
  (store load failures), DB bootstrap error screen with retry.

## Forms

- Transaction form: segmented Income/Expense control, amount field with
  ¥ prefix, category dropdown filtered by the selected type (auto-cleared
  on type switch if incompatible), date picker button, optional note.
  Inline validation: amount required/valid/>0, category required.
- Category dialogs: name field + type segment; inline "Name is required".

## Accessibility & adaptivity

- Text/background contrast follows Material 3 schemes; destructive actions
  use the error color with explicit confirmation dialogs.
- Layouts use `Expanded`/`Wrap`/`SafeArea` so they adapt from small phones
  to tablets; amount text truncates with ellipsis instead of overflowing.
- Icons carry tooltips/semantic labels; interactive elements have keys for
  testability.