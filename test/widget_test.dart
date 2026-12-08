import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/data/market_feed.dart';
import 'package:trading_app/data/store.dart';
import 'package:trading_app/main.dart';
import 'package:trading_app/ui/app_scope.dart';

void main() {
  testWidgets('app boots, shows watchlist, ticket opens prefilled', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final feed = MarketFeed();
    final store = AppStore(feed, prefs)..load();
    await tester.pumpWidget(AppScope(feed: feed, store: store, child: const TradingApp()));
    expect(find.text('RELIANCE'), findsWidgets);
    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();
    expect(find.text('Buy RELIANCE'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '2');
    await tester.pump();
    await tester.tap(find.text('Place Buy order'));
    await tester.pumpAndSettle();
    expect(find.text('Order confirmed'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Holdings').last);
    await tester.pumpAndSettle();
    expect(find.text('RELIANCE'), findsWidgets);
  });
}
