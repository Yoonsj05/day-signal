import 'dart:ui' as ui;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: "AIzaSyAx-IQcdZ8oghC-WOrgqUjejPEp2di-fEQ",
  authDomain: "day-signal-6018b.firebaseapp.com",
  projectId: "day-signal-6018b",
  storageBucket: "day-signal-6018b.firebasestorage.app",
  messagingSenderId: "123952085808",
  appId: "1:123952085808:web:0688f3a611c38c733d66f5",
);
const weatherKey = String.fromEnvironment('KMA_API_KEY');
const blue = Color(0xff478bc4),
    ink = Color(0xff243b53),
    bg = Color(0xfff3f7fa),
    pale = Color(0xffe5f1fa),
    yellow = Color(0xfffff3d5),
    green = Color(0xff32815d),
    red = Color(0xffc95353),
    amber = Color(0xffa87820);
const regions = <String, List<int>>{
  '서울': [60, 127],
  '고양': [57, 128],
  '인천': [55, 124],
  '수원': [60, 121],
  '부산': [98, 76],
  '대구': [89, 90],
  '대전': [67, 100],
  '광주': [58, 74],
  '울산': [102, 84],
  '제주': [52, 38],
};
DateTime nowK() => DateTime.now().toUtc().add(const Duration(hours: 9));
String fmt(DateTime d) => DateFormat('MM/dd HH:mm').format(d);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const App());
}

class Logo extends StatelessWidget {
  const Logo({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 25,
    height: 48,
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final c in [
          const Color(0xfff08080),
          const Color(0xffffd36b),
          const Color(0xff74c6a0),
        ])
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
      ],
    ),
  );
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '하루 신호등',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: blue),
      scaffoldBackgroundColor: bg,
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (c, s) => s.connectionState == ConnectionState.waiting
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : s.data == null
          ? const Login()
          : Home(key: ValueKey(s.data!.uid), user: s.data!),
    ),
  );
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _Login();
}

class _Login extends State<Login> {
  final email = TextEditingController(),
      pw = TextEditingController(),
      name = TextEditingController();
  bool signup = false, busy = false;
  String error = '';
  @override
  void dispose() {
    email.dispose();
    pw.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!email.text.contains('@') ||
        pw.text.length < 6 ||
        (signup && name.text.trim().isEmpty)) {
      setState(() => error = '이름, 이메일, 6자리 이상 비밀번호를 확인해 주세요.');
      return;
    }
    final n = name.text.trim(), e = email.text.trim(), p = pw.text;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      if (signup) {
        final r = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: e,
          password: p,
        );
        await r.user!.updateDisplayName(n);
        await FirebaseFirestore.instance
            .collection('users')
            .doc(r.user!.uid)
            .set({'name': n, 'email': e}, SetOptions(merge: true));
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: e,
          password: p,
        );
      }
    } catch (e) {
      if (mounted)
        setState(
          () => error =
              '인증 실패: ${e is FirebaseAuthException ? e.code : '다시 시도해 주세요'}',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Logo()),
                  const SizedBox(height: 12),
                  const Text(
                    '하루 신호등',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),
                  const Text(
                    'DAY SIGNAL · 날씨에 맞춰 하루를 준비해요',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (signup) ...[
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: '이름'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: email,
                    decoration: const InputDecoration(labelText: '이메일'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pw,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: '비밀번호'),
                  ),
                  const SizedBox(height: 12),
                  if (error.isNotEmpty)
                    Text(error, style: const TextStyle(color: red)),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(
                      busy
                          ? '처리 중'
                          : signup
                          ? '회원가입'
                          : '로그인',
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => signup = !signup),
                    child: Text(signup ? '로그인으로 돌아가기' : '처음이신가요? 회원가입'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class Forecast {
  final DateTime date;
  final double temp, humidity, rain, wind;
  final int type, sky;
  Forecast(
    this.date,
    this.temp,
    this.humidity,
    this.rain,
    this.wind,
    this.type,
    this.sky,
  );
  String get condition => type == 3
      ? '눈'
      : type != 0
      ? '강수'
      : sky == 4
      ? '흐림'
      : sky == 3
      ? '구름 많음'
      : '맑음';
  IconData get icon => type == 3
      ? Icons.ac_unit
      : type != 0
      ? Icons.water_drop
      : sky >= 3
      ? Icons.cloud
      : Icons.wb_sunny;
  double get score =>
      (100 -
              rain * .5 -
              wind * 3 -
              (temp - 20).abs() * 1.5 -
              (type != 0 ? 35 : 0))
          .clamp(0, 100)
          .toDouble();
}

Future<List<Forecast>> fetchWeather(String region) async {
  if (weatherKey.isEmpty) throw Exception('config.json 인증키를 확인해 주세요.');
  final ref = nowK().subtract(const Duration(minutes: 20));
  final base = ref.subtract(
    Duration(
      minutes: (ref.hour * 60 + ref.minute - 120) % 180,
      seconds: ref.second,
    ),
  );
  final xy = regions[region]!;
  const cats = ['TMP', 'REH', 'POP', 'PTY', 'SKY', 'WSD'];
  for (var i = 0; i < 2; i++) {
    final b = base.subtract(Duration(hours: i * 3));
    final uri = Uri.https(
      'apis.data.go.kr',
      '/1360000/VilageFcstInfoService_2.0/getVilageFcst',
      {
        'serviceKey': weatherKey,
        'pageNo': '1',
        'numOfRows': '1000',
        'dataType': 'JSON',
        'base_date': DateFormat('yyyyMMdd').format(b),
        'base_time': DateFormat('HHmm').format(b),
        'nx': '${xy[0]}',
        'ny': '${xy[1]}',
      },
    );
    final r = await http.get(uri).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('API HTTP ${r.statusCode}');
    if (r.body.trimLeft().startsWith('<'))
      throw Exception('API 인증키 및 승인 확인 필요');
    final root = jsonDecode(utf8.decode(r.bodyBytes))['response'];
    final code = '${root?['header']?['resultCode']}';
    if (code == '03') continue;
    if (code != '00' && code != '0') throw Exception('기상청 응답 오류: $code');
    final items = root['body']['items']['item'];
    if (items is! List) continue;
    final grouped = <DateTime, Map<String, double>>{};
    for (final item in items) {
      final cat = '${item['category']}';
      if (!cats.contains(cat)) continue;
      final v = double.tryParse('${item['fcstValue']}');
      if (v == null || !v.isFinite || v.abs() >= 900) continue;
      final d = '${item['fcstDate']}',
          t = '${item['fcstTime']}'.padLeft(4, '0');
      final date = DateTime.utc(
        int.parse(d.substring(0, 4)),
        int.parse(d.substring(4, 6)),
        int.parse(d.substring(6, 8)),
        int.parse(t.substring(0, 2)),
        int.parse(t.substring(2)),
      );
      grouped.putIfAbsent(date, () => {})[cat] = v;
    }
    final n = nowK(), current = DateTime.utc(n.year, n.month, n.day, n.hour);
    final result = <Forecast>[];
    for (final e in grouped.entries) {
      final v = e.value;
      if (e.key.isBefore(current) || !cats.every(v.containsKey)) continue;
      result.add(
        Forecast(
          e.key,
          v['TMP']!,
          v['REH']!,
          v['POP']!,
          v['WSD']!,
          v['PTY']!.toInt(),
          v['SKY']!.toInt(),
        ),
      );
    }
    result.sort((a, b) => a.date.compareTo(b.date));
    if (result.isNotEmpty) return result.take(24).toList();
  }
  throw Exception('조회 가능한 예보가 없습니다.');
}

class Home extends StatefulWidget {
  final User user;
  const Home({super.key, required this.user});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  String region = '서울', error = '';
  int preferred = 9, index = 0, request = 0;
  bool loading = true, saving = false;
  List<Forecast> data = [];
  List<Map<String, dynamic>> plans = [];
  Map<String, bool> checks = {};
  List<String> custom = [];
  List<String> hidden = [];
  String page = "";
  DateTime day = DateTime(nowK().year, nowK().month, nowK().day);
  DocumentReference<Map<String, dynamic>> get doc =>
      FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final v = (await doc.get()).data();
      if (!mounted) return;
      if (v != null) {
        if (regions.containsKey(v['region'])) region = v['region'];
        if (v['preferredHour'] is int) preferred = v['preferredHour'];
        plans = (v['plans'] as List? ?? [])
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        checks = Map<String, bool>.from(v['checks'] as Map? ?? {});
        custom = List<String>.from(v['custom'] as List? ?? []);
        hidden = List<String>.from(v['hidden'] as List? ?? []);
      }
    } catch (_) {
      notice('개인 설정을 불러오지 못했어요.');
    }
    if (mounted) await refresh();
  }

  void notice(String s) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await doc.set({
        'region': region,
        'preferredHour': preferred,
        'plans': plans,
        'checks': checks,
        'custom': custom,
        'hidden': hidden,
      }, SetOptions(merge: true));
      notice('저장했어요.');
    } catch (_) {
      notice('저장 실패: 다시 저장해 주세요.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> refresh() async {
    final id = ++request;
    setState(() {
      loading = true;
      error = '';
      data = [];
      index = 0;
    });
    try {
      final v = await fetchWeather(region);
      if (!mounted || id != request) return;
      setState(() {
        data = v;
        final i = v.indexWhere((x) => x.date.hour == preferred);
        index = i < 0 ? 0 : i;
        loading = false;
      });
    } catch (e) {
      if (!mounted || id != request) return;
      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  void select(int i) {
    setState(() {
      index = i;
      preferred = data[i].date.hour;
    });
  }

  Forecast? forecastFor(Map<String, dynamic> p) {
    if (p['region'] != region) return null;
    for (final f in data) {
      final d = DateTime.parse(p['date']);
      if (f.date.year == d.year &&
          f.date.month == d.month &&
          f.date.day == d.day &&
          f.date.hour == d.hour)
        return f;
    }
    return null;
  }

  String outfit(double t) => t <= 4
      ? '패딩, 목도리, 장갑'
      : t <= 8
      ? '코트, 니트'
      : t <= 16
      ? '재킷, 긴 바지'
      : t <= 22
      ? '긴팔, 가디건'
      : '가벼운 옷';
  bool wet(Forecast f) => f.type != 0 || f.rain >= 60;
  String advice(Forecast f) => wet(f)
      ? '우산 준비'
      : f.temp <= 4
      ? '방한 필요'
      : f.score >= 75
      ? '외출 추천'
      : '날씨 주의';
  Future<void> edit([int? i]) async {
    if (saving) return;
    final old = i == null ? null : plans[i];
    final n = TextEditingController(text: old?['name'] ?? '');
    final initial = old == null ? day : DateTime.parse(old['date']);
    var d = DateTime(initial.year, initial.month, initial.day);
    var t = TimeOfDay(hour: old == null ? 9 : initial.hour, minute: 0);
    var r = old?['region'] as String? ?? region;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, ss) => AlertDialog(
          title: Text(i == null ? '일정 추가' : '일정 수정'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: n,
                  decoration: const InputDecoration(labelText: '일정 이름'),
                ),
                TextButton(
                  onPressed: () async {
                    final v = await showDatePicker(
                      context: c,
                      initialDate: d,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (v != null) ss(() => d = v);
                  },
                  child: Text(DateFormat('yyyy-MM-dd').format(d)),
                ),
                TextButton(
                  onPressed: () async {
                    final v = await showTimePicker(context: c, initialTime: t);
                    if (v != null) ss(() => t = v);
                  },
                  child: Text(t.format(c)),
                ),
                DropdownButton<String>(
                  value: r,
                  items: [
                    for (final x in regions.keys)
                      DropdownMenuItem(value: x, child: Text(x)),
                  ],
                  onChanged: (v) => ss(() => r = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('저장'),
            ),
          ],
        ),
      ),
    );
    final title = n.text.trim();
    n.dispose();
    if (ok != true || title.isEmpty || !mounted) return;
    setState(() {
      final p = {
        'name': title,
        'date': DateTime.utc(
          d.year,
          d.month,
          d.day,
          t.hour,
          t.minute,
        ).toIso8601String(),
        'region': r,
      };
      if (i == null)
        plans.add(p);
      else
        plans[i] = p;
      day = d;
      plans.sort((a, b) => ('${a['date']}').compareTo('${b['date']}'));
    });
    await save();
  }

  Widget card(String title, Widget child, {Color color = Colors.white}) =>
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xffe0ebf4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap:
                        page.isEmpty && titles.any((x) => title.startsWith(x))
                        ? () => setState(
                            () => page = titles.firstWhere(
                              (x) => title.startsWith(x),
                            ),
                          )
                        : null,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ),
                ),
                if (page.isEmpty && titles.any((x) => title.startsWith(x)))
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: "상세 보기",
                    onPressed: () => setState(
                      () =>
                          page = titles.firstWhere((x) => title.startsWith(x)),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );
  Widget stack(List<Widget> w) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < w.length; i++) ...[
        if (i > 0) const SizedBox(height: 10),
        w[i],
      ],
    ],
  );
  Widget signal(String name, String status, String desc, Color c) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.circle, size: 10, color: c),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                status,
                style: TextStyle(color: c, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        Text(desc, style: const TextStyle(fontSize: 11), maxLines: 2),
      ],
    ),
  );
  List<Widget> dashboard() {
    if (data.isEmpty) {
      return [const Center(child: Text("날씨 정보를 불러온 뒤 확인해 주세요."))];
    }
    final f = data[index];
    final ranked = [...data]..sort((a, b) => b.score.compareTo(a.score));
    final best = ranked.first;
    final temps = data.map((x) => x.temp).toList()..sort();
    final diff = temps.last - temps.first;
    final window = data.skip(index).take(3).toList();
    final bad = window.any(
      (x) => wet(x) || x.humidity >= 80 || x.temp <= 0 || x.wind >= 10,
    );
    final good =
        window.length == 3 &&
        window.last.date.difference(window.first.date).inHours == 2 &&
        window.every(
          (x) => x.humidity <= 60 && x.rain < 30 && x.temp >= 15 && !wet(x),
        );
    final relevant = [f, ...plans.map(forecastFor).whereType<Forecast>()];
    final supplies = <String>{
      '휴대폰',
      '외출 필수품',
      if (relevant.any((x) => x.temp <= 4)) ...['두꺼운 패딩', '목도리', '장갑'],
      if (relevant.any((x) => x.rain >= 30 || x.type != 0)) '휴대용 우산',
      if (relevant.any((x) => x.temp > 4 && x.temp <= 16)) '겉옷',
      ...custom,
    }.where((x) => !hidden.contains(x)).toList();
    final count = supplies.where((s) => checks[s] == true).length;
    final current = data.first;
    final left = stack([
      card(
        '현재 시간의 날씨',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$region · ${fmt(current.date)} 예보'),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${current.temp.round()}°C',
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
                Icon(current.icon, size: 52, color: const Color(0xffe7ae37)),
              ],
            ),
            Text(current.condition),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('습도 ${current.humidity.round()}%'),
                Text('강수 ${current.rain.round()}%'),
                Text('풍속 ${current.wind}m/s'),
              ],
            ),
          ],
        ),
        color: pale,
      ),
      card(
        '외출하기 좋은 시간',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fmt(best.date),
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            Text('외출 적합도 ${best.score.round()}점 · 상대 비교'),
            TextButton(
              onPressed: () => select(data.indexOf(best)),
              child: const Text('추천 시간 선택'),
            ),
          ],
        ),
        color: yellow,
      ),
      card(
        '외출 전 날씨 변화',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '예보 범위 최저 ${temps.first.round()}° / 최고 ${temps.last.round()}°',
            ),
            const SizedBox(height: 5),
            Container(
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: const LinearGradient(
                  colors: [blue, Color(0xffffd36b)],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '기온차 ${diff.round()}°C · ${diff >= 8 ? '겹쳐 입기 좋은 옷을 준비해요.' : '선택 시간의 기온을 확인해요.'}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    ]);
    final middle = stack([
      card(
        '나의 생활 신호등',
        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: signal(
                    '우산',
                    wet(f)
                        ? '필요'
                        : f.rain >= 30
                        ? '주의'
                        : '양호',
                    '강수 ${f.rain.round()}%',
                    wet(f)
                        ? red
                        : f.rain >= 30
                        ? amber
                        : green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: signal(
                    '빨래',
                    bad
                        ? '비추천'
                        : good
                        ? '추천'
                        : '주의',
                    bad ? '실내 건조 추천' : '향후 3시간 기준',
                    bad
                        ? red
                        : good
                        ? green
                        : amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: signal(
                    '옷차림',
                    f.temp <= 4 ? '방한 필요' : '준비',
                    outfit(f.temp),
                    f.temp <= 4 ? amber : green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: signal(
                    '외출',
                    advice(f),
                    '적합도 ${f.score.round()}점',
                    wet(f)
                        ? red
                        : f.score >= 75
                        ? green
                        : amber,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      card(
        '외출 준비물 · $count/${supplies.length}',
        Column(
          children: [
            LinearProgressIndicator(
              value: supplies.isEmpty ? 0 : count / supplies.length,
            ),
            for (final s in supplies.take(5))
              CheckboxListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s,
                  style: TextStyle(
                    fontSize: 13,
                    decoration: checks[s] == true
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                value: checks[s] == true,
                onChanged: saving
                    ? null
                    : (v) {
                        setState(() => checks[s] = v ?? false);
                        save();
                      },
              ),
          ],
        ),
      ),
    ]);
    final right = card(
      '나의 일정 플래너',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: saving ? null : () => edit(),
            icon: const Icon(Icons.add),
            label: const Text('일정 추가'),
          ),
          const SizedBox(height: 6),
          if (plans.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('외출 일정을 등록하면 날씨를 분석해요.'),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 160),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: plans.length,
              itemBuilder: (c, i) {
                final p = plans[i], w = forecastFor(p);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${p['name']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${fmt(DateTime.parse(p['date']))} · ${p['region']}\n${w == null ? '현재 예보 범위 밖 또는 다른 지역' : '${w.temp.round()}°C · ${advice(w)}'}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') {
                        edit(i);
                      } else {
                        setState(() => plans.removeAt(i));
                        save();
                      }
                    },
                    itemBuilder: (c) => const [
                      PopupMenuItem(value: 'edit', child: Text('수정')),
                      PopupMenuItem(value: 'delete', child: Text('삭제')),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '일정 가이드\n${relevant.any(wet)
                  ? '강수 예보가 있는 일정은 우산을 준비해요.'
                  : relevant.any((x) => x.temp <= 4)
                  ? '추운 시간대 일정에는 방한용품을 준비해요.'
                  : '일정별 날씨를 확인하고 외출해요.'}\n추천 대체 시간: ${fmt(best.date)}',
            ),
          ),
        ],
      ),
    );
    return [left, middle, right];
  }

  final titles = [
    '현재 시간의 날씨',
    '외출하기 좋은 시간',
    '외출 전 날씨 변화',
    '나의 생활 신호등',
    '외출 준비물',
    '나의 일정 플래너',
    '시간대별 날씨',
  ];
  Future<void> addSupply([String? old]) async {
    if (saving) return;
    final ctl = TextEditingController(text: old ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(old == null ? '준비물 추가' : '준비물 수정'),
        content: TextField(
          controller: ctl,
          decoration: const InputDecoration(labelText: '준비물 이름'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    final v = ctl.text.trim();
    ctl.dispose();
    if (ok != true || v.isEmpty || !mounted) return;
    setState(() {
      if (old != null && old != v) {
        custom.remove(old);
        hidden.add(old);
        checks.remove(old);
      }
      if (!custom.contains(v)) custom.add(v);
      hidden.remove(v);
    });
    await save();
  }

  Widget detail() {
    final f = data[index];
    final relevant = [f, ...plans.map(forecastFor).whereType<Forecast>()];
    final supplies = <String>{
      '휴대폰',
      '외출 필수품',
      if (relevant.any((x) => x.temp <= 4)) ...['두꺼운 패딩', '목도리', '장갑'],
      if (relevant.any((x) => x.rain >= 30 || x.type != 0)) '휴대용 우산',
      if (relevant.any((x) => x.temp > 4 && x.temp <= 16)) '겉옷',
      ...custom,
    }.where((x) => !hidden.contains(x)).toList();
    final ranked = [...data]..sort((a, b) => b.score.compareTo(a.score));
    final temps = data.map((x) => x.temp).toList()..sort();
    final w = data.skip(index).take(3).toList();
    final bad = w.any(
      (x) => wet(x) || x.humidity >= 80 || x.temp <= 0 || x.wind >= 10,
    );
    final good =
        w.length == 3 &&
        w.last.date.difference(w.first.date).inHours == 2 &&
        w.every(
          (x) => x.humidity <= 60 && x.rain < 30 && x.temp >= 15 && !wet(x),
        );
    final done = supplies.where((x) => checks[x] == true).length;
    final todayPlans = List<int>.generate(plans.length, (i) => i)
        .where(
          (i) =>
              DateFormat('yyyyMMdd').format(DateTime.parse(plans[i]['date'])) ==
              DateFormat('yyyyMMdd').format(day),
        )
        .toList();
    final sections = <Widget>[];
    final n = titles.indexOf(page);
    if (n == 0) {
      final x = data.first;
      sections.add(
        panel(
          '현재 시간대 예보',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$region · ${fmt(x.date)}'),
                        Text(
                          '${x.temp.round()}°',
                          style: const TextStyle(
                            fontSize: 76,
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                        Text(x.condition, style: const TextStyle(fontSize: 24)),
                      ],
                    ),
                  ),
                  Icon(
                    x.sky == 1 ? Icons.wb_sunny_rounded : Icons.cloud_rounded,
                    size: 100,
                    color: Colors.amber,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  metric(
                    '습도',
                    '${x.humidity.round()}%',
                    Icons.water_drop_outlined,
                  ),
                  metric('강수확률', '${x.rain.round()}%', Icons.umbrella_outlined),
                  metric('풍속', '${x.wind} m/s', Icons.air),
                ],
              ),
            ],
          ),
          tint: const Color(0xffe0f0fc),
        ),
      );
      sections.add(panel('기온 변화', graph(data)));
    } else if (n == 1) {
      sections.add(
        panel(
          '추천 시간 TOP 3',
          LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth > 720
                  ? (box.maxWidth - 24) / 3
                  : box.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < ranked.length && i < 3; i++)
                    SizedBox(
                      width: width,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? const Color(0xfffff2cd)
                              : const Color(0xffeaf4fb),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${i + 1}위 · ${fmt(ranked[i].date)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${ranked[i].score.round()}점',
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                color: ink,
                              ),
                            ),
                            Text(
                              '${ranked[i].temp.round()}°C · 강수 ${ranked[i].rain.round()}%',
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () {
                                select(data.indexOf(ranked[i]));
                                setState(() => page = '');
                              },
                              child: const Text('시간 선택'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
      sections.add(
        panel(
          '시간대별 추천 순위',
          Column(
            children: [
              const Text(
                '기온 · 강수 · 풍속을 반영한 상대적 외출 적합도',
                style: TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < ranked.length; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xfff1f7fb),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        child: Text('${i + 1}'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fmt(ranked[i].date),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${ranked[i].temp.round()}°C · 강수 ${ranked[i].rain.round()}%',
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: ranked[i].score.toDouble() / 100,
                                minHeight: 7,
                                color: ranked[i].score >= 75
                                    ? Colors.teal
                                    : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${ranked[i].score.round()}점',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () {
                          select(data.indexOf(ranked[i]));
                          setState(() => page = '');
                        },
                        child: const Text('선택'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    } else if (n == 2) {
      sections.add(
        panel(
          '예보 범위 기온 변화',
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              metric('최저', '${temps.first.round()}°C', Icons.ac_unit),
              metric('최고', '${temps.last.round()}°C', Icons.wb_sunny),
              metric(
                '기온차',
                '${(temps.last - temps.first).round()}°C',
                Icons.thermostat,
              ),
            ],
          ),
        ),
      );
      sections.add(panel('시간대별 기온 그래프', graph(data)));
      sections.add(
        panel(
          '강수확률 변화',
          Column(
            children: [
              for (final x in data)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(width: 110, child: Text(fmt(x.date))),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: x.rain / 100,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('${x.rain.round()}%'),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    } else if (n == 3) {
      sections.add(
        panel(
          '선택한 시간 · ${fmt(f.date)}',
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              signalTile(
                '우산',
                advice(f),
                '강수확률 ${f.rain.round()}%',
                Icons.umbrella,
                wet(f) ? Colors.red : Colors.teal,
              ),
              signalTile(
                '빨래',
                bad
                    ? '비추천'
                    : good
                    ? '양호'
                    : '주의',
                '향후 3시간 건조 조건',
                Icons.local_laundry_service,
                bad
                    ? Colors.red
                    : good
                    ? Colors.teal
                    : Colors.orange,
              ),
              signalTile(
                '옷차림',
                outfit(f.temp),
                '기온 ${f.temp.round()}°C',
                Icons.checkroom,
                Colors.orange,
              ),
              signalTile(
                '외출',
                '${f.score.round()}점',
                '기온 · 강수 · 풍속 기준',
                Icons.directions_walk,
                f.score >= 75 ? Colors.teal : Colors.orange,
              ),
            ],
          ),
        ),
      );
      sections.add(panel('날씨 맞춤 옷차림', outfitCards(f)));
    } else if (n == 4) {
      sections.add(
        panel(
          '외출 준비 진행률',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$done / ${supplies.length} 완료',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: supplies.isEmpty ? 0 : done / supplies.length,
                minHeight: 12,
                color: Colors.teal,
              ),
            ],
          ),
          tint: const Color(0xffe4f5ef),
        ),
      );
      sections.add(
        panel(
          '나의 준비물',
          Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: saving ? null : () => addSupply(),
                  icon: const Icon(Icons.add),
                  label: const Text('준비물 추가'),
                ),
              ),
              for (final x in supplies) ...[
                ListTile(
                  leading: Checkbox(
                    value: checks[x] == true,
                    onChanged: saving
                        ? null
                        : (v) {
                            setState(() => checks[x] = v == true);
                            save();
                          },
                  ),
                  title: Text(
                    x,
                    style: TextStyle(
                      decoration: checks[x] == true
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(custom.contains(x) ? '직접 추가' : '날씨 맞춤 추천'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: saving ? null : () => addSupply(x),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: saving
                            ? null
                            : () {
                                setState(() {
                                  custom.remove(x);
                                  hidden.add(x);
                                  checks.remove(x);
                                });
                                save();
                              },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
                const Divider(),
              ],
              TextButton(
                onPressed: saving
                    ? null
                    : () {
                        setState(() => hidden.clear());
                        save();
                      },
                child: const Text('자동 추천 항목 복원'),
              ),
            ],
          ),
        ),
      );
    } else if (n == 5) {
      final calendar = panel(
        '월간 달력',
        CalendarDatePicker(
          initialDate: day,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          onDateChanged: (v) => setState(() => day = v),
        ),
      );
      final agenda = panel(
        '${DateFormat('MM/dd').format(day)} 일정',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: saving ? null : () => edit(),
              icon: const Icon(Icons.add),
              label: const Text('일정 추가'),
            ),
            const SizedBox(height: 16),
            if (todayPlans.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('등록된 일정이 없어요.'),
              ),
            for (final i in todayPlans) ...[
              ListTile(
                title: Text(
                  '${plans[i]['name']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${fmt(DateTime.parse(plans[i]['date']))} · ${plans[i]['region']} · ${forecastFor(plans[i]) == null ? '예보 범위 밖 또는 다른 지역' : advice(forecastFor(plans[i])!)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: saving ? null : () => edit(i),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      onPressed: saving
                          ? null
                          : () {
                              setState(() => plans.removeAt(i));
                              save();
                            },
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ],
        ),
      );
      sections.add(
        LayoutBuilder(
          builder: (context, b) => b.maxWidth > 760
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: calendar),
                    const SizedBox(width: 20),
                    Expanded(child: agenda),
                  ],
                )
              : Column(
                  children: [calendar, const SizedBox(height: 20), agenda],
                ),
        ),
      );
    } else if (n == 6) {
      sections.add(
        panel(
          '기온 추이',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  metric('최저 기온', '${temps.first.round()}°C', Icons.ac_unit),
                  metric('최고 기온', '${temps.last.round()}°C', Icons.wb_sunny),
                  metric(
                    '기온차',
                    '${(temps.last - temps.first).round()}°C',
                    Icons.thermostat,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 240,
                child: CustomPaint(
                  painter: HourlyPainter(data),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      );
      sections.add(
        panel(
          '시간대별 상세 예보',
          LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth),
                child: DataTable(
                  headingRowColor: MaterialStateProperty.all(
                    const Color(0xffeaf4fb),
                  ),
                  columns: const [
                    DataColumn(label: Text('시간')),
                    DataColumn(label: Text('날씨')),
                    DataColumn(label: Text('기온')),
                    DataColumn(label: Text('습도')),
                    DataColumn(label: Text('강수확률')),
                    DataColumn(label: Text('풍속')),
                  ],
                  rows: [
                    for (var i = 0; i < data.length; i++)
                      DataRow(
                        color: MaterialStateProperty.all(
                          i.isEven ? const Color(0xfff7fafc) : Colors.white,
                        ),
                        cells: [
                          DataCell(Text(fmt(data[i].date))),
                          DataCell(Text(data[i].condition)),
                          DataCell(
                            Text(
                              '${data[i].temp.round()}°C',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          DataCell(Text('${data[i].humidity.round()}%')),
                          DataCell(Text('${data[i].rain.round()}%')),
                          DataCell(Text('${data[i].wind} m/s')),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(28),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => page = ''),
            icon: const Icon(Icons.arrow_back),
            label: const Text('대시보드'),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          page,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: ink,
          ),
        ),
        Text(
          '$region · 기상청 단기예보',
          style: const TextStyle(color: Colors.blueGrey),
        ),
        const SizedBox(height: 24),
        for (final section in sections) ...[
          section,
          const SizedBox(height: 20),
        ],
      ],
    );
  }

  Widget outfitCards(Forecast f) {
    final t = f.temp;
    final List<String> clothes;
    if (t <= 4) {
      clothes = ['기모 내의 · 니트', '기모 바지', '두꺼운 패딩', '목도리 · 장갑'];
    } else if (t <= 8) {
      clothes = ['니트 · 긴팔', '두꺼운 긴 바지', '코트 · 경량 패딩', '목도리'];
    } else if (t <= 12) {
      clothes = ['맨투맨 · 니트', '청바지', '트렌치코트', '얇은 스카프'];
    } else if (t <= 16) {
      clothes = ['긴팔 티셔츠', '긴 바지', '재킷', '얇은 스카프'];
    } else if (t <= 22) {
      clothes = ['긴팔 티셔츠', '면바지', '얇은 가디건', '모자'];
    } else if (t <= 27) {
      clothes = ['반팔 티셔츠', '얇은 바지', '얇은 셔츠 (선택)', '모자 · 선글라스'];
    } else {
      clothes = ['통기성 좋은 반팔', '반바지 · 린넨 바지', '필요 시 얇은 겉옷', '모자 · 선글라스'];
    }
    const labels = ['상의', '하의', '아우터', '액세서리'];
    const icons = [
      Icons.checkroom,
      Icons.dry_cleaning,
      Icons.ac_unit,
      Icons.watch,
    ];
    const colors = [
      Color(0xffe0f0fc),
      Color(0xffe4f5ef),
      Color(0xfffff2cd),
      Color(0xfff0eafa),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${fmt(f.date)} · ${t.round()}°C · ${f.condition}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: 210,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors[i],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icons[i], size: 40, color: ink),
                    const SizedBox(height: 12),
                    Text(
                      labels[i],
                      style: const TextStyle(color: Colors.blueGrey),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      clothes[i],
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (f.type != 0 || f.rain >= 30)
          const Text('강수 가능성이 있어 우산과 방수 신발을 준비해 보세요.'),
        if (f.wind >= 5) const Text('바람이 강해 체감온도가 낮을 수 있어요. 방풍 겉옷을 추천해요.'),
        const Text(
          '기온 기준의 참고용 추천이며 개인 체감온도와 활동량에 따라 조절해 주세요.',
          style: TextStyle(color: Colors.blueGrey),
        ),
      ],
    );
  }

  Widget panel(String title, Widget child, {Color tint = Colors.white}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xffe0ebf4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      );
  Widget metric(String title, String value, IconData icon) => Container(
    width: 155,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xfff1f7fb),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.blueGrey),
        const SizedBox(height: 8),
        Text(title),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: ink,
          ),
        ),
      ],
    ),
  );
  Widget signalTile(
    String title,
    String status,
    String desc,
    IconData icon,
    Color color,
  ) => Container(
    width: 290,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: color.withOpacity(.08),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 36, color: color),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 18)),
        Text(
          status,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(desc),
      ],
    ),
  );
  Widget graph(List<Forecast> values) => SizedBox(
    height: 210,
    child: CustomPaint(
      painter: TemperaturePainter(values.map((x) => x.temp).toList()),
      child: const SizedBox.expand(),
    ),
  );
  Widget weatherRow(Forecast x) => Text(
    '${x.temp.round()}°C · ${x.condition} · 습도 ${x.humidity.round()}% · 강수 ${x.rain.round()}% · 풍속 ${x.wind}m/s',
  );
  final navIcons = <IconData>[
    Icons.dashboard_outlined,
    Icons.wb_sunny_outlined,
    Icons.schedule,
    Icons.show_chart,
    Icons.traffic_outlined,
    Icons.checklist,
    Icons.calendar_month,
    Icons.cloud_outlined,
  ];
  Widget navigation(bool compact) {
    final names = ['오늘의 대시보드', ...titles];
    return Container(
      width: compact ? 72 : 218,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Logo(),
              if (!compact) ...[
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '하루 신호등',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    Text(
                      'DAY SIGNAL',
                      style: TextStyle(fontSize: 10, letterSpacing: 2),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: ListView.builder(
              itemCount: names.length,
              itemBuilder: (context, i) {
                final target = i == 0 ? '' : titles[i - 1];
                final active = page == target;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: active ? pale : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => page = target),
                      child: Tooltip(
                        message: names[i],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                navIcons[i],
                                size: 20,
                                color: active ? ink : Colors.blueGrey,
                              ),
                              if (!compact) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    names[i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: active ? ink : Colors.blueGrey,
                                      fontWeight: active
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(),
          if (!compact)
            Text(
              '${widget.user.displayName ?? '사용자'} 님',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          IconButton(
            tooltip: '로그아웃',
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, bounds) => Row(
        children: [
          navigation(bounds.maxWidth < 1000),
          Expanded(
            child: page.isNotEmpty
                ? detail()
                : LayoutBuilder(
                    builder: (c, b) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1500),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 12,
                                runSpacing: 8,
                                children: [
                                  const Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '오늘도 기분 좋은 하루를 준비해요!',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: ink,
                                        ),
                                      ),
                                      Text('나의 날씨 맞춤 생활 가이드'),
                                    ],
                                  ),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      DropdownButton<String>(
                                        value: region,
                                        items: [
                                          for (final r in regions.keys)
                                            DropdownMenuItem(
                                              value: r,
                                              child: Text(r),
                                            ),
                                        ],
                                        onChanged: loading || saving
                                            ? null
                                            : (v) {
                                                setState(() => region = v!);
                                                refresh();
                                              },
                                      ),
                                      if (data.isNotEmpty)
                                        DropdownButton<int>(
                                          value: index,
                                          items: [
                                            for (
                                              var i = 0;
                                              i < data.length;
                                              i++
                                            )
                                              DropdownMenuItem(
                                                value: i,
                                                child: Text(fmt(data[i].date)),
                                              ),
                                          ],
                                          onChanged: (v) => select(v!),
                                        ),
                                      FilledButton(
                                        onPressed: loading || saving
                                            ? null
                                            : save,
                                        child: Text(saving ? '저장 중' : '설정 저장'),
                                      ),
                                      IconButton(
                                        onPressed: loading ? null : refresh,
                                        icon: const Icon(Icons.refresh),
                                        tooltip: '날씨 새로고침',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (loading)
                                const Center(child: CircularProgressIndicator())
                              else if (error.isNotEmpty)
                                card(
                                  '날씨 조회 실패',
                                  Column(
                                    children: [
                                      Text(error),
                                      TextButton(
                                        onPressed: refresh,
                                        child: const Text('다시 조회'),
                                      ),
                                    ],
                                  ),
                                )
                              else if (data.isNotEmpty) ...[
                                if (b.maxWidth >= 900)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (final w in dashboard())
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                            ),
                                            child: w,
                                          ),
                                        ),
                                    ],
                                  )
                                else
                                  stack(dashboard()),
                                const SizedBox(height: 10),
                                card(
                                  '시간대별 날씨',
                                  SizedBox(
                                    height: 76,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: data.length,
                                      separatorBuilder: (c, i) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (c, i) {
                                        final f = data[i];
                                        return InkWell(
                                          onTap: () => select(i),
                                          child: Container(
                                            width: 105,
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: i == index ? pale : bg,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: i == index
                                                    ? blue
                                                    : Colors.transparent,
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  fmt(f.date),
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                  ),
                                                ),
                                                Text(
                                                  '${f.temp.round()}°C',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 17,
                                                  ),
                                                ),
                                                Text(
                                                  f.condition,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              const Text(
                                '기상청 단기예보 · 생활 신호등은 자체 분석 참고 정보입니다.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            ],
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

class TemperaturePainter extends CustomPainter {
  final List<double> values;
  TemperaturePainter(this.values);
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final sorted = [...values]..sort();
    final lo = sorted.first, hi = sorted.last;
    final range = hi == lo ? 1.0 : hi - lo;
    final width = size.width - 48, height = size.height - 48;
    final grid = Paint()
      ..color = const Color(0xffe0ebf4)
      ..strokeWidth = 1;
    for (var i = 0; i < 5; i++) {
      final y = 20 + height * i / 4;
      canvas.drawLine(Offset(24, y), Offset(size.width - 24, y), grid);
    }
    final line = Paint()
      ..color = const Color(0xff559bc9)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = 24 + width * i / (values.length > 1 ? values.length - 1 : 1),
          y = 20 + height * (hi - values[i]) / range;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      if (i % 4 == 0 || i == values.length - 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${values[i].round()}°',
            style: const TextStyle(color: Color(0xff24394b), fontSize: 12),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, y - 17));
      }
    }
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant TemperaturePainter oldDelegate) => true;
}

class HourlyPainter extends CustomPainter {
  final List<Forecast> values;
  HourlyPainter(this.values);
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width < 100) return;
    final temps = values.map((x) => x.temp).toList()..sort();
    final lo = temps.first - 1, hi = temps.last + 1;
    final w = size.width - 64, h = size.height - 64;
    final bottom = 20 + h;
    final grid = Paint()..color = const Color(0xffe0ebf4);
    void label(String text, double x, double y) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(fontSize: 11, color: Color(0xff526879)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y));
    }

    for (var j = 0; j <= 4; j++) {
      final y = 20 + h * j / 4;
      canvas.drawLine(Offset(32, y), Offset(size.width - 32, y), grid);
      label('${(hi - (hi - lo) * j / 4).round()}°', 14, y - 7);
    }
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      points.add(
        Offset(
          32 + w * i / (values.length > 1 ? values.length - 1 : 1),
          20 + h * (hi - values[i].temp) / (hi - lo),
        ),
      );
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final area = Path.from(path)
      ..lineTo(points.last.dx, bottom)
      ..lineTo(points.first.dx, bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = const Color(0xffe0f0fc));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff559bc9)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    final step = (values.length / (size.width / 95).clamp(2, 8)).ceil();
    for (var i = 0; i < points.length; i++) {
      if (i % step != 0 && i != points.length - 1) continue;
      if (i != points.length - 1 && points.last.dx - points[i].dx < 55)
        continue;
      final p = points[i];
      canvas.drawCircle(p, 4, Paint()..color = const Color(0xff559bc9));
      label('${values[i].temp.round()}°', p.dx, p.dy - 18);
      label(DateFormat('MM/dd').format(values[i].date), p.dx, bottom + 7);
      label(DateFormat('HH:mm').format(values[i].date), p.dx, bottom + 21);
    }
  }

  @override
  bool shouldRepaint(covariant HourlyPainter oldDelegate) => true;
}
