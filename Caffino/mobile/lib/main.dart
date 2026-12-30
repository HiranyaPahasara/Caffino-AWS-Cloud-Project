import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'brand.dart';

void main() => runApp(const Caffino());
const api = String.fromEnvironment('API_URL');
const names = [
  'Velvet Latte',
  'Iced Mocha',
  'Amber Espresso',
  'Cappuccino',
  'Butter Croissant',
  'Basque Cheesecake',
  'Iced Matcha',
  'Pesto Melt',
];
const notes = [
  'Espresso, steamed milk',
  'Chocolate over ice',
  'Short and intense',
  'Milk foam, cinnamon',
  'Golden, flaky layers',
  'Caramelised crust',
  'Matcha and milk',
  'Chicken, pesto, cheese',
];
const prices = [650, 750, 450, 600, 410, 690, 780, 890];
const kind = [1, 2, 1, 1, 3, 3, 2, 4];
const options = [
  ['Small', 'Regular', 'Large'],
  ['Fresh milk', 'Oat +120', 'Black'],
  ['Single', 'Double', 'Triple'],
  ['None', 'Light', 'Regular', 'Extra'],
];
const groups = ['Cup size', 'Milk', 'Espresso shots', 'Sweetness'];
const times = ['ASAP', 'In 20 minutes', 'In 40 minutes'];
const stages = ['Received', 'Brewing', 'Ready', 'Collected'];
typedef Item = Map<String, dynamic>;
Item item(int i) => {
  'i': i,
  's': [0, i == 2 ? 2 : 0, 0, i == 2 ? 0 : 1],
};
int price(Item v) {
  final int i = v['i'];
  final List s = v['s'];
  return prices[i] +
      (kind[i] < 3
          ? 100 * ((s[0] as int) + (s[2] as int)) + (s[1] == 1 ? 120 : 0)
          : 0);
}

String summary(Item v) {
  int i = v['i'];
  return kind[i] > 2
      ? notes[i]
      : [
          for (int j = 0; j < 4; j++)
            if (!(i == 6 && j == 2)) options[j][v['s'][j]],
        ].join(' · ');
}

int total(List<Item> list) => list.fold(0, (n, v) => n + price(v));
String money(int n) => 'Rs. $n';
Widget photo(int i) => AspectRatio(
  aspectRatio: 1,
  child: ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: FractionallySizedBox(
      widthFactor: 2.03,
      heightFactor: 2.03,
      alignment: Alignment(i.isEven ? -1 : 1, i % 4 < 2 ? -1 : 1),
      child: Image.asset(
        i < 4 ? 'assets/coffee.webp' : 'assets/snack.webp',
        fit: BoxFit.cover,
      ),
    ),
  ),
);

class Caffino extends StatelessWidget {
  const Caffino({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Caffino',
    theme: ThemeData(
      fontFamily: 'Nunito',
      brightness: Brightness.dark,
      scaffoldBackgroundColor: dark,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        onPrimary: dark,
        surface: brown,
        onSurface: cream,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    home: const Store(),
  );
}

class Store extends StatefulWidget {
  const Store({super.key});
  @override
  State<Store> createState() => _StoreState();
}

class _StoreState extends State<Store> {
  int tab = 0, filter = 0, pickup = 0, qty = 1;
  String search = '', cookie = '';
  bool intro = true, busy = false;
  Item selection = item(0);
  List<int> favorites = [];
  List<Item> bag = [], orders = [];
  final scroll = ScrollController(), customer = TextEditingController();
  SharedPreferences? prefs;
  @override
  void initState() {
    super.initState();
    restore();
  }

  @override
  void dispose() {
    scroll.dispose();
    customer.dispose();
    super.dispose();
  }

  String get key => api.isEmpty ? 'demo' : 'live';
  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      prefs = p;
      bag = List<Item>.from(jsonDecode(p.getString('bag') ?? '[]'));
      favorites = List<int>.from(jsonDecode(p.getString('favorites') ?? '[]'));
      orders = List<Item>.from(jsonDecode(p.getString(key) ?? '[]'));
    });
  }

  void save() {
    prefs?.setString('bag', jsonEncode(bag));
    prefs?.setString('favorites', jsonEncode(favorites));
    prefs?.setString(key, jsonEncode(orders));
  }

  void msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  void go(int n) {
    if (n == 2) {
      barista();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => tab = n);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void studio(int i) {
    selection = item(i);
    qty = 1;
    go(5);
  }

  void add(List<Item> list) {
    if (bag.length + list.length > 25) {
      msg('Maximum 25 items');
      return;
    }
    bag.addAll(list);
    save();
    go(4);
  }

  Future<void> checkout() async {
    if (customer.text.trim().isEmpty) {
      msg('Enter a pickup name');
      return;
    }
    if (busy || bag.isEmpty) return;
    setState(() => busy = true);
    try {
      Item data = {
        'items': List<Item>.from(bag),
        'name': customer.text.trim(),
        'pickup': times[pickup],
      };
      if (api.isEmpty) {
        data.addAll({
          'id': DateTime.now().millisecondsSinceEpoch.toString().substring(6),
          'status': stages.first,
          'total': total(bag),
        });
      } else {
        final uri = Uri.parse(api);
        final r = await http
            .post(
              uri.resolve('/api/orders'),
              headers: {
                'content-type': 'application/json',
                'origin': uri.origin,
                if (cookie.isNotEmpty) 'cookie': cookie,
              },
              body: jsonEncode(data),
            )
            .timeout(const Duration(seconds: 12));
        if (r.statusCode != 201) throw Exception();
        cookie = r.headers['set-cookie']?.split(';').first ?? cookie;
        data = jsonDecode(r.body);
      }
      if (!mounted) return;
      orders.insert(0, data);
      bag = [];
      save();
      go(6);
    } catch (_) {
      if (mounted)
        msg('Order unconfirmed. Check with the café before retrying.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget passport() {
    int n = orders.where((o) => o['status'] == stages.last).length % 10;
    return GestureDetector(
      onTap: () => go(3),
      child: panel(
        Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Coffee Passport',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text('$n / 10  '),
                const Icon(Icons.arrow_forward, size: 16),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: List.generate(
                10,
                (i) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < n ? edge : null,
                          border: Border.all(color: light),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: i == 9
                            ? const FittedBox(
                                child: Icon(Icons.card_giftcard, color: gold),
                              )
                            : img('bean.png', 16),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> home() {
    final h = DateTime.now().hour;
    return [
      label('Colombo 07   ·   Coffee House'),
      const SizedBox(height: 6),
      Text(
        'GOOD ${h < 12
            ? 'MORNING'
            : h < 18
            ? 'AFTERNOON'
            : 'EVENING'}.',
        style: heading(33),
      ),
      gap,
      Latte(() => studio(0)),
      const SizedBox(height: 8),
      const Text(
        'Tap the cup to change the latte art',
        style: TextStyle(fontSize: 12, color: light),
      ),
      gap,
      passport(),
      gap,
      ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: barista,
        leading: CircleAvatar(backgroundColor: gold, child: img('ai.png', 24)),
        title: const Text(
          'Ask BrewAI',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Find a drink for your mood'),
        trailing: const Icon(Icons.arrow_forward),
      ),
    ];
  }

  Widget chips(List<String> labels, int index, ValueChanged<int> onTap) => Wrap(
    spacing: 5,
    runSpacing: 4,
    children: [
      for (int j = 0; j < labels.length; j++)
        ChoiceChip(
          showCheckmark: false,
          selected: j == index,
          selectedColor: gold,
          backgroundColor: dark,
          shape: const StadiumBorder(),
          side: const BorderSide(color: edge),
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          label: labels[j] == '♡'
              ? Icon(
                  Icons.favorite_border,
                  size: 15,
                  color: index == j ? dark : cream,
                )
              : Text(
                  labels[j],
                  style: TextStyle(
                    color: index == j ? dark : cream,
                    fontSize: 12,
                  ),
                ),
          onSelected: (_) => onTap(j),
        ),
    ],
  );
  List<Widget> menu() {
    final ids = [
      for (int i = 0; i < names.length; i++)
        if ((filter == 0 ||
                filter == kind[i] ||
                filter == 5 && favorites.contains(i)) &&
            '${names[i]} ${notes[i]}'.toLowerCase().contains(
              search.toLowerCase(),
            ))
          i,
    ];
    return [
      panel(
        Row(
          children: [
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label('Morning pair'),
                  Text('LATTE &\nCROISSANT.', style: heading(26)),
                  gap,
                  action('Add both · 1,060', () => add([item(0), item(4)])),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(flex: 4, child: ClipOval(child: photo(4))),
          ],
        ),
        color: const Color(0xff793c20),
      ),
      gap,
      Text('COFFEE MENU', style: heading(27)),
      gap,
      TextFormField(
        initialValue: search,
        onChanged: (s) => setState(() => search = s),
        decoration: const InputDecoration(
          hintText: 'Search coffee, pastries and more',
          prefixIcon: Icon(Icons.search),
        ),
      ),
      const SizedBox(height: 10),
      chips(
        ['All', 'Hot', 'Iced', 'Bakery', 'Food', '♡'],
        filter,
        (j) => setState(() => filter = j),
      ),
      gap,
      if (ids.isEmpty) const Text('No matching items.'),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 17,
        crossAxisSpacing: 12,
        childAspectRatio: .65,
        children: [
          for (final i in ids)
            GestureDetector(
              onTap: () => studio(i),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  photo(i),
                  const SizedBox(height: 7),
                  FittedBox(
                    child: Text(names[i].toUpperCase(), style: heading(20)),
                  ),
                  Text(
                    notes[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: light, fontSize: 12),
                  ),
                  Text('${money(prices[i])}  +'),
                ],
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> detail() {
    final int i = selection['i'];
    final List s = selection['s'];
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(onPressed: () => go(1), child: const Text('Back to menu')),
          IconButton(
            onPressed: () {
              setState(() {
                if (!favorites.remove(i)) favorites.add(i);
              });
              save();
            },
            icon: Icon(
              favorites.contains(i) ? Icons.favorite : Icons.favorite_border,
            ),
          ),
        ],
      ),
      photo(i),
      gap,
      Text(names[i].toUpperCase(), style: heading(30)),
      Text(notes[i]),
      gap,
      if (kind[i] < 3)
        for (int j = 0; j < 4; j++)
          if (i != 6 || j != 2) ...[
            Text(groups[j]),
            chips(
              i == 6 && j == 1 ? options[j].take(2).toList() : options[j],
              s[j],
              (k) => setState(() => s[j] = k),
            ),
          ],
      Row(
        children: [
          const Expanded(child: Text('Quantity')),
          IconButton(
            onPressed: qty == 1 ? null : () => setState(() => qty--),
            icon: const Icon(Icons.remove),
          ),
          Text('$qty'),
          IconButton(
            onPressed: qty == 10 ? null : () => setState(() => qty++),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      action(
        'Add to bag · ${money(price(selection) * qty)}',
        () => add(List.filled(qty, selection)),
      ),
    ];
  }

  List<Widget> cart() => [
    label('Pickup · Colombo 07'),
    Text('YOUR BAG.', style: heading(35)),
    gap,
    if (bag.isEmpty)
      action('Explore menu', () => go(1))
    else ...[
      for (int j = 0; j < bag.length; j++)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: SizedBox(width: 52, child: photo(bag[j]['i'])),
          title: Text(names[bag[j]['i']]),
          subtitle: Text('${summary(bag[j])}\n${money(price(bag[j]))}'),
          trailing: IconButton(
            onPressed: busy
                ? null
                : () {
                    setState(() => bag.removeAt(j));
                    save();
                  },
            icon: const Icon(Icons.close),
          ),
        ),
      gap,
      TextField(
        controller: customer,
        maxLength: 40,
        decoration: const InputDecoration(labelText: 'Pickup name'),
      ),
      chips(times, pickup, (i) => setState(() => pickup = i)),
      Text(api.isEmpty ? 'Offline demo · no real pickup' : 'Pay at pickup'),
      gap,
      action(
        '${api.isEmpty ? 'Place demo order' : 'Place order'} · ${money(total(bag))}',
        busy ? null : checkout,
      ),
    ],
  ];
  List<Widget> history() => [
    label(api.isEmpty ? 'Offline demo' : 'Local receipts'),
    Text('MY ORDERS', style: heading(34)),
    gap,
    if (orders.isEmpty) const Text('No orders yet.'),
    for (final o in orders) ...[
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('#${o['id']} · ${o['status']}'),
            Text('${o['name']} · ${o['pickup']}'),
            for (final v in o['items'])
              Text('${names[v['i']]} · ${summary(v)}'),
            Text(money(o['total'])),
            gap,
            action('Order again', () => add(List<Item>.from(o['items']))),
            if (api.isEmpty && o['status'] != stages.last)
              TextButton(
                onPressed: () {
                  setState(
                    () => o['status'] = stages[stages.indexOf(o['status']) + 1],
                  );
                  save();
                },
                child: const Text('Advance demo status'),
              ),
          ],
        ),
      ),
      gap,
    ],
  ];
  void barista() {
    int? result;
    String? message;
    void ask(String text) {
      final q = text.toLowerCase();
      final budget =
          int.tryParse(
            RegExp(r'\d+').firstMatch(q.replaceAll(',', ''))?.group(0) ?? '',
          ) ??
          100000;
      final target = q.contains('matcha')
          ? 6
          : q.contains('pastry')
          ? 4
          : q.contains('strong')
          ? 2
          : q.contains('sweet') || q.contains('iced')
          ? 1
          : 0;
      result = [target, 0, 3, 2, 1, 6, 4, 5, 7]
          .where(
            (i) =>
                (prices[i] < budget ||
                    !q.contains('under') && prices[i] == budget) &&
                (!q.contains('iced') || kind[i] == 2) &&
                (!q.contains('coffee') || i < 4),
          )
          .firstOrNull;
      message = result == null
          ? 'No drink at that budget. Try another amount.'
          : null;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: dark,
      builder: (ctx) => StatefulBuilder(
        builder: (c, update) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            22,
            20,
            22,
            MediaQuery.viewInsetsOf(c).bottom + 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: gold, child: img('ai.png', 24)),
                  const SizedBox(width: 12),
                  Expanded(child: Text('BREWAI', style: heading(26))),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              gap,
              const Text('Offline menu guide · What sounds good today?'),
              gap,
              chips(
                [
                  'Something iced',
                  'Under Rs. 600',
                  'A pastry',
                  'Strong coffee',
                ],
                -1,
                (i) => update(
                  () =>
                      ask(['iced', 'under 600', 'pastry', 'strong coffee'][i]),
                ),
              ),
              if (message != null) Text(message!),
              if (result != null)
                ListTile(
                  leading: SizedBox(width: 52, child: photo(result!)),
                  title: Text(names[result!]),
                  subtitle: Text(money(prices[result!])),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () {
                    Navigator.pop(ctx);
                    studio(result!);
                  },
                ),
              gap,
              TextField(
                textInputAction: TextInputAction.send,
                onSubmitted: (q) => update(() => ask(q)),
                decoration: const InputDecoration(
                  hintText: 'Ask about a coffee…',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      home,
      menu,
      home,
      () => [
        Text('COFFEE PASSPORT', style: heading(30)),
        gap,
        img('art.webp', 240),
        passport(),
        gap,
        const Text('One stamp per collected order.'),
        gap,
        action('My orders', () => go(6)),
      ],
      cart,
      detail,
      history,
    ];
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 428),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/bg.webp', fit: BoxFit.cover),
              SafeArea(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(20, 19, 20, 145),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: GestureDetector(
                                onTap: () => setState(() => intro = true),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    img('bean.png', 30),
                                    const SizedBox(width: 5),
                                    Text('C', style: heading(37)),
                                    Text('AFFINO', style: heading(30)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => go(6),
                          child: const Text('My orders'),
                        ),
                        IconButton.filledTonal(
                          onPressed: () => go(6),
                          icon: const Icon(Icons.person_outline, color: gold),
                          style: IconButton.styleFrom(backgroundColor: brown),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    ...screens[tab](),
                  ],
                ),
              ),
              if (MediaQuery.viewInsetsOf(context).bottom == 0)
                Positioned(
                  left: 15,
                  right: 15,
                  bottom: 13 + MediaQuery.paddingOf(context).bottom,
                  child: Dock(tab == 5 ? 1 : tab, bag.length, go),
                ),
              if (intro) Intro(() => setState(() => intro = false)),
            ],
          ),
        ),
      ),
    );
  }
}
