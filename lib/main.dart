import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'سبح ربك',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFF1FA37A),
        ),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Home(),
      );
}

const defaults = [
  'سبحان الله',
  'الحمد لله',
  'الله أكبر',
  'لا إله إلا الله',
  'أستغفر الله',
  'سبحان الله وبحمده',
  'سبحان الله العظيم',
  'لا حول ولا قوة إلا بالله',
  'اللهم صلِّ وسلم على نبينا محمد',
];
const targets = [33, 99, 100, 0];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  SharedPreferences? p;
  List<String> custom = [];
  Map<String, int> counts = {};
  String current = defaults[0];
  int target = 33;
  bool pressed = false;

  List<String> get all => [...defaults, ...custom];
  int get count => counts[current] ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await SharedPreferences.getInstance();
    custom = s.getStringList('custom') ?? [];
    for (final d in all) {
      counts[d] = s.getInt('c_$d') ?? 0;
    }
    current = s.getString('sel') ?? defaults[0];
    if (!all.contains(current)) current = defaults[0];
    target = s.getInt('target') ?? 33;
    p = s;
    if (mounted) setState(() {});
  }

  void _tap() {
    final n = count + 1;
    setState(() => counts[current] = n);
    p?.setInt('c_$current', n);
    if (target > 0 && n % target == 0) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: Text('أتممت $target تسبيحة 🌿 (الدورة ${n ~/ target})'),
          duration: const Duration(seconds: 2),
        ));
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تصفير العداد'),
        content: Text('هل تريد تصفير عداد «$current»؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('تصفير')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => counts[current] = 0);
      p?.setInt('c_$current', 0);
    }
  }

  void _select(String d) {
    setState(() => current = d);
    p?.setString('sel', d);
  }

  void _setTarget(int t) {
    setState(() => target = t);
    p?.setInt('target', t);
  }

  Future<void> _addCustom() async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إضافة ذكر جديد'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(hintText: 'اكتب الذكر هنا'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctl.text.trim()),
              child: const Text('إضافة')),
        ],
      ),
    );
    ctl.dispose();
    if (text == null || text.isEmpty || all.contains(text)) return;
    custom.add(text);
    counts[text] = 0;
    await p?.setStringList('custom', custom);
    _select(text);
  }

  void _openSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final d in all)
                  ListTile(
                    title: Text(d, style: const TextStyle(fontSize: 18)),
                    subtitle: Text('${counts[d] ?? 0}'),
                    selected: d == current,
                    leading: Icon(d == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off),
                    trailing: custom.contains(d)
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              custom.remove(d);
                              counts.remove(d);
                              await p?.setStringList('custom', custom);
                              await p?.remove('c_$d');
                              if (current == d) _select(defaults[0]);
                              setState(() {});
                              if (c.mounted) Navigator.pop(c);
                            },
                          )
                        : null,
                    onTap: () {
                      _select(d);
                      Navigator.pop(c);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.add_circle_outline),
                  title: const Text('إضافة ذكر جديد'),
                  onTap: () {
                    Navigator.pop(c);
                    _addCustom();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final size = MediaQuery.of(context).size;
    final d = (size.width * 0.72).clamp(200.0, 340.0);
    final progress = target > 0 && count > 0
        ? (((count - 1) % target) + 1) / target
        : 0.0;
    final total = counts.values.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B3D2E), Color(0xFF07160F)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const Text('سبح ربك',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                Material(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _openSheet,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(current,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w600)),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              size: 30),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTapDown: (_) => setState(() => pressed = true),
                  onTapCancel: () => setState(() => pressed = false),
                  onTapUp: (_) => setState(() => pressed = false),
                  onTap: _tap,
                  child: AnimatedScale(
                    scale: pressed ? 0.95 : 1,
                    duration: const Duration(milliseconds: 90),
                    child: SizedBox(
                      width: d,
                      height: d,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: d,
                            height: d,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [
                                cs.primary.withOpacity(0.55),
                                const Color(0xFF0F5C43),
                              ]),
                              boxShadow: [
                                BoxShadow(
                                    color: cs.primary.withOpacity(0.35),
                                    blurRadius: 40,
                                    spreadRadius: 4),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: d - 8,
                            height: d - 8,
                            child: CircularProgressIndicator(
                              value: target > 0 ? progress : 1,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$count',
                                  style: TextStyle(
                                      fontSize: d * 0.28,
                                      fontWeight: FontWeight.bold,
                                      height: 1)),
                              const SizedBox(height: 8),
                              const Text('اضغط للتسبيح',
                                  style: TextStyle(
                                      fontSize: 14, color: Colors.white70)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  target > 0
                      ? 'الدورات: ${count ~/ target}   •   الإجمالي: $total'
                      : 'الإجمالي: $total',
                  style: const TextStyle(color: Colors.white70),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final t in targets)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(t == 0 ? '∞' : '$t'),
                          selected: target == t,
                          onSelected: (_) => _setTarget(t),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: count == 0 ? null : _reset,
                  icon: const Icon(Icons.refresh),
                  label: const Text('تصفير'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
