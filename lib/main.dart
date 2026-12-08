import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/market_feed.dart';
import 'data/store.dart';
import 'ui/app_scope.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final feed = MarketFeed()..start();
  final store = AppStore(feed, prefs)..load();
  runApp(AppScope(feed: feed, store: store, child: const TradingApp()));
}

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '021 Trading',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          useMaterial3: true,
          brightness: Brightness.light,
        ),
        home: const HomeScreen(),
      );
}
