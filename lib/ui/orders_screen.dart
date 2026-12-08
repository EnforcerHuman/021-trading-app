import 'package:flutter/material.dart';
import '../core/money.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'widgets.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.orders.isEmpty) return const Center(child: Text('No orders yet.'));
        return ListView.separated(
          itemCount: store.orders.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (c, i) {
            final o = store.orders[i];
            final buy = o.side == Side.buy;
            final t = o.at;
            String two(int n) => n.toString().padLeft(2, '0');
            return ListTile(
              dense: true,
              leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: buy ? kUp : kDown,
                  child: Text(buy ? 'B' : 'S', style: const TextStyle(color: Colors.white, fontSize: 12))),
              title: Text('${o.symbol}  ${o.qty} @ ${Money.fmt(o.price)}'),
              subtitle: Text('${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}'),
              trailing: Text(Money.fmt(o.value), style: const TextStyle(fontWeight: FontWeight.w600)),
            );
          },
        );
      },
    );
  }
}
