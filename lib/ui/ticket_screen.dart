import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/money.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'widgets.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key, required this.symbol});
  final String symbol;
  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  late String _symbol = widget.symbol;
  Side _side = Side.buy;
  final _qty = TextEditingController();
  bool _touched = false;

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store, feed = scope.feed;
    return Scaffold(
      appBar: AppBar(title: Text('${_side == Side.buy ? 'Buy' : 'Sell'} $_symbol')),
      body: ListenableBuilder(
        // Rebuild on every tick of THIS symbol so LTP, order value and the
        // validation message stay live while the form is open.
        listenable: Listenable.merge([feed.quote(_symbol), store, _qty]),
        builder: (context, _) {
          final ltp = feed.ltp(_symbol);
          final err = store.validateQty(_qty.text, _side, _symbol);
          final qty = int.tryParse(_qty.text.trim());
          final value = (qty != null && qty > 0) ? qty * ltp : 0;
          final held = store.holdings[_symbol]?.qty ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButtonFormField<String>(
              initialValue: _symbol,
              decoration: const InputDecoration(labelText: 'Stock', border: OutlineInputBorder()),
              items: [for (final s in kStocks) DropdownMenuItem(value: s.symbol, child: Text('${s.symbol}  ${s.name}'))],
              onChanged: (v) => setState(() => _symbol = v ?? _symbol),
            ),
            const SizedBox(height: 16),
            LiveQuote(_symbol, builder: (c, q, flash) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: flash ?? Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('LTP', style: TextStyle(color: Colors.black54)),
                    Text(Money.fmt(q.ltp), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  ]),
                  Text('${Money.fmt(q.change, signed: true)}  ${Money.pct(q.change, q.prevClose)}',
                      style: TextStyle(color: pnlColor(q.change), fontWeight: FontWeight.w600)),
                ]),
              );
            }),
            const SizedBox(height: 16),
            SegmentedButton<Side>(
              segments: const [
                ButtonSegment(value: Side.buy, label: Text('Buy')),
                ButtonSegment(value: Side.sell, label: Text('Sell')),
              ],
              selected: {_side},
              onSelectionChanged: (s) => setState(() => _side = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _qty,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              // Deliberately permissive so fractional/negative input reaches validation and shows an inline error.
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))],
              onChanged: (_) => _touched = true,
              decoration: InputDecoration(
                labelText: 'Quantity',
                border: const OutlineInputBorder(),
                helperText: _side == Side.sell ? 'You hold $held' : 'Available ${Money.fmt(store.balance)}',
                errorText: (_touched && err != null) ? err : null,
              ),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Order value (at current LTP)'),
              Text(Money.fmt(value), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: _side == Side.buy ? kUp : kDown, minimumSize: const Size.fromHeight(48)),
              onPressed: err == null
                  ? () {
                      // Executes at the LTP at this instant; re-validated inside placeOrder.
                      final r = store.placeOrder(_symbol, _side, _qty.text);
                      if (r.order == null) {
                        setState(() => _touched = true);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r.error ?? 'Order failed')));
                        return;
                      }
                      Navigator.pushReplacement(
                          context, MaterialPageRoute(builder: (_) => ConfirmationScreen(order: r.order!)));
                    }
                  : null,
              child: Text(_side == Side.buy ? 'Place Buy order' : 'Place Sell order'),
            ),
          ]);
        },
      ),
    );
  }
}

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.order});
  final Order order;
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmed'), automaticallyImplyLeading: false),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.check_circle, color: kUp, size: 72),
          const SizedBox(height: 16),
          Text('${order.side == Side.buy ? 'Bought' : 'Sold'} ${order.qty} ${order.symbol}',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text('Executed at ${Money.fmt(order.price)}'),
          Text('Order value ${Money.fmt(order.value)}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListenableBuilder(
              listenable: store, builder: (_, __) => Text('Wallet balance ${Money.fmt(store.balance)}')),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Done')),
        ]),
      ),
    );
  }
}
