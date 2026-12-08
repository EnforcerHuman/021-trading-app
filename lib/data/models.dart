class Stock {
  final String symbol;
  final String name;
  final int basePaise; // previous close
  const Stock(this.symbol, this.name, this.basePaise);
}

const kStocks = <Stock>[
  Stock('RELIANCE', 'Reliance Industries', 295000),
  Stock('TCS', 'Tata Consultancy Services', 410000),
  Stock('INFY', 'Infosys', 185000),
  Stock('HDFCBANK', 'HDFC Bank', 172000),
  Stock('ICICIBANK', 'ICICI Bank', 128000),
  Stock('SBIN', 'State Bank of India', 82000),
  Stock('ITC', 'ITC', 47500),
  Stock('LT', 'Larsen & Toubro', 365000),
  Stock('BHARTIARTL', 'Bharti Airtel', 158000),
  Stock('AXISBANK', 'Axis Bank', 118000),
];

class Quote {
  final String symbol;
  final int ltp; // paise
  final int prevClose; // paise
  final int dir; // +1 up, -1 down, 0 none (last tick)
  const Quote(this.symbol, this.ltp, this.prevClose, this.dir);
  int get change => ltp - prevClose;
}

class Watchlist {
  String id;
  String name;
  List<String> symbols;
  Watchlist(this.id, this.name, this.symbols);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};
  factory Watchlist.fromJson(Map<String, dynamic> j) =>
      Watchlist(j['id'], j['name'], List<String>.from(j['symbols']));
}

class Holding {
  final String symbol;
  final int qty;
  final int totalCost; // paise, total invested for qty held
  const Holding(this.symbol, this.qty, this.totalCost);
  /// Average cost per share in paise, rounded to nearest paisa (display only).
  int get avgCost => qty == 0 ? 0 : (totalCost * 2 + qty) ~/ (qty * 2);
  Map<String, dynamic> toJson() => {'symbol': symbol, 'qty': qty, 'cost': totalCost};
  factory Holding.fromJson(Map<String, dynamic> j) => Holding(j['symbol'], j['qty'], j['cost']);
}

enum Side { buy, sell }

class Order {
  final String id;
  final String symbol;
  final Side side;
  final int qty;
  final int price; // paise
  final DateTime at;
  const Order(this.id, this.symbol, this.side, this.qty, this.price, this.at);
  int get value => qty * price;
  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'qty': qty,
        'price': price,
        'at': at.toIso8601String()
      };
  factory Order.fromJson(Map<String, dynamic> j) => Order(j['id'], j['symbol'],
      Side.values.byName(j['side']), j['qty'], j['price'], DateTime.parse(j['at']));
}
