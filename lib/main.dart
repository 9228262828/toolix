import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ToolixApp(prefs: prefs));
}

class ToolixApp extends StatefulWidget {
  final SharedPreferences prefs;
  const ToolixApp({super.key, required this.prefs});

  @override
  State<ToolixApp> createState() => _ToolixAppState();
}

class _ToolixAppState extends State<ToolixApp> {
  late final ToolixStore store;

  @override
  void initState() {
    super.initState();
    store = ToolixStore(widget.prefs)..load();
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (_, __) => ToolixScope(
        store: store,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Toolix',
          themeMode: store.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

ThemeData _theme(Brightness brightness) {
  const seed = Color(0xFFF59E0B);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
    scaffoldBackgroundColor: brightness == Brightness.light
        ? const Color(0xFFF6F6F3)
        : const Color(0xFF111315),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

class ToolixScope extends InheritedNotifier<ToolixStore> {
  const ToolixScope({super.key, required ToolixStore store, required super.child})
      : super(notifier: store);

  static ToolixStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ToolixScope>()!.notifier!;
}

class ToolItem {
  final String id;
  final String name;
  final String category;
  final String location;
  final int quantity;
  final String serial;
  final String condition;
  final String notes;
  final DateTime createdAt;

  const ToolItem({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.quantity,
    required this.serial,
    required this.condition,
    required this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'location': location,
        'quantity': quantity,
        'serial': serial,
        'condition': condition,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ToolItem.fromJson(Map<String, dynamic> json) => ToolItem(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        category: json['category'] ?? 'Hand Tools',
        location: json['location'] ?? 'Garage',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        serial: json['serial'] ?? '',
        condition: json['condition'] ?? 'Good',
        notes: json['notes'] ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      );
}

class BorrowRecord {
  final String id;
  final String toolId;
  final String borrower;
  final DateTime date;
  final DateTime? dueDate;
  final bool returned;

  const BorrowRecord({
    required this.id,
    required this.toolId,
    required this.borrower,
    required this.date,
    required this.dueDate,
    required this.returned,
  });

  BorrowRecord returnedNow() => BorrowRecord(
        id: id,
        toolId: toolId,
        borrower: borrower,
        date: date,
        dueDate: dueDate,
        returned: true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'toolId': toolId,
        'borrower': borrower,
        'date': date.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'returned': returned,
      };

  factory BorrowRecord.fromJson(Map<String, dynamic> json) => BorrowRecord(
        id: json['id'] ?? '',
        toolId: json['toolId'] ?? '',
        borrower: json['borrower'] ?? '',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        dueDate: json['dueDate'] == null ? null : DateTime.tryParse(json['dueDate']),
        returned: json['returned'] ?? false,
      );
}

class MaintenanceRecord {
  final String id;
  final String toolId;
  final String type;
  final DateTime date;
  final DateTime? nextDate;
  final String notes;

  const MaintenanceRecord({
    required this.id,
    required this.toolId,
    required this.type,
    required this.date,
    required this.nextDate,
    required this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'toolId': toolId,
        'type': type,
        'date': date.toIso8601String(),
        'nextDate': nextDate?.toIso8601String(),
        'notes': notes,
      };

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) => MaintenanceRecord(
        id: json['id'] ?? '',
        toolId: json['toolId'] ?? '',
        type: json['type'] ?? '',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        nextDate: json['nextDate'] == null ? null : DateTime.tryParse(json['nextDate']),
        notes: json['notes'] ?? '',
      );
}

class ToolixStore extends ChangeNotifier {
  final SharedPreferences prefs;
  ToolixStore(this.prefs);

  bool darkMode = false;
  List<ToolItem> tools = [];
  List<BorrowRecord> borrows = [];
  List<MaintenanceRecord> maintenance = [];
  List<String> categories = ['Hand Tools', 'Power Tools', 'Electrical', 'Measuring'];
  List<String> locations = ['Garage', 'Workshop', 'Cabinet'];

  void load() {
    darkMode = prefs.getBool('darkMode') ?? false;
    tools = _read('tools').map(ToolItem.fromJson).toList();
    borrows = _read('borrows').map(BorrowRecord.fromJson).toList();
    maintenance = _read('maintenance').map(MaintenanceRecord.fromJson).toList();
    final savedCategories = prefs.getStringList('categories');
    final savedLocations = prefs.getStringList('locations');
    if (savedCategories != null && savedCategories.isNotEmpty) categories = savedCategories;
    if (savedLocations != null && savedLocations.isNotEmpty) locations = savedLocations;
    notifyListeners();
  }

  List<Map<String, dynamic>> _read(String key) {
    final raw = prefs.getString(key);
    if (raw == null) return [];
    final data = jsonDecode(raw);
    return (data as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _save() async {
    await prefs.setString('tools', jsonEncode(tools.map((e) => e.toJson()).toList()));
    await prefs.setString('borrows', jsonEncode(borrows.map((e) => e.toJson()).toList()));
    await prefs.setString('maintenance', jsonEncode(maintenance.map((e) => e.toJson()).toList()));
    await prefs.setStringList('categories', categories);
    await prefs.setStringList('locations', locations);
  }

  Future<void> setDark(bool value) async {
    darkMode = value;
    await prefs.setBool('darkMode', value);
    notifyListeners();
  }

  Future<void> addTool(ToolItem item) async {
    tools.insert(0, item);
    await _save();
    notifyListeners();
  }

  Future<void> updateTool(ToolItem item) async {
    final i = tools.indexWhere((e) => e.id == item.id);
    if (i >= 0) tools[i] = item;
    await _save();
    notifyListeners();
  }

  Future<void> deleteTool(String id) async {
    tools.removeWhere((e) => e.id == id);
    borrows.removeWhere((e) => e.toolId == id);
    maintenance.removeWhere((e) => e.toolId == id);
    await _save();
    notifyListeners();
  }

  Future<void> addBorrow(BorrowRecord item) async {
    borrows.insert(0, item);
    await _save();
    notifyListeners();
  }

  Future<void> markReturned(String id) async {
    final i = borrows.indexWhere((e) => e.id == id);
    if (i >= 0) borrows[i] = borrows[i].returnedNow();
    await _save();
    notifyListeners();
  }

  Future<void> addMaintenance(MaintenanceRecord item) async {
    maintenance.insert(0, item);
    await _save();
    notifyListeners();
  }

  Future<void> addCategory(String value) async {
    if (value.trim().isEmpty || categories.contains(value.trim())) return;
    categories.add(value.trim());
    await _save();
    notifyListeners();
  }

  Future<void> addLocation(String value) async {
    if (value.trim().isEmpty || locations.contains(value.trim())) return;
    locations.add(value.trim());
    await _save();
    notifyListeners();
  }

  ToolItem? toolById(String id) {
    for (final tool in tools) {
      if (tool.id == id) return tool;
    }
    return null;
  }

  int get totalQuantity => tools.fold(0, (sum, e) => sum + e.quantity);
  int get activeBorrows => borrows.where((e) => !e.returned).length;
  int get dueMaintenance => maintenance.where((e) => e.nextDate != null && !e.nextDate!.isAfter(DateTime.now())).length;

  Future<void> clearAll() async {
    tools.clear();
    borrows.clear();
    maintenance.clear();
    categories = ['Hand Tools', 'Power Tools', 'Electrical', 'Measuring'];
    locations = ['Garage', 'Workshop', 'Cabinet'];
    await _save();
    notifyListeners();
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeShell()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: .75, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (_, value, child) => Transform.scale(scale: value, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 110,
                height: 110,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF17191C),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Image.asset('assets/logo.png', errorBuilder: (_, __, ___) => const Icon(Icons.handyman_rounded, color: Color(0xFFF59E0B), size: 64)),
              ),
              const SizedBox(height: 20),
              const Text('Toolix', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              const Text('Organize. Track. Maintain.'),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  final pages = const [DashboardPage(), ToolsPage(), BorrowPage(), MaintenancePage(), OrganizePage(), SettingsPage()];
  final titles = const ['Dashboard', 'Tools', 'Borrowed', 'Maintenance', 'Organize', 'Settings'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titles[index], style: const TextStyle(fontWeight: FontWeight.w900))),
      drawer: NavigationDrawer(
        selectedIndex: index,
        onDestinationSelected: (value) { setState(() => index = value); Navigator.pop(context); },
        children: const [
          Padding(padding: EdgeInsets.fromLTRB(28, 26, 16, 18), child: Text('TOOLIX', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2))),
          NavigationDrawerDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Dashboard')),
          NavigationDrawerDestination(icon: Icon(Icons.handyman_outlined), selectedIcon: Icon(Icons.handyman), label: Text('Tools')),
          NavigationDrawerDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: Text('Borrowed')),
          NavigationDrawerDestination(icon: Icon(Icons.build_circle_outlined), selectedIcon: Icon(Icons.build_circle), label: Text('Maintenance')),
          NavigationDrawerDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Organize')),
          NavigationDrawerDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Settings')),
        ],
      ),
      body: SafeArea(child: pages[index]),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1E2226), Color(0xFF353B42)]), borderRadius: BorderRadius.circular(30)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.construction_rounded, color: Color(0xFFF59E0B), size: 36),
            SizedBox(height: 26),
            Text('Your workshop,\norganized.', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, height: 1.05)),
            SizedBox(height: 10),
            Text('Track tools, borrowers, locations and maintenance.', style: TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            StatCard('Tools', '${store.tools.length}', Icons.handyman),
            StatCard('Total Units', '${store.totalQuantity}', Icons.inventory_2),
            StatCard('Borrowed', '${store.activeBorrows}', Icons.people),
            StatCard('Maintenance Due', '${store.dueMaintenance}', Icons.build_circle),
          ],
        ),
        const SizedBox(height: 24),
        const Text('Recently added', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        if (store.tools.isEmpty)
          const EmptyState(icon: Icons.add_box_outlined, title: 'No tools yet', subtitle: 'Open Tools and add your first item.')
        else
          ...store.tools.take(4).map((e) => Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.handyman)), title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('${e.category} • ${e.location}'), trailing: Text('x${e.quantity}')))),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const StatCard(this.label, this.value, this.icon, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          CircleAvatar(child: Icon(icon)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)])),
        ]),
      );
}

class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});
  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    final items = store.tools.where((e) => '${e.name} ${e.serial} ${e.category} ${e.location}'.toLowerCase().contains(query.toLowerCase())).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ToolFormPage())), icon: const Icon(Icons.add), label: const Text('Add Tool')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(hintText: 'Search tools...', prefixIcon: Icon(Icons.search))),
          const SizedBox(height: 16),
          if (items.isEmpty) const EmptyState(icon: Icons.handyman_outlined, title: 'No tools found', subtitle: 'Add a tool or change your search.') else ...items.map((e) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: const CircleAvatar(child: Icon(Icons.handyman)),
              title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Text('${e.category} • ${e.location}\nQuantity: ${e.quantity} • ${e.condition}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(onSelected: (v) {
                if (v == 'edit') Navigator.push(context, MaterialPageRoute(builder: (_) => ToolFormPage(item: e)));
                if (v == 'delete') store.deleteTool(e.id);
              }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))]),
            ),
          )),
        ],
      ),
    );
  }
}

class ToolFormPage extends StatefulWidget {
  final ToolItem? item;
  const ToolFormPage({super.key, this.item});
  @override
  State<ToolFormPage> createState() => _ToolFormPageState();
}

class _ToolFormPageState extends State<ToolFormPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name, qty, serial, notes;
  String? category, location;
  String condition = 'Good';

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.item?.name ?? '');
    qty = TextEditingController(text: '${widget.item?.quantity ?? 1}');
    serial = TextEditingController(text: widget.item?.serial ?? '');
    notes = TextEditingController(text: widget.item?.notes ?? '');
    category = widget.item?.category;
    location = widget.item?.location;
    condition = widget.item?.condition ?? 'Good';
  }

  @override
  void dispose() {
    name.dispose();
    qty.dispose();
    serial.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    category ??= store.categories.first;
    location ??= store.locations.first;
    return Scaffold(
      appBar: AppBar(title: Text(widget.item == null ? 'Add Tool' : 'Edit Tool')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Tool name', prefixIcon: Icon(Icons.handyman)), validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Category'), items: store.categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => category = v)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: location, decoration: const InputDecoration(labelText: 'Location'), items: store.locations.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => location = v)),
            const SizedBox(height: 12),
            TextFormField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity'), validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1 ? 'Enter a valid quantity' : null),
            const SizedBox(height: 12),
            TextField(controller: serial, decoration: const InputDecoration(labelText: 'Serial number (optional)')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: condition, decoration: const InputDecoration(labelText: 'Condition'), items: ['Excellent', 'Good', 'Fair', 'Needs repair'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => condition = v ?? 'Good')),
            const SizedBox(height: 12),
            TextField(controller: notes, maxLines: 4, decoration: const InputDecoration(labelText: 'Notes')),
            const SizedBox(height: 22),
            FilledButton.icon(onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final item = ToolItem(id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch.toString(), name: name.text.trim(), category: category!, location: location!, quantity: int.parse(qty.text), serial: serial.text.trim(), condition: condition, notes: notes.text.trim(), createdAt: widget.item?.createdAt ?? DateTime.now());
              widget.item == null ? await store.addTool(item) : await store.updateTool(item);
              if (mounted) Navigator.pop(context);
            }, icon: const Icon(Icons.save), label: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

class BorrowPage extends StatelessWidget {
  const BorrowPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: store.tools.isEmpty ? null : () => _borrowDialog(context, store), icon: const Icon(Icons.add), label: const Text('Borrow Tool')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
        if (store.borrows.isEmpty) const EmptyState(icon: Icons.people_outline, title: 'No borrowed tools', subtitle: 'Borrow records will appear here.') else ...store.borrows.map((e) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(child: Icon(e.returned ? Icons.check : Icons.person)),
            title: Text(store.toolById(e.toolId)?.name ?? 'Deleted tool', style: const TextStyle(fontWeight: FontWeight.w900)),
            subtitle: Text('${e.borrower}\nBorrowed: ${fmt(e.date)}'),
            isThreeLine: true,
            trailing: e.returned ? const Chip(label: Text('Returned')) : FilledButton.tonal(onPressed: () => store.markReturned(e.id), child: const Text('Return')),
          ),
        )),
      ]),
    );
  }
}

Future<void> _borrowDialog(BuildContext context, ToolixStore store) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _BorrowSheet(store: store),
  );
}

class _BorrowSheet extends StatefulWidget {
  final ToolixStore store;
  const _BorrowSheet({required this.store});

  @override
  State<_BorrowSheet> createState() => _BorrowSheetState();
}

class _BorrowSheetState extends State<_BorrowSheet> {
  late String toolId;
  final borrower = TextEditingController();
  DateTime? dueDate;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    toolId = widget.store.tools.first.id;
  }

  @override
  void dispose() {
    borrower.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Borrow Tool',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: toolId,
              decoration: const InputDecoration(labelText: 'Tool'),
              items: widget.store.tools
                  .map((e) => DropdownMenuItem(value: e.id, child: Text(e.name)))
                  .toList(),
              onChanged: saving ? null : (v) => setState(() => toolId = v ?? toolId),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: borrower,
              enabled: !saving,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Borrower name'),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Text('Due date'),
              subtitle: Text(dueDate == null ? 'Optional' : fmt(dueDate!)),
              onTap: saving ? null : _pickDueDate,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: saving ? null : _save,
                child: saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDueDate() async {
    FocusScope.of(context).unfocus();
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      initialDate: dueDate ?? DateTime.now(),
    );
    if (value != null && mounted) setState(() => dueDate = value);
  }

  Future<void> _save() async {
    final name = borrower.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the borrower name.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    await widget.store.addBorrow(
      BorrowRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        toolId: toolId,
        borrower: name,
        date: DateTime.now(),
        dueDate: dueDate,
        returned: false,
      ),
    );
    if (mounted) Navigator.pop(context);
  }
}

class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: store.tools.isEmpty ? null : () => _maintenanceDialog(context, store), icon: const Icon(Icons.add), label: const Text('Add Maintenance')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 100), children: [
        if (store.maintenance.isEmpty) const EmptyState(icon: Icons.build_circle_outlined, title: 'No maintenance records', subtitle: 'Add maintenance after creating a tool.') else ...store.maintenance.map((e) {
          final due = e.nextDate != null && !e.nextDate!.isAfter(DateTime.now());
          return Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(child: Icon(due ? Icons.warning_amber : Icons.build)), title: Text(store.toolById(e.toolId)?.name ?? 'Deleted tool', style: const TextStyle(fontWeight: FontWeight.w900)), subtitle: Text('${e.type}\nDate: ${fmt(e.date)}${e.nextDate == null ? '' : '\nNext: ${fmt(e.nextDate!)}'}'), isThreeLine: true, trailing: due ? const Chip(label: Text('Due')) : null));
        }),
      ]),
    );
  }
}

Future<void> _maintenanceDialog(BuildContext context, ToolixStore store) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _MaintenanceSheet(store: store),
  );
}

class _MaintenanceSheet extends StatefulWidget {
  final ToolixStore store;
  const _MaintenanceSheet({required this.store});

  @override
  State<_MaintenanceSheet> createState() => _MaintenanceSheetState();
}

class _MaintenanceSheetState extends State<_MaintenanceSheet> {
  late String toolId;
  final type = TextEditingController();
  final notes = TextEditingController();
  DateTime? nextDate;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    toolId = widget.store.tools.first.id;
  }

  @override
  void dispose() {
    type.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Maintenance Record',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: toolId,
              decoration: const InputDecoration(labelText: 'Tool'),
              items: widget.store.tools
                  .map((e) => DropdownMenuItem(value: e.id, child: Text(e.name)))
                  .toList(),
              onChanged: saving ? null : (v) => setState(() => toolId = v ?? toolId),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: type,
              enabled: !saving,
              decoration: const InputDecoration(
                labelText: 'Type',
                hintText: 'Cleaning, repair, battery...',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Text('Next maintenance'),
              subtitle: Text(nextDate == null ? 'Optional' : fmt(nextDate!)),
              onTap: saving ? null : _pickNextDate,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              enabled: !saving,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: saving ? null : _save,
                child: saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickNextDate() async {
    FocusScope.of(context).unfocus();
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      initialDate: nextDate ?? DateTime.now(),
    );
    if (value != null && mounted) setState(() => nextDate = value);
  }

  Future<void> _save() async {
    final maintenanceType = type.text.trim();
    if (maintenanceType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the maintenance type.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    await widget.store.addMaintenance(
      MaintenanceRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        toolId: toolId,
        type: maintenanceType,
        date: DateTime.now(),
        nextDate: nextDate,
        notes: notes.text.trim(),
      ),
    );
    if (mounted) Navigator.pop(context);
  }
}

class OrganizePage extends StatelessWidget {
  const OrganizePage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    return DefaultTabController(length: 2, child: Column(children: [
      const TabBar(tabs: [Tab(text: 'Categories'), Tab(text: 'Locations')]),
      Expanded(child: TabBarView(children: [SimpleList(title: 'Category', values: store.categories, onAdd: store.addCategory), SimpleList(title: 'Location', values: store.locations, onAdd: store.addLocation)])),
    ]));
  }
}

class SimpleList extends StatelessWidget {
  final String title;
  final List<String> values;
  final Future<void> Function(String) onAdd;
  const SimpleList({super.key, required this.title, required this.values, required this.onAdd});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        var text = '';
        final value = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Add $title'),
            content: TextField(
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: '$title name'),
              onChanged: (v) => text = v,
              onSubmitted: (v) => Navigator.pop(dialogContext, v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, text),
                child: const Text('Add'),
              ),
            ],
          ),
        );
        if (value != null && value.trim().isNotEmpty) await onAdd(value);
      },
      icon: const Icon(Icons.add),
      label: Text('Add $title'),
    ),
    body: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 100), children: values.map((e) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(child: Icon(title == 'Category' ? Icons.category : Icons.location_on)), title: Text(e, style: const TextStyle(fontWeight: FontWeight.w800))))).toList()),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = ToolixScope.of(context);
    return ListView(padding: const EdgeInsets.all(18), children: [
      Card(child: SwitchListTile(value: store.darkMode, onChanged: store.setDark, title: const Text('Dark Mode'), secondary: const Icon(Icons.dark_mode))),
      const SizedBox(height: 12),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.privacy_tip_outlined), title: const Text('Privacy Policy'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalPage(title: 'Privacy Policy', content: privacyText)))),
        ListTile(leading: const Icon(Icons.description_outlined), title: const Text('Terms & Conditions'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalPage(title: 'Terms & Conditions', content: termsText)))),
      ])),
      const SizedBox(height: 12),
      Card(child: ListTile(leading: const Icon(Icons.delete_forever_outlined), title: const Text('Clear all app data'), subtitle: const Text('Remove all tools and records'), onTap: () async { final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('Clear all data?'), content: const Text('This action cannot be undone.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear'))])); if (ok == true) await store.clearAll(); })),
      const SizedBox(height: 12),
      const Card(child: ListTile(leading: Icon(Icons.info_outline), title: Text('Toolix'), subtitle: Text('Version 1.0.0 • Offline Tool Organizer'))),
    ]);
  }
}

class LegalPage extends StatelessWidget {
  final String title, content;
  const LegalPage({super.key, required this.title, required this.content});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: ListView(padding: const EdgeInsets.all(20), children: [const Text('Last updated: July, 2026', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 18), Text(content, style: const TextStyle(height: 1.7))]));
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 70), child: Column(children: [Icon(icon, size: 64), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)), const SizedBox(height: 6), Text(subtitle, textAlign: TextAlign.center)]));
}

String fmt(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

const privacyText = '''Toolix is an offline tool inventory application.

1. Toolix stores tools, categories, locations, borrower records and maintenance records locally on your device.

2. Toolix does not require account registration and does not collect your name, email, phone number, location or payment information.

3. Toolix does not upload, sell, rent or share your app data with third parties.

4. Toolix does not use advertising networks, Firebase, analytics services or behavioral tracking.

5. You may delete individual records, clear all app data from Settings, clear application storage or uninstall the app.

6. You are responsible for securing your device. Lost or deleted local data may not be recoverable.

7. This policy may be updated when the application changes.''';

const termsText = '''By using Toolix, you agree to these Terms.

1. Toolix is an offline tool inventory and maintenance organizer intended for lawful personal or business use.

2. Users are responsible for the accuracy of tool quantities, borrower names, maintenance dates and all other entered records.

3. Toolix is not a safety inspection, accounting, legal, engineering or regulatory service.

4. Toolix stores information locally and does not currently provide cloud backup or account synchronization.

5. Data may be lost if the app is removed, application storage is cleared, or the device is lost, damaged or reset.

6. To the extent permitted by law, the developer is not responsible for lost tools, inaccurate records, missed maintenance or business losses.

7. Features may be changed or improved in future versions.''';
