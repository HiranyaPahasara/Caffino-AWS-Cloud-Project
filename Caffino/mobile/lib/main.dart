import 'package:local_auth/local_auth.dart';
import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'brand.dart';

void main() => runApp(const Caffino());
const api = String.fromEnvironment('API_URL');
const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
final names = [
  'Velvet Latte',
  'Iced Mocha',
  'Amber Espresso',
  'Cappuccino',
  'Butter Croissant',
  'Basque Cheesecake',
  'Iced Matcha',
  'Pesto Melt',
];
final notes = [
  'Espresso, steamed milk',
  'Chocolate over ice',
  'Short and intense',
  'Milk foam, cinnamon',
  'Golden, flaky layers',
  'Caramelised crust',
  'Matcha and milk',
  'Chicken, pesto, cheese',
];
final prices = [650, 750, 450, 600, 410, 690, 780, 890];
final kind = [1, 2, 1, 1, 3, 3, 2, 4];
final available = List<bool>.filled(8, true, growable: true);
final images = List<String>.filled(8, '', growable: true);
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
Widget photo(int i) {
  if (images[i].isNotEmpty)
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.network(
          Uri.parse(api).resolve(images[i]).toString(),
          fit: BoxFit.cover,
          errorBuilder: (_, e, st) => const Icon(Icons.local_cafe),
        ),
      ),
    );
  if (i >= 8) i = [0, 1, 4, 7][kind[i] - 1];
  return AspectRatio(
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
}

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

class _StoreState extends State<Store> with WidgetsBindingObserver {
  final storage = const FlutterSecureStorage();
  String get sessionKey => 'caffino.brew.$api';
  Timer? sync;
  int revision = 0;
  bool loadingMenu = false, refreshing = false, restoring = api.isNotEmpty;
  bool aiEnabled = false;
  bool get locked => busy || authBusy || restoring;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) tick();
  }

  void tick() {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)
      return;
    if (!mounted || locked || api.isEmpty) return;
    refreshMenu();
    if (cookie.isNotEmpty && [0, 3, 6].contains(tab)) refreshAccountOrders();
  }

  Future<void> refreshMenu() async {
    if (api.isEmpty || loadingMenu) return;
    loadingMenu = true;
    try {
      final r = await http
          .get(
            Uri.parse(api).resolve('/api/menu'),
            headers: {if (revision > 0) 'if-none-match': '"menu-$revision"'},
          )
          .timeout(const Duration(seconds: 10));
      if (!mounted || r.statusCode == 304 || (busy && !restoring)) return;
      if (r.statusCode != 200) throw Exception();
      final data = jsonDecode(r.body);
      final rows = List<Item>.from(data['items']);
      if (rows.length < 8 || rows.length < names.length) throw Exception();
      final changed = revision > 0 && revision != data['revision'];
      setState(() {
        for (final x in rows) {
          final int i = x['id'];
          if (i == names.length) {
            names.add('');
            notes.add('');
            prices.add(0);
            kind.add(1);
            images.add('');
            available.add(true);
          }
          names[i] = x['name'];
          notes[i] = x['note'];
          prices[i] = x['price'];
          kind[i] =
              1 + ['Hot', 'Iced', 'Bakery', 'Food'].indexOf(x['category']);
          images[i] = x['image'];
          available[i] = x['available'];
        }
        revision = data['revision'];
        aiEnabled = data['aiEnabled'] == true;
      });
      if (changed) msg('Menu updated. Check your bag before ordering.');
    } catch (_) {
      if (mounted && revision == 0 && restoring)
        msg('Menu offline. Reopen Menu to refresh.');
    } finally {
      loadingMenu = false;
    }
  }

  Future<void> remember(http.Response r) async {
    final next = r.headers['set-cookie']?.split(';').first;
    if (next == null) return;
    cookie = next;
    try {
      await storage.write(key: sessionKey, value: cookie);
    } catch (_) {
      if (mounted) msg('Session available until you close the app.');
    }
  }

  void applyUser(Item? user) {
    signedInUser = user;
    profileEmail = user?['email'];
    profilePhoto = user?['photo'];
    customer.text = user?['name'] ?? '';
  }

  Future<void> updateProfile(Item data) async {
    if (locked || signedInUser == null) return;
    setState(() => authBusy = true);
    try {
      final uri = Uri.parse(api);
      final r = await http
          .post(
            uri.resolve('/api/profile'),
            headers: {
              'origin': uri.origin,
              'content-type': 'application/json',
              'cookie': cookie,
            },
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) throw Exception();
      if (mounted) {
        setState(() => applyUser(Item.from(jsonDecode(r.body))));
        msg('Caffino profile updated.');
      }
    } catch (_) {
      if (mounted) msg('Could not save. Check your connection and sign-in.');
    } finally {
      if (mounted) setState(() => authBusy = false);
    }
  }

  Future<void> chooseImage() async {
    try {
      final id = signedInUser?['sub'];
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 75,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (!mounted || signedInUser?['sub'] != id) return;
      if (bytes.length > 310000 || bytes.first != 255) {
        msg('Choose a smaller JPEG photo.');
        return;
      }
      await updateProfile({
        'photo': 'data:image/jpeg;base64,${base64Encode(bytes)}',
      });
    } catch (_) {
      if (mounted) msg('Could not open photo.');
    }
  }

  int tab = 0, filter = 0, pickup = 0, qty = 1;
  String search = '', cookie = '';
  final GoogleSignIn googleSignIn = GoogleSignIn.instance;
  Item? signedInUser;
  String? profileEmail, profilePhoto;
  bool authBusy = false;
  bool googleInitialized = false;
  bool intro = true, busy = false;
  Item selection = item(0);
  List<int> favorites = [];
  List<Item> bag = [], orders = [];
  final scroll = ScrollController(), customer = TextEditingController();
  SharedPreferences? prefs;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (api.isNotEmpty)
      sync = Timer.periodic(const Duration(seconds: 30), (_) => tick());
    restore();
  }

  @override
  void dispose() {
    sync?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    customer.dispose();
    super.dispose();
  }

  String get key => api.isEmpty ? 'demo' : 'live';
  Future<void> restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      prefs = p;
      if (api.isNotEmpty) {
        await refreshMenu();
        cookie = await storage.read(key: sessionKey) ?? '';
        if (cookie.isNotEmpty) {
          final r = await http
              .get(
                Uri.parse(api).resolve('/api/me'),
                headers: {'cookie': cookie},
              )
              .timeout(const Duration(seconds: 12));
          if (r.statusCode != 200) throw Exception();
          await remember(r);
          if (!mounted) return;
          applyUser(jsonDecode(r.body)['user']);
          await refreshAccountOrders();
        }
      }
      if (!mounted) return;
      setState(() {
        bag = List<Item>.from(
          jsonDecode(p.getString('bag_$key') ?? '[]'),
        ).where((v) => v['i'] < names.length).toList();
        favorites = List<int>.from(
          jsonDecode(p.getString('favorites') ?? '[]'),
        );
        if (api.isEmpty)
          orders = List<Item>.from(jsonDecode(p.getString(key) ?? '[]'));
      });
    } catch (_) {
      if (mounted) msg('Could not restore your session. Reopen when online.');
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  Future<void> loginWithGoogle() async {
    if (authBusy || busy) return;
    if (api.isEmpty || googleClientId.isEmpty) {
      msg('Google login requires cloud configuration.');
      return;
    }
    setState(() => authBusy = true);
    try {
      if (!googleInitialized) {
        await googleSignIn.initialize(serverClientId: googleClientId);
        googleInitialized = true;
      }
      final account = await googleSignIn.authenticate();
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: brown,
          title: const Text('Continue to Caffino?'),
          content: Text(
            'Sign in as ${account.email}? Your guest orders in this session will join this account.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        await googleSignIn.signOut();
        return;
      }
      final local = LocalAuthentication();
      if (await local.isDeviceSupported() &&
          !await local.authenticate(
            localizedReason: 'Confirm your Caffino sign-in',
          )) {
        await googleSignIn.signOut();
        return;
      }
      final token = account.authentication.idToken;
      if (token == null) throw Exception('Missing Google ID token');
      final uri = Uri.parse(api);
      final response = await http
          .post(
            uri.resolve('/api/login'),
            headers: {
              'content-type': 'application/json',
              'origin': uri.origin,
              if (cookie.isNotEmpty) 'cookie': cookie,
            },
            body: jsonEncode({'token': token}),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) throw Exception('Authentication failed');
      await remember(response);
      final user = Item.from(jsonDecode(response.body));
      if (!mounted) return;
      setState(() {
        applyUser(user);
        orders = [];
      });
      msg('Welcome, ${user['name']}!');
      await refreshAccountOrders();
    } catch (_) {
      if (mounted) msg('Google sign-in was cancelled or failed.');
    } finally {
      if (mounted) setState(() => authBusy = false);
    }
  }

  Future<void> refreshAccountOrders() async {
    if (refreshing || api.isEmpty || cookie.isEmpty) return;
    refreshing = true;
    final sent = cookie;
    final count = orders.length;
    try {
      final response = await http
          .get(
            Uri.parse(api).resolve('/api/orders'),
            headers: {'cookie': cookie},
          )
          .timeout(const Duration(seconds: 12));
      if (!mounted ||
          authBusy && signedInUser == null ||
          sent != cookie ||
          busy ||
          count != orders.length)
        return;
      if (response.headers.containsKey('set-cookie')) {
        await remember(response);
        if (!mounted) return;
        setState(() {
          applyUser(null);
          orders = [];
        });
        msg('Session expired. Please sign in again.');
        return;
      }
      if (response.statusCode != 200) throw Exception('Orders unavailable');
      final data = jsonDecode(response.body);
      final list = data is List ? data : data['orders'] as List;
      if (!mounted) return;
      setState(() => orders = List<Item>.from(list));
    } catch (_) {
      if (mounted) msg('Could not refresh account orders.');
    } finally {
      refreshing = false;
    }
  }

  Future<void> confirmLogout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of Caffino?'),
        content: const Text('Your orders will stay in your account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) await logoutGoogle();
  }

  Future<void> logoutGoogle() async {
    if (authBusy || busy) return;
    setState(() => authBusy = true);
    try {
      final uri = Uri.parse(api);
      final response = await http
          .post(
            uri.resolve('/api/logout'),
            headers: {
              'content-type': 'application/json',
              'origin': uri.origin,
              if (cookie.isNotEmpty) 'cookie': cookie,
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) throw Exception('Logout failed');
      cookie = '';
      var clean = true;
      try {
        await storage.delete(key: sessionKey);
      } catch (_) {
        clean = false;
      }
      if (!mounted) return;
      setState(() {
        signedInUser = null;
        profileEmail = null;
        profilePhoto = null;
        customer.clear();
        orders = [];
      });
      save();
      go(0);
      try {
        if (!googleInitialized && googleClientId.isNotEmpty) {
          await googleSignIn.initialize(serverClientId: googleClientId);
          googleInitialized = true;
        }
        if (googleInitialized) await googleSignIn.signOut();
      } catch (_) {
        clean = false;
      }
      if (mounted)
        msg(
          clean
              ? 'Logged out of Caffino.'
              : 'Logged out of Caffino. Device cleanup was incomplete.',
        );
    } catch (_) {
      if (mounted) msg('Could not complete sign-out.');
    } finally {
      if (mounted) setState(() => authBusy = false);
    }
  }

  void openProfile() => go(7);

  Widget profileAvatar(double radius) {
    final url = profilePhoto;
    return CircleAvatar(
      radius: radius,
      backgroundColor: gold,
      child: ClipOval(
        child: url == null || url.isEmpty
            ? Icon(Icons.person_outline, color: dark, size: radius)
            : url.startsWith('data:image/jpeg;base64,')
            ? Image.memory(
                base64Decode(url.split(',').last),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, e, st) => const Icon(Icons.person),
              )
            : Image.network(
                url,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, error, stack) =>
                    Icon(Icons.person, color: dark, size: radius),
              ),
      ),
    );
  }

  Future<void> editDisplayName() async {
    final user = signedInUser;
    if (user == null || authBusy || busy) return;
    String name = user['name']?.toString() ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: brown,
        title: const Text('Edit display name'),
        content: TextFormField(
          initialValue: name,
          maxLength: 40,
          autofocus: true,
          onChanged: (value) => name = value,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (name.trim().isNotEmpty) Navigator.pop(ctx, name.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || result == null || signedInUser != user) return;
    await updateProfile({'name': result});
  }

  List<Widget> profile() => [
    label('Your Caffino account'),
    Row(
      children: [
        Expanded(
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text('MY PROFILE.', style: heading(34)),
          ),
        ),
        if (signedInUser != null)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: cream,
              backgroundColor: brown,
              side: const BorderSide(color: light),
            ),
            onPressed: locked ? null : confirmLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(authBusy ? 'Wait…' : 'Log out'),
          ),
      ],
    ),
    gap,
    panel(
      Column(
        children: [
          profileAvatar(44),
          gap,
          Text(
            signedInUser?['name']?.toString() ?? 'Coffee lover',
            textAlign: TextAlign.center,
            style: heading(26),
          ),
          const SizedBox(height: 6),
          Text(
            profileEmail ?? 'Make every coffee moment yours.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: light),
          ),
          gap,
          if (signedInUser == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xff202124),
                  padding: const EdgeInsets.all(14),
                ),
                onPressed: locked ? null : loginWithGoogle,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'G',
                      style: TextStyle(
                        color: Color(0xff4285f4),
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          authBusy ? 'Signing in…' : 'Sign in with Google',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            TextButton.icon(
              onPressed: locked ? null : chooseImage,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Change photo'),
            ),
            if (profilePhoto?.startsWith('data:') == true)
              TextButton(
                onPressed: locked ? null : () => updateProfile({'photo': ''}),
                child: const Text('Use Google photo'),
              ),
            const Text('Signed in with Google', style: TextStyle(color: gold)),
            TextButton.icon(
              onPressed: locked ? null : editDisplayName,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit display name'),
            ),
          ],
        ],
      ),
    ),
    gap,
    panel(
      // Paint tile highlights above the decorated coffee panel.
      Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.receipt_long, color: gold),
              title: const Text('My orders'),
              subtitle: const Text('View your coffee receipts'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => go(6),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.card_giftcard, color: gold),
              title: const Text('Coffee Passport'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => go(3),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.favorite_border, color: gold),
              title: const Text('Favorites'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                go(1);
                filter = 5;
                search = "";
              },
            ),
          ],
        ),
      ),
    ),
  ];

  void save() {
    prefs?.setString('bag_$key', jsonEncode(bag));
    prefs?.setString('favorites', jsonEncode(favorites));
    if (api.isEmpty) prefs?.setString(key, jsonEncode(orders));
  }

  void msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  final _history =
      <
        ({
          int page,
          double offset,
          Item selection,
          int qty,
          int filter,
          String search,
        })
      >[];
  void previousPage() {
    if (intro) {
      setState(() => intro = false);
      return;
    }
    if (_history.isEmpty) {
      go(0);
      return;
    }
    final previous = _history.removeLast();
    selection = previous.selection;
    qty = previous.qty;
    filter = previous.filter;
    search = previous.search;
    go(previous.page, back: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && tab == previous.page && scroll.hasClients) {
        scroll.jumpTo(
          previous.offset
              .clamp(0.0, scroll.position.maxScrollExtent)
              .toDouble(),
        );
      }
    });
  }

  void go(int n, {bool back = false}) {
    if (n == 1 || n == 4) refreshMenu();
    if (n == 6 || n == 3) refreshAccountOrders();
    if (n == 2) {
      barista();
      return;
    }
    FocusScope.of(context).unfocus();
    if (n == 0) {
      _history.clear();
    } else if (!back && n != tab) {
      _history.add((
        page: tab,
        offset: scroll.hasClients ? scroll.offset : 0.0,
        selection: selection,
        qty: qty,
        filter: filter,
        search: search,
      ));
      if (_history.length > 60) _history.removeAt(1);
    }
    setState(() => tab = n);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void studio(int i) {
    if (!available[i]) {
      msg('Currently unavailable.');
      return;
    }
    go(5);
    selection = item(i);
    qty = 1;
  }

  void add(List<Item> list) {
    if (restoring ||
        busy ||
        list.any((v) => v['i'] >= available.length || !available[v['i']])) {
      msg('Check item availability.');
      return;
    }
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
    if (locked || bag.isEmpty) return;
    if (api.isNotEmpty && revision == 0) {
      await refreshMenu();
      if (mounted) msg('Review the menu before checkout.');
      return;
    }
    if (bag.any((v) => !available[v['i']])) {
      msg('Remove unavailable items first.');
      return;
    }
    setState(() => busy = true);
    try {
      Item data = {
        'items': List<Item>.from(bag),
        if (api.isNotEmpty) 'revision': revision,
        if (signedInUser != null) 'account': signedInUser!['sub'],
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
        if (r.statusCode == 409) {
          if (mounted) {
            msg('Menu changed. Review your bag.');
            setState(() => busy = false);
            await refreshMenu();
          }
          return;
        }
        if (r.statusCode == 401) {
          if (mounted) {
            setState(() {
              applyUser(null);
              orders = [];
            });
            msg('Please sign in again.');
          }
          return;
        }
        if (r.statusCode != 201) throw Exception();
        await remember(r);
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
    final count = orders.where((o) => o['status'] == stages.last).length;
    final n = count == 0 ? 0 : (count - 1) % 10 + 1;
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
            const SizedBox(height: 6),
            Text(
              '1 stamp per collected order · ${count ~/ 10} full cards',
              style: const TextStyle(color: light, fontSize: 12),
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
                        child: i < n ? img('bean.png', 16) : null,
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
      Latte(
        () => available[0] ? studio(0) : go(1),
        title: names[0],
        available: available[0],
      ),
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
        if (available[i] &&
            (filter == 0 ||
                filter == kind[i] ||
                filter == 5 && favorites.contains(i)) &&
            '${names[i]} ${notes[i]}'.toLowerCase().contains(
              search.toLowerCase(),
            ))
          i,
    ];
    return [
      if (available[0] && available[4])
        panel(
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label('Morning pair'),
                    Text('${names[0]} &\n${names[4]}', style: heading(26)),
                    gap,
                    action(
                      'Add both · ${prices[0] + prices[4]}',
                      () => add([item(0), item(4)]),
                    ),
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
      GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 17,
          crossAxisSpacing: 12,
          mainAxisExtent:
              (MediaQuery.sizeOf(context).width.clamp(0, 428) - 52) / 2 + 85,
        ),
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
          title: Text(
            available[bag[j]['i']]
                ? names[bag[j]['i']]
                : 'Unavailable · ${names[bag[j]['i']]}',
          ),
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
        busy || authBusy ? null : checkout,
      ),
    ],
  ];
  List<Widget> history() => [
    label(
      api.isEmpty
          ? 'Offline demo'
          : signedInUser != null
          ? 'Account orders'
          : 'Guest receipts',
    ),
    Text('MY ORDERS', style: heading(34)),
    if (api.isNotEmpty)
      TextButton.icon(
        onPressed: refreshAccountOrders,
        icon: const Icon(Icons.refresh),
        label: const Text('Refresh status'),
      ),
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
              Text(
                '${v['name'] ?? (v['i'] < names.length ? names[v['i']] : 'Menu item')} · ${v['i'] < names.length ? summary(v) : ''}',
              ),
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
    bool waiting = false;
    final online = aiEnabled && signedInUser != null;
    void askLocal(String text) {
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
      result =
          [
                for (int i = 0; i < names.length; i++)
                  if (q.contains(names[i].toLowerCase()) ||
                      (q.length > 2 && names[i].toLowerCase().contains(q)))
                    i,
                target,
                ...List.generate(names.length, (i) => i),
              ]
              .where(
                (i) =>
                    available[i] &&
                    (prices[i] < budget ||
                        !q.contains('under') && prices[i] == budget) &&
                    (!q.contains('iced') || kind[i] == 2) &&
                    (!q.contains('coffee') || (kind[i] < 3 && i != 6)),
              )
              .firstOrNull;
      message = result == null
          ? 'No drink at that budget. Try another amount.'
          : null;
    }

    Future<void> submit(String q, BuildContext ctx, StateSetter update) async {
      if (waiting || q.trim().isEmpty) return;
      if (!online) {
        update(() => askLocal(q));
        return;
      }
      update(() {
        waiting = true;
        result = null;
        message = 'Asking BrewAI…';
      });
      try {
        final uri = Uri.parse(api);
        final r = await http
            .post(
              uri.resolve('/api/ai'),
              headers: {
                'content-type': 'application/json',
                'cookie': cookie,
                'origin': uri.origin,
              },
              body: jsonEncode({'question': q}),
            )
            .timeout(const Duration(seconds: 25));
        if (r.statusCode != 200) throw Exception();
        if (ctx.mounted) update(() => message = jsonDecode(r.body)['answer']);
      } catch (_) {
        if (ctx.mounted)
          update(() {
            askLocal(q);
            message = 'BrewAI unavailable. Showing local menu matches.';
          });
      } finally {
        if (ctx.mounted) update(() => waiting = false);
      }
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
              Text(
                online
                    ? 'Ask about today’s menu'
                    : 'Local menu guide · What sounds good today?',
              ),
              gap,
              chips(
                [
                  'Something iced',
                  'Under Rs. 600',
                  'A pastry',
                  'Strong coffee',
                ],
                -1,
                (i) => submit(
                  ['iced', 'under 600', 'pastry', 'strong coffee'][i],
                  c,
                  update,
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
                maxLength: 500,
                onSubmitted: (q) => submit(q, c, update),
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
        const Text(
          'Staff mark an order Collected when you pick it up. Each pickup fills one circle. Ten stamps complete a card. This tracks visits only, with no automatic discount.',
        ),
        gap,
        action('My orders', () => go(6)),
      ],
      cart,
      detail,
      history,
      profile,
    ];
    return PopScope<Object?>(
      canPop: tab == 0 && !intro,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) previousPage();
      },
      child: Scaffold(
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
                    padding: const EdgeInsets.fromLTRB(20, 19, 20, 115),
                    children: [
                      Row(
                        children: [
                          if (tab != 0)
                            IconButton(
                              tooltip: 'Back',
                              onPressed: previousPage,
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: GestureDetector(
                                  onTap: () => setState(() => intro = true),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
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
                            onPressed: locked ? null : openProfile,
                            tooltip: 'My profile',
                            icon: profileAvatar(16),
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
      ),
    );
  }
}
