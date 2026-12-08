import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'models.dart';

/// Mock market-data feed. The single source of price data for the whole app.
///
/// * One [ValueNotifier<Quote>] per symbol, so a widget bound to a symbol only
///   rebuilds when that symbol ticks (and never shows another symbol's tick,
///   no matter how rows are reordered).
/// * [frame] is a throttled ChangeNotifier (~4 Hz) for things that need to
///   re-sort or aggregate across symbols without rebuilding on every tick.
/// * Tick rate (ticks/sec overall) is configurable via [ticksPerSecond].
///   Ticks are generated in batches every 50 ms so 50+ ticks/s is cheap.
class MarketFeed {
  MarketFeed({int seed = 7}) : _rng = Random(seed) {
    for (final s in kStocks) {
      _quotes[s.symbol] = ValueNotifier(Quote(s.symbol, s.basePaise, s.basePaise, 0));
    }
  }

  static const defaultTicksPerSecond = 10;
  static const stressTicksPerSecond = 100;
  static const _batchMs = 50;

  final Random _rng;
  final Map<String, ValueNotifier<Quote>> _quotes = {};
  final ValueNotifier<int> ticksPerSecond = ValueNotifier(defaultTicksPerSecond);
  final FrameNotifier frame = FrameNotifier();
  Timer? _timer;
  Timer? _frameTimer;
  double _carry = 0;
  bool _dirty = false;

  ValueNotifier<Quote> quote(String symbol) => _quotes[symbol]!;

  /// Latest price in paise at this instant (used for order execution).
  int ltp(String symbol) => _quotes[symbol]!.value.ltp;

  void start() {
    _timer ??= Timer.periodic(const Duration(milliseconds: _batchMs), (_) => _emitBatch());
    _frameTimer ??= Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_dirty) {
        _dirty = false;
        frame.fire();
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _frameTimer?.cancel();
    _timer = _frameTimer = null;
  }

  void _emitBatch() {
    _carry += ticksPerSecond.value * _batchMs / 1000.0;
    final n = _carry.floor();
    _carry -= n;
    for (var i = 0; i < n; i++) {
      final s = kStocks[_rng.nextInt(kStocks.length)];
      final n = _quotes[s.symbol]!;
      final q = n.value;
      // Random walk: up to ~0.05% per tick, in whole paise, min 5 paise tick size.
      final maxStep = max(5, q.ltp ~/ 2000);
      var step = (_rng.nextInt(maxStep * 2 + 1) - maxStep);
      step = (step / 5).round() * 5; // tick size 0.05
      var next = q.ltp + step;
      // Mean-revert softly and clamp to +/-10% circuit band around prev close.
      final lo = (q.prevClose * 0.9).round(), hi = (q.prevClose * 1.1).round();
      next = next.clamp(lo, hi);
      if (next == q.ltp) continue;
      n.value = Quote(q.symbol, next, q.prevClose, next > q.ltp ? 1 : -1);
      _dirty = true;
    }
  }

  void dispose() {
    stop();
    for (final q in _quotes.values) {
      q.dispose();
    }
    ticksPerSecond.dispose();
    frame.dispose();
  }
}

class FrameNotifier extends ChangeNotifier {
  void fire() => notifyListeners();
}
