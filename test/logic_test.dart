import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/market_feed.dart';
import 'package:trading_app/data/models.dart';
import 'package:trading_app/data/store.dart';

Future<AppStore> mk() async {
  SharedPreferences.setMockInitialValues({});
  final p = await SharedPreferences.getInstance();
  return AppStore(MarketFeed(), p)..load();
}

void main() {
  test('money formatting and parsing', () {
    expect(Money.fmt(123456789), '₹12,34,567.89');
    expect(Money.fmt(-5, signed: true), '-₹0.05');
    expect(Money.pct(15, 1000), '+1.50%');
    expect(Money.pct(-1, 3000), '-0.03%');
    expect(Money.parse('10.5'), 1050);
    expect(Money.parse('abc'), isNull);
  });

  test('no floating point drift across many buys', () async {
    final s = await mk();
    final before = s.balance;
    var spent = 0;
    for (var i = 0; i < 50; i++) {
      final price = s.feed.ltp('ITC');
      expect(s.placeOrder('ITC', Side.buy, '3').order, isNotNull);
      spent += 3 * price;
    }
    expect(s.balance, before - spent);
    expect(s.holdings['ITC']!.qty, 150);
    expect(s.holdings['ITC']!.totalCost, spent);
  });

  test('quantity validation', () async {
    final s = await mk();
    expect(s.validateQty('', Side.buy, 'TCS'), isNotNull);
    expect(s.validateQty('0', Side.buy, 'TCS'), isNotNull);
    expect(s.validateQty('-2', Side.buy, 'TCS'), isNotNull);
    expect(s.validateQty('1.5', Side.buy, 'TCS'), isNotNull);
    expect(s.validateQty('abc', Side.buy, 'TCS'), isNotNull);
    expect(s.validateQty('1', Side.buy, 'TCS'), isNull);
    expect(s.validateQty('999999', Side.buy, 'TCS'), contains('Insufficient'));
    expect(s.validateQty('1', Side.sell, 'TCS'), contains('hold only 0'));
  });

  test('buy updates average, sell to zero removes holding, balance restored', () async {
    final s = await mk();
    final start = s.balance;
    s.placeOrder('SBIN', Side.buy, '10');
    s.placeOrder('SBIN', Side.buy, '10');
    expect(s.holdings['SBIN']!.qty, 20);
    expect(s.placeOrder('SBIN', Side.sell, '21').error, isNotNull);
    expect(s.placeOrder('SBIN', Side.sell, '20').order, isNotNull);
    expect(s.holdings.containsKey('SBIN'), isFalse);
    expect(s.balance, start); // price unchanged (feed not started)
    expect(s.orders.length, 3);
  });

  test('state persists across restart', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final a = AppStore(MarketFeed(), p)..load();
    final w = a.createWatchlist('Banks');
    a.addToWatchlist(w.id, 'SBIN');
    a.addToWatchlist(w.id, 'AXISBANK');
    a.reorderInWatchlist(w.id, 0, 2);
    a.placeOrder('LT', Side.buy, '2');
    final b = AppStore(MarketFeed(), p)..load();
    expect(b.watchlists.last.name, 'Banks');
    expect(b.watchlists.last.symbols, ['AXISBANK', 'SBIN']);
    expect(b.holdings['LT']!.qty, 2);
    expect(b.balance, a.balance);
    expect(b.orders.length, 1);
    b.removeFromWatchlist(w.id, 'SBIN');
    final c = AppStore(MarketFeed(), p)..load();
    expect(c.watchlists.last.symbols, ['AXISBANK']);
  });

  test('feed: per-symbol notifiers, circuit band, rate configurable', () async {
    final f = MarketFeed();
    f.ticksPerSecond.value = 200;
    final seen = <String, int>{};
    for (final s in kStocks) {
      f.quote(s.symbol).addListener(() => seen[s.symbol] = (seen[s.symbol] ?? 0) + 1);
    }
    f.start();
    await Future<void>.delayed(const Duration(seconds: 1));
    f.stop();
    final total = seen.values.fold(0, (a, b) => a + b);
    expect(total, greaterThan(100));
    for (final s in kStocks) {
      final q = f.quote(s.symbol).value;
      expect(q.ltp, inInclusiveRange((s.basePaise * 0.9).round(), (s.basePaise * 1.1).round()));
      expect(q.ltp % 5, 0);
    }
  });
}
