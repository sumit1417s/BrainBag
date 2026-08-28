import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BrainBagApp());

class BrainBagApp extends StatelessWidget {
  const BrainBagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Brain Bag',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080A10),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C5CFC),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: const BrainBagHome(),
    );
  }
}

class BagItem {
  final String name;
  final String category;
  bool packed;

  BagItem({required this.name, required this.category, this.packed = true});

  Map<String, dynamic> toJson() => {
    'name': name, 'category': category, 'packed': packed
  };

  factory BagItem.fromJson(Map<String, dynamic> j) => BagItem(
    name: j['name'],
    category: j['category'],
    packed: j['packed'] ?? true,
  );
}

class BrainBagHome extends StatefulWidget {
  const BrainBagHome({super.key});

  @override
  State<BrainBagHome> createState() => _BrainBagHomeState();
}

class _BrainBagHomeState extends State<BrainBagHome> {
  int tab = 0;
  bool connected = true;
  List<BagItem> items = [
    BagItem(name: 'Accountancy Book', category: 'Books'),
    BagItem(name: 'Economics Book', category: 'Books'),
    BagItem(name: 'English Book', category: 'Books'),
    BagItem(name: 'Pencil Box', category: 'Stationery'),
    BagItem(name: 'Water Bottle', category: 'Essentials'),
  ];

  @override
  void initState() {
    super.initState();
    loadItems();
  }

  Future<void> loadItems() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('items');
    if (raw != null) {
      setState(() {
        items = (jsonDecode(raw) as List)
            .map((e) => BagItem.fromJson(e))
            .toList();
      });
    }
  }

  Future<void> saveItems() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('items', jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  int get packedCount => items.where((e) => e.packed).length;
  List<BagItem> get missing => items.where((e) => !e.packed).toList();

  void addItem(String name, String category) {
    setState(() => items.add(BagItem(name: name, category: category)));
    saveItems();
  }

  void removeItem(int index) {
    setState(() => items.removeAt(index));
    saveItems();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      bagPage(),
      alertsPage(),
      settingsPage(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        backgroundColor: const Color(0xFF0D1018),
        indicatorColor: const Color(0x337C5CFC),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.backpack_rounded), label: 'My Bag'),
          NavigationDestination(icon: Icon(Icons.notifications_none_rounded), label: 'Alerts'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
      floatingActionButton: tab == 1
          ? FloatingActionButton.extended(
              onPressed: showAddItem,
              icon: const Icon(Icons.add),
              label: const Text('Add Item'),
            )
          : null,
    );
  }

  Widget dashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Good evening 👋', style: TextStyle(color: Colors.white70, fontSize: 15)),
              SizedBox(height: 4),
              Text('Brain Bag', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
            ]),
          ),
          CircleAvatar(
            radius: 23,
            backgroundColor: const Color(0x227C5CFC),
            child: const Icon(Icons.person_outline_rounded),
          )
        ]),
        const SizedBox(height: 22),
        connectionCard(),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: statCard('$packedCount', 'Packed', Icons.check_circle_outline)),
          const SizedBox(width: 12),
          Expanded(child: statCard('${items.length}', 'Total items', Icons.backpack_outlined)),
        ]),
        const SizedBox(height: 22),
        sectionTitle('Bag readiness', 'Today'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: boxDecoration(),
          child: Column(children: [
            Row(children: [
              SizedBox(
                width: 70, height: 70,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                    value: items.isEmpty ? 0 : packedCount / items.length,
                    strokeWidth: 8,
                    backgroundColor: Colors.white12,
                  ),
                  Text('${items.isEmpty ? 0 : (packedCount / items.length * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ]),
              ),
              const SizedBox(width: 18),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(missing.isEmpty ? 'Bag is ready!' : '${missing.length} item(s) missing',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  missing.isEmpty ? 'Everything on your checklist is packed.' : 'Check your bag before leaving.',
                  style: const TextStyle(color: Colors.white60),
                ),
              ]))
            ])
          ]),
        ),
        const SizedBox(height: 22),
        sectionTitle('Quick actions', ''),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: actionCard(Icons.backpack_rounded, 'View Bag', () => setState(() => tab = 1))),
          const SizedBox(width: 12),
          Expanded(child: actionCard(Icons.add_alert_rounded, 'Alerts', () => setState(() => tab = 2))),
        ]),
      ]),
    );
  }

  Widget connectionCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF21184D), Color(0xFF111522)],
        ),
        border: Border.all(color: const Color(0x337C5CFC)),
      ),
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            color: connected ? const Color(0x2227D980) : const Color(0x22FFB020),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.bluetooth_connected_rounded,
              color: connected ? const Color(0xFF42E59A) : const Color(0xFFFFB020)),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Smart Bag', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          Text(connected ? 'Connected • Ready to scan' : 'Disconnected',
              style: const TextStyle(color: Colors.white60)),
        ])),
        Switch(value: connected, onChanged: (v) => setState(() => connected = v)),
      ]),
    );
  }

  Widget bagPage() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Row(children: [
          const Expanded(child: Text('My Bag', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800))),
          IconButton(onPressed: showAddItem, icon: const Icon(Icons.add_circle_outline_rounded, size: 29)),
        ]),
      ),
      Expanded(
        child: items.isEmpty
            ? const Center(child: Text('No items yet. Add your first item.'))
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final item = items[i];
                  return Dismissible(
                    key: ValueKey('${item.name}-$i'),
                    background: Container(
                      decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(18)),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_outline),
                    ),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => removeItem(i),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: boxDecoration(),
                      child: Row(children: [
                        Container(
                          width: 48, height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0x227C5CFC),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(iconFor(item.category)),
                        ),
                        const SizedBox(width: 13),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(item.category, style: const TextStyle(color: Colors.white54, fontSize: 13)),
                        ])),
                        Switch(value: item.packed, onChanged: (v) {
                          setState(() => item.packed = v);
                          saveItems();
                        }),
                      ]),
                    ),
                  );
                },
              ),
      )
    ]);
  }

  Widget alertsPage() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Smart Alerts', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Brain Bag checks your packing status.', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 22),
        if (missing.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: boxDecoration(),
            child: const Row(children: [
              Icon(Icons.verified_rounded, color: Color(0xFF42E59A), size: 32),
              SizedBox(width: 14),
              Expanded(child: Text('All clear! Nothing is missing from your checklist.',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            ]),
          )
        else
          ...missing.map((item) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0x22FFB020),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x33FFB020)),
            ),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFFFB020)),
              const SizedBox(width: 12),
              Expanded(child: Text('${item.name} is missing.',
                  style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          )),
      ]),
    );
  }

  Widget settingsPage() {
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Settings', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
      const SizedBox(height: 20),
      settingTile(Icons.bluetooth_rounded, 'Smart Bag connection', connected ? 'Connected' : 'Disconnected',
          () => setState(() => connected = !connected)),
      settingTile(Icons.notifications_active_outlined, 'Smart notifications', 'Enabled', () {}),
      settingTile(Icons.school_outlined, 'School checklist', '${items.length} items', () => setState(() => tab = 1)),
      settingTile(Icons.info_outline_rounded, 'About Brain Bag', 'Version 1.0', () {}),
    ]);
  }

  Widget settingTile(IconData icon, String title, String sub, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: boxDecoration(),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }

  Widget statCard(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: boxDecoration(),
      child: Row(children: [
        Icon(icon, size: 26),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.white54)),
        ])
      ]),
    );
  }

  Widget actionCard(IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
        decoration: boxDecoration(),
        child: Column(children: [
          Icon(icon, size: 28),
          const SizedBox(height: 9),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget sectionTitle(String title, String right) {
    return Row(children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w750))),
      if (right.isNotEmpty) Text(right, style: const TextStyle(color: Colors.white54)),
    ]);
  }

  BoxDecoration boxDecoration() => BoxDecoration(
    color: const Color(0xFF11141D),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: Colors.white10),
  );

  IconData iconFor(String category) {
    switch (category) {
      case 'Books': return Icons.menu_book_rounded;
      case 'Stationery': return Icons.edit_rounded;
      case 'Essentials': return Icons.water_drop_outlined;
      case 'Electronics': return Icons.headphones_rounded;
      default: return Icons.inventory_2_outlined;
    }
  }

  void showAddItem() {
    final name = TextEditingController();
    String category = 'Books';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF11141D),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Add to Brain Bag', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Item name',
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: category,
              decoration: InputDecoration(
                filled: true, fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              items: ['Books', 'Stationery', 'Essentials', 'Electronics', 'Other']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setSheetState(() => category = v!),
            ),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () {
                if (name.text.trim().isNotEmpty) {
                  addItem(name.text.trim(), category);
                  Navigator.pop(ctx);
                }
              },
              child: const Padding(padding: EdgeInsets.all(13), child: Text('Add Item')),
            )),
          ]),
        );
      }),
    );
  }
}
