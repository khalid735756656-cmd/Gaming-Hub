
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:card_swiper/card_swiper.dart';
import 'package:getwidget/getwidget.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
import 'dart:convert';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DB.instance.database;
  runApp(const GamingHub());
}

const purple = Color(0xFF8B5CF6);
const dark = Color(0xFF10101A);

class GamingHub extends StatelessWidget {
  const GamingHub({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gaming Hub',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: dark,
        colorScheme: ColorScheme.fromSeed(seedColor: purple, brightness: Brightness.dark),
      ),
      home: const LoginPage(),
    );
  }
}

class DB {
  DB._();
  static final DB instance = DB._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final folder = await getDatabasesPath();
    _db = await openDatabase(
      p.join(folder, 'gaming_hub.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE ratings(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            game_id INTEGER NOT NULL,
            stars INTEGER NOT NULL,
            UNIQUE(user_id, game_id),
            FOREIGN KEY(user_id) REFERENCES users(id)
          )
        ''');
      },
    );
    return _db!;
  }

  String hash(String value) => sha256.convert(utf8.encode(value)).toString();

  Future<int> register(String name, String email, String password) async {
    final db = await database;
    return db.insert('users', {
      'username': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': hash(password),
    });
  }

  Future<Map<String, Object?>?> login(String email, String password) async {
    final db = await database;
    final result = await db.query('users',
      where: 'email = ? AND password = ?',
      whereArgs: [email.trim().toLowerCase(), hash(password)]);
    return result.isEmpty ? null : result.first;
  }

  Future<void> rate(int userId, int gameId, int stars) async {
    final db = await database;
    await db.insert('ratings',
      {'user_id': userId, 'game_id': gameId, 'stars': stars},
      conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> myRate(int userId, int gameId) async {
    final db = await database;
    final rows = await db.query('ratings',
      where: 'user_id=? AND game_id=?', whereArgs: [userId, gameId]);
    return rows.isEmpty ? 0 : rows.first['stars'] as int;
  }

  Future<double> average(int gameId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT AVG(stars) AS avg FROM ratings WHERE game_id=?', [gameId]);
    final value = rows.first['avg'];
    return value == null ? 0 : (value as num).toDouble();
  }

  Future<int> ratingCount(int userId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ratings WHERE user_id=?', [userId]);
    return rows.first['total'] as int;
  }
}

class Game {
  final int id;
  final String name, category, info, image;
  final int progress;
  const Game(this.id, this.name, this.category, this.info, this.image, this.progress);
}

const gameList = [
  Game(1, 'God of War Ragnarök', 'Action / Adventure',
    'مغامرة وقتال في عالم الأساطير. استكشف العوالم وأكمل المهام.',
    'https://images.unsplash.com/photo-1511512578047-dfb367046420?w=900', 75),
  Game(2, 'Call of Duty', 'Shooting',
    'لعبة تصويب ومنافسة جماعية تحتاج إلى التخطيط والعمل مع الفريق.',
    'https://images.unsplash.com/photo-1542751371-adc38448a05e?w=900', 60),
  Game(3, 'Minecraft', 'Adventure',
    'ابنِ عالمك الخاص واجمع الموارد واستكشف أماكن جديدة.',
    'https://images.unsplash.com/photo-1603481546238-487240415921?w=900', 45),
  Game(4, 'Fortnite', 'Battle Royale',
    'نافس لاعبين آخرين وحاول أن تكون آخر لاعب صامد.',
    'https://images.unsplash.com/photo-1493711662062-fa541adb21fc?w=900', 30),
];

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      message(context, 'أدخل البريد وكلمة المرور'); return;
    }
    final user = await DB.instance.login(email.text, password.text);
    if (!mounted) return;
    if (user == null) {
      message(context, 'بيانات الدخول غير صحيحة'); return;
    }
    Navigator.pushReplacement(context,
      MaterialPageRoute(builder: (_) => HomePage(user: user)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Icon(Icons.sports_esports, size: 75, color: purple),
          const SizedBox(height: 12),
          const Text('Gaming Hub', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
          const Text('اكتشف الألعاب وشارك تقييمك'),
          const SizedBox(height: 30),
          TextField(controller: email, decoration: const InputDecoration(
            labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email))),
          const SizedBox(height: 12),
          TextField(controller: password, obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock))),
          const SizedBox(height: 22),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: login, child: const Text('تسجيل الدخول'))),
          TextButton(onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const RegisterPage())),
            child: const Text('ليس لديك حساب؟ أنشئ حساباً')),
        ]),
      )),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}
class _RegisterPageState extends State<RegisterPage> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  Future<void> createAccount() async {
    final normalizedEmail = email.text.trim().toLowerCase();
    final validEmail = RegExp(r'^[^\\s@]+@[^\\s@]+\\.[^\\s@]+
      message(context, 'أدخل اسماً وبريداً صحيحاً، وتأكد أن كلمة المرور 6 أحرف على الأقل ومتطابقة'); return;
    }
    try {
      await DB.instance.register(name.text, email.text, password.text);
      if (!mounted) return;
      message(context, 'تم إنشاء الحساب، سجل دخولك');
      Navigator.pop(context);
    } on DatabaseException {
      message(context, 'هذا البريد مسجل من قبل');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: ListView(padding: const EdgeInsets.all(22), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
        const SizedBox(height: 12),
        TextField(controller: email, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة المرور')),
        const SizedBox(height: 12),
        TextField(controller: confirm, obscureText: true,
          decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور')),
        const SizedBox(height: 25),
        ElevatedButton(onPressed: createAccount, child: const Text('إنشاء الحساب')),
      ]),
    );
  }
}

class HomePage extends StatefulWidget {
  final Map<String, Object?> user;
  const HomePage({super.key, required this.user});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final visible = gameList.where((g) =>
      g.name.toLowerCase().contains(search.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Gaming Hub'), actions: [
        IconButton(icon: const Icon(Icons.person), onPressed: () =>
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => ProfilePage(user: widget.user)))),
      ]),
      body: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
        Padding(padding: const EdgeInsets.all(16),
          child: Text('أهلاً ${widget.user['username']} 👋',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
        CarouselSlider(
          options: CarouselOptions(height: 175, autoPlay: true, enlargeCenterPage: true),
          items: gameList.take(3).map((game) => ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(fit: StackFit.expand, children: [
              Image.network(game.image, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: purple,
                  child: const Icon(Icons.gamepad, size: 55))),
              Container(alignment: Alignment.bottomLeft, padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87])),
                child: Text(game.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ]),
          )).toList(),
        ),
        const Padding(padding: EdgeInsets.fromLTRB(16, 22, 16, 10),
          child: Text('الألعاب المميزة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(onChanged: (v) => setState(() => search = v),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث عن لعبة'))),
        const SizedBox(height: 10),
        ...visible.map((g) => GameTile(game: g, user: widget.user)),
        Padding(padding: const EdgeInsets.all(16), child: GFCard(
          color: const Color(0xFF1B1B2A),
          title: const GFListTile(title: Text('تقدم اللاعب')),
          content: Column(children: [
            CircularPercentIndicator(radius: 48, lineWidth: 9, percent: .75,
              center: const Text('75%'), progressColor: Colors.greenAccent,
              backgroundColor: Colors.white12, animation: true),
            const SizedBox(height: 15),
            const LinearPercentIndicator(lineHeight: 12, percent: .8,
              progressColor: purple, backgroundColor: Colors.white12,
              animation: true, barRadius: Radius.circular(10)),
            const SizedBox(height: 8),
            const Text('إنجاز المهمة: جمع 100 نقطة - 80%'),
          ]),
        )),
        SizedBox(height: 205, child: Swiper(
          itemCount: gameList.length, autoplay: true,
          pagination: const SwiperPagination(),
          itemBuilder: (context, index) => GameTile(game: gameList[index], user: widget.user),
        )),
      ]),
    );
  }
}

class GameTile extends StatelessWidget {
  final Game game;
  final Map<String, Object?> user;
  const GameTile({super.key, required this.game, required this.user});
  @override
  Widget build(BuildContext context) {
    return Card(color: const Color(0xFF1B1B2A),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: ListTile(contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(borderRadius: BorderRadius.circular(9),
          child: Image.network(game.image, width: 75, height: 75, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(width: 75, child: Icon(Icons.gamepad, size: 40)))),
        title: Text(game.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(game.category),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: purple),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => GameDetailsPage(game: game, user: user))),
      ),
    );
  }
}

class GameDetailsPage extends StatefulWidget {
  final Game game;
  final Map<String, Object?> user;
  const GameDetailsPage({super.key, required this.game, required this.user});
  @override
  State<GameDetailsPage> createState() => _GameDetailsPageState();
}
class _GameDetailsPageState extends State<GameDetailsPage> {
  int myStars = 0;
  double average = 0;
  @override
  void initState() { super.initState(); loadRating(); }

  Future<void> loadRating() async {
    final id = widget.user['id'] as int;
    final mine = await DB.instance.myRate(id, widget.game.id);
    final avg = await DB.instance.average(widget.game.id);
    if (!mounted) return;
    setState(() { myStars = mine; average = avg; });
  }

  Future<void> rate(int stars) async {
    await DB.instance.rate(widget.user['id'] as int, widget.game.id, stars);
    await loadRating();
    if (!mounted) return;
    message(context, 'تم حفظ تقييمك');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(widget.game.name)),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        ClipRRect(borderRadius: BorderRadius.circular(16),
          child: Image.network(widget.game.image, height: 210, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(height: 210, color: purple,
              child: const Icon(Icons.videogame_asset, size: 70)))),
        const SizedBox(height: 18),
        Text(widget.game.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(widget.game.category, style: const TextStyle(color: Colors.white60)),
        const SizedBox(height: 14),
        Text(widget.game.info, style: const TextStyle(fontSize: 16, height: 1.6)),
        const SizedBox(height: 22),
        const Text('قيّم اللعبة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Row(children: List.generate(5, (i) => IconButton(
          onPressed: () => rate(i + 1),
          icon: Icon(Icons.star, color: i < myStars ? Colors.amber : Colors.white30, size: 34)))),
        Text('تقييمك: $myStars من 5'),
        Text('متوسط تقييم المستخدمين: ${average.toStringAsFixed(1)} / 5'),
        const SizedBox(height: 12),
        LinearPercentIndicator(lineHeight: 10, percent: widget.game.progress / 100,
          progressColor: purple, backgroundColor: Colors.white12,
          barRadius: const Radius.circular(8)),
        Text('تقدم اللعبة التجريبي: ${widget.game.progress}%'),
      ]),
    );
  }
}

class ProfilePage extends StatelessWidget {
  final Map<String, Object?> user;
  const ProfilePage({super.key, required this.user});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('حسابي')),
      body: FutureBuilder<int>(
        future: DB.instance.ratingCount(user['id'] as int),
        builder: (context, snapshot) {
          final count = snapshot.data ?? 0;
          return Center(child: Padding(padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 45)),
              const SizedBox(height: 12),
              Text('${user['username']}', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              Text('${user['email']}', style: const TextStyle(color: Colors.white60)),
              const SizedBox(height: 25),
              CircularPercentIndicator(radius: 55, lineWidth: 10,
                percent: (count / gameList.length).clamp(0.0, 1.0).toDouble(),
                center: Text('${((count / gameList.length) * 100).round()}%'),
                progressColor: Colors.greenAccent, animation: true),
              const SizedBox(height: 10),
              Text('قيّمت $count من ${gameList.length} ألعاب'),
              const SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushAndRemoveUntil(context,
                  MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false),
                icon: const Icon(Icons.logout), label: const Text('تسجيل الخروج')),
            ]),
          ));
        },
      ),
    );
  }
}
).hasMatch(normalizedEmail);
    if (name.text.trim().isEmpty || !validEmail ||
        password.text.length < 6 || password.text != confirm.text) {
      message(context, 'تأكد من البيانات، كلمة المرور 6 أحرف على الأقل'); return;
    }
    try {
      await DB.instance.register(name.text, email.text, password.text);
      if (!mounted) return;
      message(context, 'تم إنشاء الحساب، سجل دخولك');
      Navigator.pop(context);
    } on DatabaseException {
      message(context, 'هذا البريد مسجل من قبل');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: ListView(padding: const EdgeInsets.all(22), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
        const SizedBox(height: 12),
        TextField(controller: email, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة المرور')),
        const SizedBox(height: 12),
        TextField(controller: confirm, obscureText: true,
          decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور')),
        const SizedBox(height: 25),
        ElevatedButton(onPressed: createAccount, child: const Text('إنشاء الحساب')),
      ]),
    );
  }
}

class HomePage extends StatefulWidget {
  final Map<String, Object?> user;
  const HomePage({super.key, required this.user});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final visible = gameList.where((g) =>
      g.name.toLowerCase().contains(search.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Gaming Hub'), actions: [
        IconButton(icon: const Icon(Icons.person), onPressed: () =>
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => ProfilePage(user: widget.user)))),
      ]),
      body: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
        Padding(padding: const EdgeInsets.all(16),
          child: Text('أهلاً ${widget.user['username']} 👋',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
        CarouselSlider(
          options: CarouselOptions(height: 175, autoPlay: true, enlargeCenterPage: true),
          items: gameList.take(3).map((game) => ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(fit: StackFit.expand, children: [
              Image.network(game.image, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: purple,
                  child: const Icon(Icons.gamepad, size: 55))),
              Container(alignment: Alignment.bottomLeft, padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87])),
                child: Text(game.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ]),
          )).toList(),
        ),
        const Padding(padding: EdgeInsets.fromLTRB(16, 22, 16, 10),
          child: Text('الألعاب المميزة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(onChanged: (v) => setState(() => search = v),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث عن لعبة'))),
        const SizedBox(height: 10),
        ...visible.map((g) => GameTile(game: g, user: widget.user)),
        Padding(padding: const EdgeInsets.all(16), child: GFCard(
          color: const Color(0xFF1B1B2A),
          title: const GFListTile(title: Text('تقدم اللاعب')),
          content: Column(children: [
            CircularPercentIndicator(radius: 48, lineWidth: 9, percent: .75,
              center: const Text('75%'), progressColor: Colors.greenAccent,
              backgroundColor: Colors.white12, animation: true),
            const SizedBox(height: 15),
            const LinearPercentIndicator(lineHeight: 12, percent: .8,
              progressColor: purple, backgroundColor: Colors.white12,
              animation: true, barRadius: Radius.circular(10)),
            const SizedBox(height: 8),
            const Text('إنجاز المهمة: جمع 100 نقطة - 80%'),
          ]),
        )),
        SizedBox(height: 205, child: Swiper(
          itemCount: gameList.length, autoplay: true,
          pagination: const SwiperPagination(),
          itemBuilder: (context, index) => GameTile(game: gameList[index], user: widget.user),
        )),
      ]),
    );
  }
}

class GameTile extends StatelessWidget {
  final Game game;
  final Map<String, Object?> user;
  const GameTile({super.key, required this.game, required this.user});
  @override
  Widget build(BuildContext context) {
    return Card(color: const Color(0xFF1B1B2A),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: ListTile(contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(borderRadius: BorderRadius.circular(9),
          child: Image.network(game.image, width: 75, height: 75, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(width: 75, child: Icon(Icons.gamepad, size: 40)))),
        title: Text(game.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(game.category),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: purple),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => GameDetailsPage(game: game, user: user))),
      ),
    );
  }
}

class GameDetailsPage extends StatefulWidget {
  final Game game;
  final Map<String, Object?> user;
  const GameDetailsPage({super.key, required this.game, required this.user});
  @override
  State<GameDetailsPage> createState() => _GameDetailsPageState();
}
class _GameDetailsPageState extends State<GameDetailsPage> {
  int myStars = 0;
  double average = 0;
  @override
  void initState() { super.initState(); loadRating(); }

  Future<void> loadRating() async {
    final id = widget.user['id'] as int;
    final mine = await DB.instance.myRate(id, widget.game.id);
    final avg = await DB.instance.average(widget.game.id);
    if (!mounted) return;
    setState(() { myStars = mine; average = avg; });
  }

  Future<void> rate(int stars) async {
    await DB.instance.rate(widget.user['id'] as int, widget.game.id, stars);
    await loadRating();
    if (!mounted) return;
    message(context, 'تم حفظ تقييمك');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(widget.game.name)),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        ClipRRect(borderRadius: BorderRadius.circular(16),
          child: Image.network(widget.game.image, height: 210, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(height: 210, color: purple,
              child: const Icon(Icons.videogame_asset, size: 70)))),
        const SizedBox(height: 18),
        Text(widget.game.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(widget.game.category, style: const TextStyle(color: Colors.white60)),
        const SizedBox(height: 14),
        Text(widget.game.info, style: const TextStyle(fontSize: 16, height: 1.6)),
        const SizedBox(height: 22),
        const Text('قيّم اللعبة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Row(children: List.generate(5, (i) => IconButton(
          onPressed: () => rate(i + 1),
          icon: Icon(Icons.star, color: i < myStars ? Colors.amber : Colors.white30, size: 34)))),
        Text('تقييمك: $myStars من 5'),
        Text('متوسط تقييم المستخدمين: ${average.toStringAsFixed(1)} / 5'),
        const SizedBox(height: 12),
        LinearPercentIndicator(lineHeight: 10, percent: widget.game.progress / 100,
          progressColor: purple, backgroundColor: Colors.white12,
          barRadius: const Radius.circular(8)),
        Text('تقدم اللعبة التجريبي: ${widget.game.progress}%'),
      ]),
    );
  }
}

class ProfilePage extends StatelessWidget {
  final Map<String, Object?> user;
  const ProfilePage({super.key, required this.user});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('حسابي')),
      body: FutureBuilder<int>(
        future: DB.instance.ratingCount(user['id'] as int),
        builder: (context, snapshot) {
          final count = snapshot.data ?? 0;
          return Center(child: Padding(padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 45)),
              const SizedBox(height: 12),
              Text('${user['username']}', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              Text('${user['email']}', style: const TextStyle(color: Colors.white60)),
              const SizedBox(height: 25),
              CircularPercentIndicator(radius: 55, lineWidth: 10,
                percent: (count / gameList.length).clamp(0.0, 1.0).toDouble(),
                center: Text('${((count / gameList.length) * 100).round()}%'),
                progressColor: Colors.greenAccent, animation: true),
              const SizedBox(height: 10),
              Text('قيّمت $count من ${gameList.length} ألعاب'),
              const SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushAndRemoveUntil(context,
                  MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false),
                icon: const Icon(Icons.logout), label: const Text('تسجيل الخروج')),
            ]),
          ));
        },
      ),
    );
  }
}
