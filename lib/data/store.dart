import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'market_feed.dart';
import 'models.dart';

const kStartingBalance = 1000000 * 100; // ₹10,00,000 in paise

class OrderResult {
  final Order? order;
  final String? error;
  const OrderResult.ok(this.order) : error = null;
  const OrderResult.fail(this.error) : order = null;
}

/// App state: watchlists, wallet, holdings, orders. Persisted to shared_preferences.
class AppStore extends ChangeNotifier {
  AppStore(this.feed, this._prefs);
  final MarketFeed feed;
  final SharedPreferences _prefs;

  List<Watchlist> watchlists = [];
  int balance = kStartingBalance;
  final Map<String, Holding> holdings = {};
  List<Order> orders = [];
  int _seq = 0;

  static const _k = 'state_v1';

  void load() {
    final raw = _prefs.getString(_k);
    if (raw == null) {
      watchlists = [
        Watchlist('w1', 'Favourites', ['RELIANCE', 'TCS', 'INFY']),
      ];
      return;
    }
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      watchlists = (j['watchlists'] as List).map((e) => Watchlist.fromJson(e)).toList();
      balance = j['balance'];
      for (final h in (j['holdings'] as List)) {
        final hh = Holding.fromJson(h);
        holdings[hh.symbol] = hh;
      }
      orders = (j['orders'] as List).map((e) => Order.fromJson(e)).toList();
      _seq = j['seq'] ?? 0;
    } catch (_) {
      // Corrupt saved state: start fresh rather than crash.
      watchlists = [Watchlist('w1', 'Favourites', [])];
      balance = kStartingBalance;
      holdings.clear();
      orders = [];
    }
  }

  void _save() {
    _prefs.setString(
        _k,
        jsonEncode({
          'watchlists': watchlists.map((w) => w.toJson()).toList(),
          'balance': balance,
          'holdings': holdings.values.map((h) => h.toJson()).toList(),
          'orders': orders.map((o) => o.toJson()).toList(),
          'seq': _seq,
        }));
    notifyListeners();
  }

  String _id() => '${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  // ---- watchlists ----
  Watchlist createWatchlist(String name) {
    final w = Watchlist(_id(), name.trim().isEmpty ? 'Watchlist ${watchlists.length + 1}' : name.trim(), []);
    watchlists.add(w);
    _save();
    return w;
  }

  void renameWatchlist(String id, String name) {
    if (name.trim().isEmpty) return;
    watchlists.firstWhere((w) => w.id == id).name = name.trim();
    _save();
  }

  void deleteWatchlist(String id) {
    watchlists.removeWhere((w) => w.id == id);
    _save();
  }

  void addToWatchlist(String id, String symbol) {
    final w = watchlists.firstWhere((w) => w.id == id);
    if (!w.symbols.contains(symbol)) w.symbols.add(symbol);
    _save();
  }

  void removeFromWatchlist(String id, String symbol) {
    watchlists.firstWhere((w) => w.id == id).symbols.remove(symbol);
    _save();
  }

  void reorderInWatchlist(String id, int oldIndex, int newIndex) {
    final w = watchlists.firstWhere((w) => w.id == id);
    if (newIndex > oldIndex) newIndex -= 1;
    final s = w.symbols.removeAt(oldIndex);
    w.symbols.insert(newIndex, s);
    _save();
  }

  // ---- orders ----
  /// Validates a quantity string. Returns an error message or null if valid.
  String? validateQty(String raw, Side side, String symbol) {
    final t = raw.trim();
    if (t.isEmpty) return 'Enter a quantity';
    if (!RegExp(r'^-?\d+(\.\d+)?$').hasMatch(t)) return 'Quantity must be a number';
    if (t.startsWith('-')) return 'Quantity cannot be negative';
    if (t.contains('.')) return 'Quantity must be a whole number';
    final q = int.tryParse(t);
    if (q == null || q <= 0) return 'Quantity must be at least 1';
    if (q > 1000000) return 'Quantity too large';
    if (side == Side.buy) {
      final cost = q * feed.ltp(symbol);
      if (cost > balance) return 'Insufficient balance: need ${_rupees(cost)}, have ${_rupees(balance)}';
    } else {
      final held = holdings[symbol]?.qty ?? 0;
      if (q > held) return 'You hold only $held shares of $symbol';
    }
    return null;
  }

  String _rupees(int p) => '₹${(p ~/ 100)}.${(p % 100).toString().padLeft(2, '0')}';

  /// Executes at the LTP at this exact moment.
  OrderResult placeOrder(String symbol, Side side, String qtyRaw) {
    final err = validateQty(qtyRaw, side, symbol);
    if (err != null) return OrderResult.fail(err);
    final qty = int.parse(qtyRaw.trim());
    final price = feed.ltp(symbol);
    final value = qty * price;
    final h = holdings[symbol];
    if (side == Side.buy) {
      balance -= value;
      holdings[symbol] = Holding(symbol, (h?.qty ?? 0) + qty, (h?.totalCost ?? 0) + value);
    } else {
      balance += value;
      final remaining = h!.qty - qty;
      if (remaining == 0) {
        holdings.remove(symbol);
      } else {
        // Reduce cost basis proportionally (average cost unchanged), rounded to paisa.
        final newCost = (h.totalCost * remaining * 2 + h.qty) ~/ (h.qty * 2);
        holdings[symbol] = Holding(symbol, remaining, newCost);
      }
    }
    final o = Order(_id(), symbol, side, qty, price, DateTime.now());
    orders.insert(0, o);
    _save();
    return OrderResult.ok(o);
  }

  Future<void> resetAll() async {
    watchlists = [Watchlist('w1', 'Favourites', [])];
    balance = kStartingBalance;
    holdings.clear();
    orders = [];
    _save();
  }
}
