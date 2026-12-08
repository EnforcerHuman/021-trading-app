import 'package:flutter/material.dart';
import '../core/money.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'ticket_screen.dart';
import 'widgets.dart';

enum HoldingSort { pnl, symbol, value }

int _value(Holding h, int ltp) => h.qty * ltp;
int _pnl(Holding h, int ltp) => h.qty * ltp - h.totalCost;

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});
  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingSort _sort = HoldingSort.pnl;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store, feed = scope.feed;
    // Rebuild on store changes (orders) and on the throttled feed frame (re-sorting only).
    return ListenableBuilder(
      listenable: Listenable.merge([store, feed.frame]),
      builder: (context, _) {
        final hs = store.holdings.values.toList();
        if (hs.isEmpty) {
          return const Center(child: Text('No holdings yet.\nPlace a Buy order to get started.', textAlign: TextAlign.center));
        }
        int ltp(Holding h) => feed.ltp(h.symbol);
        switch (_sort) {
          case HoldingSort.pnl:
            hs.sort((a, b) => _pnl(b, ltp(b)).compareTo(_pnl(a, ltp(a))));
          case HoldingSort.symbol:
            hs.sort((a, b) => a.symbol.compareTo(b.symbol));
          case HoldingSort.value:
            hs.sort((a, b) => _value(b, ltp(b)).compareTo(_value(a, ltp(a))));
        }
        return Column(children: [
          _Summary(hs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [
              const Text('Sort: '),
              for (final s in HoldingSort.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(switch (s) {
                      HoldingSort.pnl => 'P&L',
                      HoldingSort.symbol => 'Symbol',
                      HoldingSort.value => 'Value',
                    }),
                    selected: _sort == s,
                    onSelected: (_) => setState(() => _sort = s),
                  ),
                ),
            ]),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: hs.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (c, i) => _HoldingRow(hs[i], key: ValueKey('h_${hs[i].symbol}')),
            ),
          ),
        ]);
      },
    );
  }
}

/// Aggregates are computed from the exact same integer values the rows use, so
/// the summary always equals the sum of the rows.
class _Summary extends StatelessWidget {
  const _Summary(this.hs);
  final List<Holding> hs;
  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return ListenableBuilder(
      listenable: Listenable.merge([for (final h in hs) feed.quote(h.symbol)]),
      builder: (context, _) {
        var invested = 0, current = 0;
        for (final h in hs) {
          invested += h.totalCost;
          current += _value(h, feed.ltp(h.symbol));
        }
        final pnl = current - invested;
        final col = pnlColor(pnl);
        Widget cell(String l, String v, [Color? c]) => Expanded(
              child: Column(children: [
                Text(l, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 2),
                FittedBox(
                    child: Text(v,
                        style: TextStyle(fontWeight: FontWeight.w700, color: c, fontFeatures: const [FontFeature.tabularFigures()]))),
              ]),
            );
        return Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(children: [
            cell('Invested', Money.fmt(invested)),
            cell('Current', Money.fmt(current)),
            cell('Total P&L', '${Money.fmt(pnl, signed: true)} (${Money.pct(pnl, invested)})', col),
          ]),
        );
      },
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow(this.h, {super.key});
  final Holding h;
  @override
  Widget build(BuildContext context) {
    const tab = [FontFeature.tabularFigures()];
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TicketScreen(symbol: h.symbol))),
      child: LiveQuote(h.symbol, builder: (c, q, flash) {
        final pnl = _pnl(h, q.ltp);
        final col = pnlColor(pnl);
        return Container(
          color: flash,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${h.qty} @ ${Money.fmt(h.avgCost)}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('LTP ${Money.fmt(q.ltp)}', style: const TextStyle(fontFeatures: tab)),
                Text('Value ${Money.fmt(_value(h, q.ltp))}', style: const TextStyle(fontSize: 12, fontFeatures: tab)),
              ]),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(Money.fmt(pnl, signed: true), style: TextStyle(color: col, fontWeight: FontWeight.w600, fontFeatures: tab)),
                Text(Money.pct(pnl, h.totalCost), style: TextStyle(color: col, fontSize: 12, fontFeatures: tab)),
              ]),
            ),
          ]),
        );
      }),
    );
  }
}
