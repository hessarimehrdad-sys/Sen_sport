import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const navy = Color(0xFF101B35);
const green = Color(0xFF20C997);

void main() => runApp(const SenSportApp());

class SenSportApp extends StatelessWidget {
  const SenSportApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SenSport', debugShowCheckedModeBanner: false,
    locale: const Locale('fa'), supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: green)),
    home: const Directionality(textDirection: TextDirection.rtl, child: LoginPage()),
  );
}

String passwordHash(String value) => sha256.convert(utf8.encode(value)).toString();

class LocalData {
  static final Map<String, List<String>> data = {
    'تمرین‌ها': ['تمرین تاکتیکی • دوشنبه ۱۸:۰۰', 'تمرین بدنسازی • چهارشنبه ۱۷:۳۰'],
    'حضور و غیاب': [], 'شهریه و رسید': [], 'پیام‌ها': [], 'پیشرفت': [], 'پرونده بازیکنان': [],
  };
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in data.keys) {
      data[key] = prefs.getStringList(key) ?? data[key]!;
    }
  }
  static Future<void> save(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, data[key]!);
  }
}

class AccountStore {
  static const _playersKey = 'sensport_players_v1';
  static const _adminIdKey = 'sensport_admin_id_v1';
  static const _adminHashKey = 'sensport_admin_hash_v1';

  static Future<bool> hasAdmin() async {
    final p = await SharedPreferences.getInstance();
    return p.containsKey(_adminIdKey) && p.containsKey(_adminHashKey);
  }

  static Future<void> createAdmin(String id, String password) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_adminIdKey, id);
    await p.setString(_adminHashKey, passwordHash(password));
  }

  static Future<Map<String, dynamic>?> login(String id, String password) async {
    final p = await SharedPreferences.getInstance();
    if (id == p.getString(_adminIdKey) &&
        passwordHash(password) == p.getString(_adminHashKey)) return {'name': 'مدیر', 'isAdmin': true};
    for (final user in await players()) {
      if (user['id'] == id && user['hash'] == passwordHash(password)) {
        return {'name': user['name'] as String, 'isAdmin': false};
      }
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> players() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_playersKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> savePlayers(List<Map<String, dynamic>> users) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_playersKey, jsonEncode(users));
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final id = TextEditingController();
  final password = TextEditingController();
  bool loading = true, setup = false, obscure = true, loginAsAdmin = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _checkSetup();
  }

  Future<void> _checkSetup() async {
    final exists = await AccountStore.hasAdmin();
    if (!mounted) return;
    setState(() { setup = !exists; loading = false; });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (id.text.trim().length != 10 || password.text.length < 6) {
      setState(() => error = 'کد ملی باید ۱۰ رقم و رمز عبور حداقل ۶ کاراکتر باشد.');
      return;
    }
    setState(() { loading = true; error = null; });
    if (setup) {
      await AccountStore.createAdmin(id.text.trim(), password.text);
      await LocalData.load();
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) =>
        const AppHome(name: 'مدیر', isAdmin: true)));
      return;
    }
    final account = await AccountStore.login(id.text.trim(), password.text);
    if (!mounted) return;
    if (account == null || (account['isAdmin'] as bool) != loginAsAdmin) {
      setState(() { loading = false; error = 'نوع حساب، کد ملی یا رمز عبور صحیح نیست.'; });
      return;
    }
    await LocalData.load();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) =>
      AppHome(name: account['name'] as String, isAdmin: account['isAdmin'] as bool)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0B1D36),
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF07172D), Color(0xFF12345A)],
        ),
      ),
      child: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 112, height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFC928),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 8))],
              ),
              child: const Icon(Icons.sports_soccer, size: 70, color: Color(0xFF0B2C58)),
            ),
            const SizedBox(height: 18),
            const Text('SEN SPORT', style: TextStyle(
              color: Color(0xFFFFD02F), fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Text(setup ? 'ساخت حساب مدیر اصلی' : 'ورود به حساب تیم یا بازیکن',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 18),
            const Text('مدیریت هوشمند بازیکنان و برنامه‌های فوتبال',
              textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB7C7DA), fontSize: 15)),
            const SizedBox(height: 30),
            if (!setup) Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF07182D),
                border: Border.all(color: const Color(0xFF385575)),
                borderRadius: BorderRadius.circular(13),
              ),
              child: DropdownButtonHideUnderline(child: DropdownButton<bool>(
                value: loginAsAdmin, isExpanded: true, dropdownColor: const Color(0xFF102947),
                iconEnabledColor: Colors.white,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                items: const [
                  DropdownMenuItem(value: false, child: Text('ورود بازیکن')),
                  DropdownMenuItem(value: true, child: Text('ورود مدیر')),
                ],
                onChanged: loading ? null : (v) => setState(() { loginAsAdmin = v ?? false; error = null; }),
              )),
            ),
            if (setup) const Padding(padding: EdgeInsets.only(bottom: 12),
              child: Text('برای شروع، کد ملی و رمز مدیر اصلی را تعیین کنید.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB7C7DA)))),
            const SizedBox(height: 16),
            TextField(
              controller: id, keyboardType: TextInputType.number, maxLength: 10,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                counterText: '', hintText: 'نام کاربری / کد ملی',
                hintStyle: const TextStyle(color: Color(0xFF8798AC)),
                filled: true, fillColor: const Color(0xFF07182D),
                prefixIcon: const Icon(Icons.person_outline, color: Color(0xFFB7C7DA)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFF385575))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFF1687E8), width: 2)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password, obscureText: obscure,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'رمز عبور', hintStyle: const TextStyle(color: Color(0xFF8798AC)),
                filled: true, fillColor: const Color(0xFF07182D),
                prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFB7C7DA)),
                suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility : Icons.visibility_off, color: const Color(0xFFB7C7DA)),
                  onPressed: () => setState(() => obscure = !obscure)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFF385575))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFF1687E8), width: 2)),
              ),
            ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 14),
              child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF8B8B)))),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, height: 58, child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF087FE5), foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              ),
              onPressed: loading ? null : _submit,
              child: Text(loading ? 'لطفاً صبر کنید' : setup ? 'ساخت حساب مدیر' : 'ورود به نرم‌افزار',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            )),
            const SizedBox(height: 22),
            const Text('SEN SPORT  •  مدیریت هوشمند باشگاه',
              textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF91A8C2), fontSize: 13)),
          ]),
        ),
      ))),
    ),
  );
}

class AppHome extends StatefulWidget {
  final String name;
  final bool isAdmin;
  const AppHome({super.key, required this.name, required this.isAdmin});
  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  int selected = 0;
  final keys = ['خانه', 'تمرین‌ها', 'حضور و غیاب', 'شهریه و رسید', 'پیام‌ها', 'پیشرفت', 'پرونده بازیکنان'];
  final icons = [Icons.home, Icons.calendar_month, Icons.fact_check, Icons.receipt_long,
    Icons.chat, Icons.insights, Icons.folder];

  Future<void> addItem(String key) async {
    final ctrl = TextEditingController();
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text('ثبت در $key'),
      content: TextField(controller: ctrl, autofocus: true, maxLines: 3,
        decoration: const InputDecoration(hintText: 'عنوان یا توضیحات...')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لغو')),
        FilledButton(onPressed: () {
          final value = ctrl.text.trim();
          if (value.isNotEmpty) { setState(() => LocalData.data[key]!.insert(0, value)); LocalData.save(key); }
          Navigator.pop(ctx);
        }, child: const Text('ذخیره')),
      ],
    ));
  }

  Future<void> managePlayers() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayersPage()));
    if (mounted) setState(() {});
  }

  Widget dashboard() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('سلام ${widget.name} 👋', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(widget.isAdmin ? 'پنل مدیریت کامل' : 'پنل بازیکن', style: const TextStyle(color: green, fontSize: 16)),
        const SizedBox(height: 14),
        Text('تمرین‌ها: ${LocalData.data['تمرین‌ها']!.length}  |  پیام‌ها: ${LocalData.data['پیام‌ها']!.length}',
          style: const TextStyle(color: Colors.white)),
      ])),
    const SizedBox(height: 18),
    GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.25,
      children: List.generate(6, (i) => Card(child: InkWell(
        borderRadius: BorderRadius.circular(16), onTap: () => setState(() => selected = i + 1),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icons[i + 1], color: green, size: 32), const SizedBox(height: 8),
          Text(keys[i + 1], style: const TextStyle(fontWeight: FontWeight.bold)),
        ]))))),
    if (widget.isAdmin) Card(child: ListTile(leading: const Icon(Icons.people, color: green),
      title: const Text('مدیریت بازیکنان'), subtitle: const Text('افزودن بازیکن و تعیین یا تغییر رمز'),
      trailing: const Icon(Icons.chevron_left), onTap: managePlayers)),
    const SizedBox(height: 12),
    const Card(child: Padding(padding: EdgeInsets.all(16),
      child: Text('اطلاعات این نسخه روی همین گوشی ذخیره می‌شود. برای استفاده هم‌زمان مدیر و بازیکنان در گوشی‌های مختلف، اتصال به سرور لازم است.'))),
  ]);

  Widget module(String key) => Column(children: [
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Expanded(child: Text(key, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        if (widget.isAdmin) FilledButton.icon(onPressed: () => addItem(key),
          icon: const Icon(Icons.add), label: const Text('ثبت جدید')),
      ])),
    Expanded(child: LocalData.data[key]!.isEmpty
      ? const Center(child: Text('هنوز اطلاعاتی ثبت نشده است.'))
      : ListView.builder(itemCount: LocalData.data[key]!.length, itemBuilder: (ctx, i) => Card(
        child: ListTile(leading: Icon(icons[keys.indexOf(key)], color: green),
          title: Text(LocalData.data[key]![i]),
          trailing: widget.isAdmin ? IconButton(icon: const Icon(Icons.delete_outline), onPressed: () {
            setState(() => LocalData.data[key]!.removeAt(i)); LocalData.save(key);
          }) : null,
        )))),
  ]);

  @override
  Widget build(BuildContext context) {
    final body = selected == 0 ? dashboard() : module(keys[selected]);
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(backgroundColor: navy, foregroundColor: Colors.white,
        title: Text('SenSport • ${widget.isAdmin ? 'مدیر' : 'بازیکن'}'),
        actions: [
          if (widget.isAdmin) IconButton(tooltip: 'مدیریت بازیکنان',
            onPressed: managePlayers, icon: const Icon(Icons.people)),
          IconButton(tooltip: 'خروج', onPressed: () => Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const LoginPage())), icon: const Icon(Icons.logout)),
        ]),
      body: body,
      bottomNavigationBar: NavigationBar(selectedIndex: selected < 4 ? selected : 0,
        onDestinationSelected: (v) => setState(() => selected = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'تمرین'),
          NavigationDestination(icon: Icon(Icons.fact_check), label: 'حضور'),
          NavigationDestination(icon: Icon(Icons.receipt), label: 'مالی'),
        ]),
    ));
  }
}

class PlayersPage extends StatefulWidget {
  const PlayersPage({super.key});
  @override
  State<PlayersPage> createState() => _PlayersPageState();
}

class _PlayersPageState extends State<PlayersPage> {
  List<Map<String, dynamic>> users = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final result = await AccountStore.players();
    if (mounted) setState(() => users = result);
  }

  Future<void> editPlayer({Map<String, dynamic>? existing, int? index}) async {
    final name = TextEditingController(text: existing?['name'] as String? ?? '');
    final id = TextEditingController(text: existing?['id'] as String? ?? '');
    final pass = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(existing == null ? 'افزودن بازیکن' : 'ویرایش بازیکن'),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'نام بازیکن'),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'نام را وارد کنید' : null),
        TextFormField(controller: id, keyboardType: TextInputType.number, maxLength: 10,
          decoration: const InputDecoration(labelText: 'کد ملی'),
          validator: (v) => (v == null || v.trim().length != 10) ? 'کد ملی باید ۱۰ رقم باشد' : null),
        TextFormField(controller: pass, obscureText: true,
          decoration: InputDecoration(labelText: existing == null ? 'رمز عبور (حداقل ۶ کاراکتر)' : 'رمز جدید (برای تغییر رمز پر کنید)'),
          validator: (v) => existing == null && (v == null || v.length < 6)
            ? 'رمز باید حداقل ۶ کاراکتر باشد' : (v != null && v.isNotEmpty && v.length < 6 ? 'رمز کوتاه است' : null)),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
        FilledButton(onPressed: () {
          if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
        }, child: const Text('ذخیره')),
      ],
    ));
    if (ok != true) return;
    final nationalId = id.text.trim();
    if (users.asMap().entries.any((e) => e.key != index && e.value['id'] == nationalId)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('این کد ملی قبلاً ثبت شده است.')));
      return;
    }
    final record = <String, dynamic>{
      'name': name.text.trim(), 'id': nationalId,
      'hash': pass.text.isNotEmpty ? passwordHash(pass.text) : (existing?['hash'] ?? ''),
    };
    if (index == null) { users.add(record); } else { users[index] = record; }
    await AccountStore.savePlayers(users);
    if (mounted) setState(() {});
  }

  Future<void> deletePlayer(int index) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف بازیکن؟'),
      content: Text('حساب ${users[index]['name']} حذف شود؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
      ],
    ));
    if (yes == true) {
      users.removeAt(index); await AccountStore.savePlayers(users);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مدیریت بازیکنان'), backgroundColor: navy, foregroundColor: Colors.white),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => editPlayer(),
      icon: const Icon(Icons.person_add), label: const Text('افزودن بازیکن')),
    body: users.isEmpty ? const Center(child: Text('هنوز بازیکنی ثبت نشده است.'))
      : ListView.builder(padding: const EdgeInsets.only(bottom: 90), itemCount: users.length,
        itemBuilder: (ctx, i) => Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(users[i]['name'] as String),
          subtitle: Text('کد ملی: ${users[i]['id']}'),
          trailing: PopupMenuButton<String>(onSelected: (v) {
            if (v == 'edit') editPlayer(existing: users[i], index: i);
            if (v == 'delete') deletePlayer(i);
          }, itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('ویرایش و تغییر رمز')),
            PopupMenuItem(value: 'delete', child: Text('حذف بازیکن')),
          ]),
        ))),
  );
}
