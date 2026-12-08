import 'dart:async';
import 'package:flutter/material.dart';
import '../core/money.dart';
import '../data/models.dart';
import 'app_scope.dart';

const kUp = Color(0xFF0B8A4B);
const kDown = Color(0xFFD32F2F);
Color pnlColor(int v) => v > 0 ? kUp : (v < 0 ? kDown : Colors.grey.shade700);

/// Listens to ONE symbol's notifier. Only this widget rebuilds on that symbol's
/// ticks, and it briefly flashes green/red on each change.
class LiveQuote extends StatefulWidget {
  const LiveQuote(this.symbol, {super.key, required this.builder});
  final String symbol;
  final Widget Function(BuildContext, Quote, Color? flash) builder;
  @override
  State<LiveQuote> createState() => _LiveQuoteState();
}

class _LiveQuoteState extends State<LiveQuote> {
  ValueNotifier<Quote>? _n;
  Color? _flash;
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(LiveQuote old) {
    super.didUpdateWidget(old);
    if (old.symbol != widget.symbol) _bind();
  }

  void _bind() {
    final n = AppScope.of(context).feed.quote(widget.symbol);
    if (identical(n, _n)) return;
    _n?.removeListener(_onTick);
    _n = n..addListener(_onTick);
    _flash = null; // never carry a flash from a different symbol
  }

  void _onTick() {
    final d = _n!.value.dir;
    _t?.cancel();
    setState(() => _flash = d > 0 ? kUp.withValues(alpha: .25) : kDown.withValues(alpha: .25));
    _t = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  @override
  void dispose() {
    _n?.removeListener(_onTick);
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _n!.value, _flash);
}

/// One dense quote row: symbol/name, LTP (flashing), change, change %.
class QuoteRow extends StatelessWidget {
  const QuoteRow(this.symbol, {super.key, this.onTap, this.trailing});
  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final name = kStocks.firstWhere((s) => s.symbol == symbol).name;
    return ListTile(
      dense: true,
      onTap: onTap,
      title: Text(symbol, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        LiveQuote(symbol, builder: (c, q, flash) {
          final col = pnlColor(q.change);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: flash, borderRadius: BorderRadius.circular(6)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
              Text(Money.fmt(q.ltp),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
              Text('${Money.fmt(q.change, signed: true)}  ${Money.pct(q.change, q.prevClose)}',
                  style: TextStyle(color: col, fontSize: 12, fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
          );
        }),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
