import 'package:flutter/material.dart';
import 'app_scope.dart';
import 'holdings_screen.dart';
import 'market_screen.dart';
import 'orders_screen.dart';
import 'watchlist_screen.dart';
import '../core/money.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _i = 0;
  static const _titles = ['Watchlists', 'Market', 'Holdings', 'Orders'];

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_i]),
        actions: [
          ListenableBuilder(
            listenable: store,
            builder: (_, __) => Center(
                child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text('Wallet ${Money.fmt(store.balance)}', style: const TextStyle(fontSize: 13)),
            )),
          ),
        ],
      ),
      body: IndexedStack(index: _i, children: const [
        WatchlistScreen(),
        MarketScreen(),
        HoldingsScreen(),
        OrdersScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.star_border), label: 'Watchlists'),
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'Market'),
          NavigationDestination(icon: Icon(Icons.pie_chart_outline), label: 'Holdings'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
        ],
      ),
    );
  }
}
