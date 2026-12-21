import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'عطاء',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF175C8C)),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  bool subscribed = false;
  List<Map<String, dynamic>> items = [
    {'name': 'مكتب دراسة', 'city': 'الرياض', 'requested': false},
    {'name': 'عربة أطفال', 'city': 'جدة', 'requested': false},
  ];
  final name = TextEditingController();
  final city = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    name.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('items');
    if (!mounted) return;
    setState(() {
      subscribed = p.getBool('subscribed') ?? false;
      if (saved != null) {
        items = List<Map<String, dynamic>>.from(jsonDecode(saved));
      }
    });
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('items', jsonEncode(items));
    await p.setBool('subscribed', subscribed);
  }

  Future<void> request(Map<String, dynamic> item) async {
    if (!subscribed) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('اشتراك المستفيد'),
          content: const Text('10 ريال شهرياً. تجربة فقط، لن يُخصم أي مبلغ.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('اشترك (تجريبي)')),
          ],
        ),
      );
      if (ok != true) return;
      subscribed = true;
    }
    setState(() => item['requested'] = true);
    await save();
  }

  void donate() {
    if (name.text.trim().isEmpty || city.text.trim().isEmpty) return;
    setState(() {
      items.insert(0, {
        'name': name.text.trim(),
        'city': city.text.trim(),
        'requested': false,
      });
      tab = 0;
    });
    name.clear();
    city.clear();
    save();
  }

  Widget list(List<Map<String, dynamic>> data) => data.isEmpty
      ? const Center(child: Text('لا توجد أغراض بعد'))
      : ListView(children: [
          for (final i in data)
            Card(
              child: ListTile(
                title: Text(i['name']),
                subtitle: Text(i['city']),
                trailing: i['requested']
                    ? const Text('تم الطلب')
                    : FilledButton(
                        onPressed: () => request(i), child: const Text('اطلب')),
              ),
            ),
        ]);

  @override
  Widget build(BuildContext context) {
    final pages = [
      list(items),
      ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'اسم الغرض')),
        TextField(
            controller: city,
            decoration: const InputDecoration(labelText: 'المدينة')),
        const SizedBox(height: 16),
        FilledButton(onPressed: donate, child: const Text('اعرض الغرض')),
      ]),
      list(items.where((i) => i['requested'] == true).toList()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('عطاء')),
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'الأغراض'),
          NavigationDestination(icon: Icon(Icons.add_circle), label: 'تبرّع'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'طلباتي'),
        ],
      ),
    );
  }
}
