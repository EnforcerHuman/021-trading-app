# 021 Trading App (Flutter take-home)

A mock trading app: multiple watchlists, a live mock market feed, a Buy/Sell ticket and a live-P&L holdings screen. No backend.

## Run

```
flutter pub get && flutter run
```

Flutter stable (built and tested on 3.35.4). Works on Android, iOS and web (`flutter run -d chrome`). Only one dependency: `shared_preferences`.

Tests: `flutter test` (logic and a widget flow). `flutter analyze` is clean.

## Features

1. **Watchlists**: create, rename, delete; add from a picker of the 10 stocks; drag to reorder; swipe or tap x to remove; empty state; persisted. Tapping a row opens the ticket pre-filled.
2. **Market tab**: live prices for all 10 stocks with green/red flash on each tick. A slider and a Stress button (100 ticks/s) change the tick rate at runtime.
3. **Buy/Sell ticket**: live LTP, live order value, inline validation (empty, zero, negative, fractional, over balance, over holding). Executes at the LTP at the moment of submit, then shows a confirmation. Wallet (starts at ₹10,00,000) and order history persist.
4. **Holdings**: symbol, qty, avg cost, LTP, value, P&L in ₹ and %. Sort by P&L (default, descending), symbol or value. Summary of invested, current value and total P&L. Persisted. Empty state.

The 10 stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK. Starting prices are rough, made up numbers.

## Architecture

```
lib/
  core/money.dart          integer-paise formatting, Indian grouping, percent, parsing
  data/models.dart         Stock, Quote, Watchlist, Holding, Order
  data/market_feed.dart    the mock feed, the single source of prices
  data/store.dart          watchlists, wallet, holdings, orders + persistence + validation
  ui/                      screens and widgets
```

### Design decisions

- **Money**: all money is integer paise. Quantity is an integer. There are no doubles in any balance, cost or P&L math, so there is no drift. Percentages use integer basis points with half-away-from-zero rounding. Cost basis is stored as total cost, so average cost is derived and never accumulates rounding error. Selling reduces cost basis proportionally.
- **Feed**: one `ValueNotifier<Quote>` per symbol. A widget bound to a symbol rebuilds only when that symbol ticks. Ticks are generated in 50 ms batches, so the configured rate (default 10/s, stress 100/s, up to 200/s) costs one timer, not one per tick. Prices random-walk in 0.05 steps inside a +/-10% band of the previous close.
- **Reorder correctness**: rows are keyed by symbol and bound to that symbol's notifier, so a reorder can never show another stock's tick. Two watchlists with the same stock read the same notifier, so they always match.
- **Holdings**: each row listens to its own symbol. The summary listens to the held symbols and is computed from the same integers as the rows, so it equals their sum. List order is recomputed from a throttled (4 Hz) feed frame so rows crossing from loss to gain re-sort without re-sorting on every tick.
- **Navigating away and back**: the feed keeps running and widgets read the current notifier value on build, so nothing is stale.
- **State**: plain `ChangeNotifier` plus an `InheritedWidget`, with no state-management package, to keep it easy to read.

## Known limits

- Orders execute at the LTP at submit with no slippage, fees or margin products.
- Wallet is a single cash balance, not a margin model.
- No reset button in the UI. Clear app data to reset.
