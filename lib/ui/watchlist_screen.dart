import 'package:flutter/material.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'ticket_screen.dart';
import 'widgets.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});
  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String? _selectedId;

  Future<String?> _prompt(String title, [String initial = '']) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Save')),
        ],
      ),
    );
  }

  Future<void> _pickStock(Watchlist w) async {
    final store = AppScope.of(context).store;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(children: [
          const ListTile(title: Text('Add stock', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final s in kStocks)
            ListTile(
              title: Text(s.symbol),
              subtitle: Text(s.name),
              trailing: w.symbols.contains(s.symbol) ? const Icon(Icons.check, color: kUp) : const Icon(Icons.add),
              enabled: !w.symbols.contains(s.symbol),
              onTap: () {
                store.addToWatchlist(w.id, s.symbol);
                Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final lists = store.watchlists;
        if (lists.isEmpty) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('No watchlists yet'),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final n = await _prompt('New watchlist');
                  if (n != null) store.createWatchlist(n);
                },
                child: const Text('Create watchlist'),
              ),
            ]),
          );
        }
        final w = lists.firstWhere((w) => w.id == _selectedId, orElse: () => lists.first);
        _selectedId = w.id;
        return Column(children: [
          SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              for (final l in lists)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: ChoiceChip(
                    label: Text('${l.name} (${l.symbols.length})'),
                    selected: l.id == w.id,
                    onSelected: (_) => setState(() => _selectedId = l.id),
                  ),
                ),
              IconButton(
                tooltip: 'New watchlist',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () async {
                  final n = await _prompt('New watchlist');
                  if (n != null) setState(() => _selectedId = store.createWatchlist(n).id);
                },
              ),
            ]),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton.icon(
                onPressed: () => _pickStock(w), icon: const Icon(Icons.add), label: const Text('Add stock')),
            TextButton.icon(
              onPressed: () async {
                final n = await _prompt('Rename watchlist', w.name);
                if (n != null) store.renameWatchlist(w.id, n);
              },
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('Rename'),
            ),
            TextButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('Delete "${w.name}"?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok == true) {
                  _selectedId = null;
                  store.deleteWatchlist(w.id);
                }
              },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete'),
            ),
          ]),
          const Divider(height: 1),
          Expanded(
            child: w.symbols.isEmpty
                ? const Center(child: Text('This watchlist is empty.\nTap "Add stock" to add some.', textAlign: TextAlign.center))
                : ReorderableListView.builder(
                    // Key by symbol: each row stays bound to its own symbol's notifier after reorder.
                    itemCount: w.symbols.length,
                    onReorder: (a, b) => store.reorderInWatchlist(w.id, a, b),
                    itemBuilder: (c, i) {
                      final s = w.symbols[i];
                      return Dismissible(
                        key: ValueKey('wl_${w.id}_$s'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                            color: kDown,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(Icons.delete, color: Colors.white)),
                        onDismissed: (_) => store.removeFromWatchlist(w.id, s),
                        child: QuoteRow(
                          s,
                          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => TicketScreen(symbol: s))),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              tooltip: 'Remove',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => store.removeFromWatchlist(w.id, s),
                            ),
                            ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ]);
      },
    );
  }
}
