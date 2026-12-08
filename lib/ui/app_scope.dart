import 'package:flutter/widgets.dart';
import '../data/market_feed.dart';
import '../data/store.dart';

/// Minimal dependency holder (no state-management package needed).
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.feed, required this.store, required super.child});
  final MarketFeed feed;
  final AppStore store;
  static AppScope of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!;
  @override
  bool updateShouldNotify(AppScope old) => false;
}
