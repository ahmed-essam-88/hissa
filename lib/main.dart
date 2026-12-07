import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF2DD4BF);

void main() => runApp(const HissaApp());

class HissaApp extends StatelessWidget {
  const HissaApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Student {
  Student(this.name, this.rate, {this.sessions = 0});
  String name;
  double rate;
  int sessions;
  Map<String, dynamic> toJson() => {'n': name, 'r': rate, 's': sessions};
  static Student from(Map<String, dynamic> j) =>
      Student(j['n'] as String, (j['r'] as num).toDouble(), sessions: j['s'] as int);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Student> list = [];
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('hissa.students');
    setState(() {
      ar = p.getBool('hissa.ar') ?? false;
      list = raw == null
          ? <Student>[]
          : (jsonDecode(raw) as List).map((e) => Student.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hissa.students', jsonEncode(list.map((x) => x.toJson()).toList()));
  }

  String money(double v) => v.round().toString();

  Future<void> _add() async {
    final name = TextEditingController();
    final rate = TextEditingController(text: '150');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('New student', 'طالب جديد')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: InputDecoration(labelText: s.t('Name', 'الاسم'))),
            const SizedBox(height: 10),
            TextField(
                controller: rate,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.t('Price per session', 'سعر الحصة'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    setState(() => list.add(Student(name.text.trim(), double.tryParse(rate.text.trim()) ?? 0)));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final due = list.fold<double>(0, (p, x) => p + x.rate * x.sessions);
    final totalSessions = list.fold<int>(0, (p, x) => p + x.sessions);
    return Screen(
      title: 'HISSA',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('hissa.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Every session, counted.', 'كل حصة محسوبة.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('Tap after each lesson. Each student keeps their own count and what they owe.',
                  'دوس بعد كل حصة. كل طالب عنده عدّاده واللي عليه.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Panel(
            accent: _accent,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Label(s.t('Owed to you', 'المستحق لك'), accent: _accent),
                  const SizedBox(height: 8),
                  Big(text: money(due), size: 30),
                ]),
              ),
              Text('$totalSessions ${s.t('sessions', 'حصة')}',
                  style: const TextStyle(color: Color(0xFF9AA3B8), fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 16),
          Solid(label: s.t('New student', 'طالب جديد'), accent: _accent, icon: Icons.add, onTap: _add),
          const SizedBox(height: 20),
          if (list.isEmpty)
            Panel(
                child: Text(s.t('No students yet.', 'مفيش طلاب لسه.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
          ...list.map((x) {
            final owed = x.rate * x.sessions;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text(x.name,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    Text('${money(owed)} ${s.t('due', 'مستحق')}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: owed > 0 ? _accent : const Color(0xFF6E778C))),
                  ]),
                  const SizedBox(height: 6),
                  Text(
                      '${x.sessions} × ${money(x.rate)} · ${s.t('per session', 'للحصة')}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8C96AE))),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: Solid(
                            label: '+ ${s.t('session', 'حصة')}',
                            accent: _accent,
                            onTap: () {
                              setState(() => x.sessions++);
                              _save();
                            })),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Solid(
                            label: s.t('Paid', 'دفع'),
                            accent: const Color(0xFF1E293B),
                            onTap: () {
                              setState(() => x.sessions = 0);
                              _save();
                            })),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                      onPressed: () {
                        setState(() => list.remove(x));
                        _save();
                      },
                    ),
                  ]),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }
}
