import 'package:flutter/material.dart';
import '../data/market_feed.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'ticket_screen.dart';
import 'widgets.dart';

/// Market overview of all 10 stocks plus a tick-rate control (debug setting).
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return Column(children: [
      _TickRateBar(feed),
      const Divider(height: 1),
      Expanded(
        child: ListView.separated(
          itemCount: kStocks.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (c, i) {
            final s = kStocks[i].symbol;
            return QuoteRow(s,
                key: ValueKey('mkt_$s'),
                onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => TicketScreen(symbol: s))));
          },
        ),
      ),
    ]);
  }
}

class _TickRateBar extends StatelessWidget {
  const _TickRateBar(this.feed);
  final MarketFeed feed;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: feed.ticksPerSecond,
        builder: (_, tps, __) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Text('Feed: $tps ticks/s'),
            Expanded(
              child: Slider(
                min: 1,
                max: 200,
                divisions: 199,
                value: tps.toDouble().clamp(1, 200),
                onChanged: (v) => feed.ticksPerSecond.value = v.round(),
              ),
            ),
            TextButton(
              onPressed: () => feed.ticksPerSecond.value = tps >= MarketFeed.stressTicksPerSecond
                  ? MarketFeed.defaultTicksPerSecond
                  : MarketFeed.stressTicksPerSecond,
              child: Text(tps >= MarketFeed.stressTicksPerSecond ? 'Normal' : 'Stress'),
            ),
          ]),
        ),
      );
}
