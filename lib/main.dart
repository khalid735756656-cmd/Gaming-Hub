// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:card_swiper/card_swiper.dart';

const purple = Color(0xFF8B5CF6);
const apiKey = String.fromEnvironment('RAWG_API_KEY');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const GamingHub());
}

class GamingHub extends StatelessWidget {
  const GamingHub({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gaming Hub',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF10101A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
        ),
      ),
      home: const LoginPage(),
    );
  }
}

// بيانات اللعبة القادمة من RAWG
class Game {
  final int id;
  final String name;
  final String image;
  final String released;
  final double rating;
  final String description;

  const Game({
    required this.id,
    required this.name,
    required this.image,
    required this.released,
    required this.rating,
    this.description = '',
  });

  factory Game.fromJson(Map<String, dynamic> data) {
    return Game(
      id: data['id'] ?? 0,
      name: data['name'] ?? '',
      image: data['background_image'] ?? '',
      released: data['released'] ?? 'غير معروف',
      rating: (data['rating'] ?? 0).toDouble(),
    );
  }
}

// Local fallback keeps the original game cards and images visible without a RAWG key.
const fallbackGames = <Game>[
  Game(id: 900001, name: 'God of War Ragnarök',
      image: 'https://images.unsplash.com/photo-1511512578047-dfb367046420?w=900',
      released: '2022', rating: 4.8,
      description: 'مغامرة وقتال في عالم الأساطير، واستكشاف عوالم ومهام مختلفة.'),
  Game(id: 900002, name: 'Call of Duty',
      image: 'https://images.unsplash.com/photo-1542751371-adc38448a05e?w=900',
      released: '2023', rating: 4.5,
      description: 'لعبة تصويب ومنافسة جماعية تعتمد على التخطيط والعمل مع الفريق.'),
  Game(id: 900003, name: 'Minecraft',
      image: 'https://images.unsplash.com/photo-1603481546238-487240415921?w=900',
      released: '2011', rating: 4.7,
      description: 'ابنِ عالمك الخاص واجمع الموارد واستكشف أماكن جديدة.'),
  Game(id: 900004, name: 'Fortnite',
      image: 'https://images.unsplash.com/photo-1493711662062-fa541adb21fc?w=900',
      released: '2017', rating: 4.4,
      description: 'لعبة مغامرات ومنافسة جماعية في عالم متجدد.'),
];

// جلب الألعاب والبحث عنها من RAWG
class GameService {
  Future<List<Game>> getGames({String search = ''}) async {
    // Keep the interface populated if the RAWG key is missing or the network fails.
    if (apiKey.isEmpty) return _fallbackGames(search);

    try {
      final params = {
        'key': apiKey,
        'page_size': '20',
        'ordering': '-added',
      };
      if (search.trim().isNotEmpty) params['search'] = search.trim();

      final url = Uri.https('api.rawg.io', '/api/games', params);
      final response = await http.get(url).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return _fallbackGames(search);

      final data = jsonDecode(response.body);
      final List list = data['results'] ?? [];
      final games = list.map((item) => Game.fromJson(item)).toList();
      return games.isEmpty ? _fallbackGames(search) : games;
    } catch (_) {
      return _fallbackGames(search);
    }
  }

  List<Game> _fallbackGames(String search) {
    final term = search.trim().toLowerCase();
    if (term.isEmpty) return fallbackGames;
    return fallbackGames.where((game) =>
        game.name.toLowerCase().contains(term)).toList();
  }

  Future<String> getDescription(int id) async {
    if (apiKey.isEmpty) {
      for (final game in fallbackGames) {
        if (game.id == id) return game.description;
      }
      return '';
    }
    try {
      final url = Uri.https('api.rawg.io', '/api/games/$id', {'key': apiKey});
      final response = await http.get(url).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return '';
      return jsonDecode(response.body)['description_raw'] ?? '';
    } catch (_) {
      return '';
    }
  }
}

// صورة موحدة للألعاب مع معالجة الرابط الفارغ وفشل التحميل.
class GamePoster extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double height;
  final BoxFit fit;

  const GamePoster({
    super.key,
    required this.imageUrl,
    this.width,
    this.height = 140,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl.trim();
    if (url.isEmpty) return _placeholder();
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          width: width,
          height: height,
          color: const Color(0xFF252538),
          alignment: Alignment.center,
          child: const CircularProgressIndicator(strokeWidth: 2),
        );
      },
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF252538),
      alignment: Alignment.center,
      child: const Icon(Icons.sports_esports, size: 42, color: Colors.white54),
    );
  }
}

// إدارة تقييمات المستخدمين في Firestore
class RatingService {
  final db = FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchGame(int gameId) {
    return db.collection('ratings')
        .where('gameId', isEqualTo: gameId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMine(String uid) {
    return db.collection('ratings')
        .where('userId', isEqualTo: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Future<int> myRating(int gameId, String uid) async {
    final doc = await db.collection('ratings').doc('${gameId}_$uid').get();
    return doc.data()?['stars'] ?? 0;
  }

  Future<void> save(Game game, String uid, int stars) async {
    await db.collection('ratings').doc('${game.id}_$uid').set({
      'gameId': game.id,
      'gameName': game.name,
      'image': game.image,
      'userId': uid,
      'stars': stars,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text)),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      showMessage(context, 'اكتب البريد وكلمة المرور');
      return;
    }
    setState(() => loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const HomePage()));
    } catch (_) {
      showMessage(context, 'تأكد من البريد وكلمة المرور');
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.sports_esports, size: 75, color: purple),
              const SizedBox(height: 12),
              const Text('Gaming Hub',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const Text('اكتشف الألعاب وشارك تقييمك'),
              const SizedBox(height: 30),
              TextField(controller: email,
                  decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
              const SizedBox(height: 12),
              TextField(controller: password, obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة المرور')),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  child: Text(loading ? 'انتظر...' : 'تسجيل الدخول'),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RegisterPage())),
                child: const Text('إنشاء حساب جديد'),
              ),
            ],
          ),
        ),
      ),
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
  bool loading = false;

  Future<void> register() async {
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      showMessage(context, 'أكمل البيانات وكلمة المرور 6 أحرف على الأقل');
      return;
    }
    setState(() => loading = true);
    try {
      final result = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      await FirebaseFirestore.instance.collection('users')
          .doc(result.user!.uid).set({
        'name': name.text.trim(),
        'email': email.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const HomePage()),
          (route) => false);
    } catch (_) {
      showMessage(context, 'تعذر إنشاء الحساب. تأكد من البيانات والبريد.');
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          TextField(controller: name,
              decoration: const InputDecoration(labelText: 'اسم المستخدم')),
          const SizedBox(height: 12),
          TextField(controller: email,
              decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
          const SizedBox(height: 12),
          TextField(controller: password, obscureText: true,
              decoration: const InputDecoration(labelText: 'كلمة المرور')),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: loading ? null : register,
            child: Text(loading ? 'انتظر...' : 'إنشاء الحساب'),
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final api = GameService();
  final search = TextEditingController();
  String query = '';
  Timer? searchTimer;
  late Future<List<Game>> featuredGames;
  late Future<List<Game>> searchResults;

  @override
  void initState() {
    super.initState();
    featuredGames = api.getGames();
    searchResults = featuredGames;
  }

  void searchGames(String value) {
    searchTimer?.cancel();
    searchTimer = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        query = value;
        searchResults = api.getGames(search: query);
      });
    });
  }

  @override
  void dispose() {
    searchTimer?.cancel();
    search.dispose();
    super.dispose();
  }

  Widget gameCard(Game game) {
    return Card(
      color: const Color(0xFF1B1B2A),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GamePoster(
            imageUrl: game.image,
            height: 150,
            width: double.infinity,
          ),
          ListTile(
            title: Text(game.name, maxLines: 1,
                overflow: TextOverflow.ellipsis),
            subtitle: Text('تاريخ الإصدار: ${game.released}'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: RatingService().watchGame(game.id),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Text('لا توجد تقييمات من المستخدمين بعد');
                }
                double total = 0;
                for (final doc in docs) {
                  total += (doc.data()['stars'] as num).toDouble();
                }
                return Text('متوسط المستخدمين: ${(total / docs.length).toStringAsFixed(1)} / 5');
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => GamePage(game: game))),
                child: const Text('التفاصيل والتقييم'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget gameResults() {
    return FutureBuilder<List<Game>>(
      future: searchResults,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(25),
            child: CircularProgressIndicator(),
          ));
        }
        if (snapshot.hasError) {
          return Padding(padding: const EdgeInsets.all(18),
              child: Text(snapshot.error.toString()));
        }
        final games = snapshot.data ?? [];
        if (games.isEmpty) return const Text('لا توجد ألعاب');
        return Column(children: games.map(gameCard).toList());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gaming Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfilePage())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final navigator = Navigator.of(context);
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;
              navigator.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('أهلاً بك في عالم الألعاب',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ),
          FutureBuilder<List<Game>>(
            future: featuredGames,
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const SizedBox(height: 10);
              }
              return CarouselSlider(
                options: CarouselOptions(
                    height: 175, autoPlay: true, enlargeCenterPage: true),
                items: snapshot.data!.take(5).map((game) => GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => GamePage(game: game))),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(fit: StackFit.expand, children: [
                      GamePoster(
                        imageUrl: game.image,
                        height: 175,
                        width: double.infinity,
                      ),
                      Container(
                        alignment: Alignment.bottomLeft,
                        padding: const EdgeInsets.all(12),
                        color: Colors.black38,
                        child: Text(game.name,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ]),
                  ),
                )).toList(),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: search,
              onChanged: searchGames,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'ابحث عن لعبة...',
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('الألعاب والاقتراحات',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          gameResults(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              color: const Color(0xFF1B1B2A),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('تقدم اللاعب',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 14),
                    CircularPercentIndicator(
                      radius: 48,
                      lineWidth: 9,
                      percent: .75,
                      center: const Text('75%'),
                      progressColor: Colors.greenAccent,
                      backgroundColor: Colors.white12,
                      animation: true,
                    ),
                    const SizedBox(height: 15),
                    LinearPercentIndicator(
                      lineHeight: 12,
                      percent: .8,
                      progressColor: purple,
                      backgroundColor: Colors.white12,
                      animation: true,
                      barRadius: const Radius.circular(10),
                    ),
                    const SizedBox(height: 8),
                    const Text('إنجاز المهمة: جمع 100 نقطة - 80%'),
                  ],
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('اكتشف ألعاباً أخرى',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          SizedBox(
            height: 195,
            child: FutureBuilder<List<Game>>(
              future: featuredGames,
              builder: (context, snapshot) {
                final games = snapshot.data ?? [];
                if (games.isEmpty) return const SizedBox();
                return Swiper(
                  itemCount: games.length,
                  autoplay: true,
                  pagination: const SwiperPagination(),
                  itemBuilder: (context, index) => gameCard(games[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class GamePage extends StatefulWidget {
  final Game game;
  const GamePage({super.key, required this.game});
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final ratings = RatingService();
  int myStars = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadRating();
  }

  Future<void> loadRating() async {
    final user = FirebaseAuth.instance.currentUser!;
    final value = await ratings.myRating(widget.game.id, user.uid);
    if (!mounted) return;
    setState(() {
      myStars = value;
      loading = false;
    });
  }

  Future<void> saveRating(int stars) async {
    final user = FirebaseAuth.instance.currentUser!;
    await ratings.save(widget.game, user.uid, stars);
    if (!mounted) return;
    setState(() => myStars = stars);
    showMessage(context, 'تم حفظ تقييمك');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.game.name)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: GamePoster(
              imageUrl: widget.game.image,
              height: 210,
              width: double.infinity,
            ),
          ),
          const SizedBox(height: 16),
          Text(widget.game.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          Text('تاريخ الإصدار: ${widget.game.released}'),
          const SizedBox(height: 14),
          FutureBuilder<String>(
            future: GameService().getDescription(widget.game.id),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const LinearProgressIndicator();
              return Text(snapshot.data!, style: const TextStyle(height: 1.5));
            },
          ),
          const SizedBox(height: 22),
          const Text('قيّم اللعبة',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          if (loading) const LinearProgressIndicator(),
          Row(
            children: List.generate(5, (index) => IconButton(
              onPressed: () => saveRating(index + 1),
              icon: Icon(Icons.star, size: 34,
                  color: index < myStars ? Colors.amber : Colors.white30),
            )),
          ),
          Text('تقييمك: $myStars من 5'),
          const SizedBox(height: 18),
          const Text('تقييمات المستخدمين',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: ratings.watchGame(widget.game.id),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Text('جارٍ تحميل التقييمات');
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Text('لا توجد تقييمات بعد');
              double total = 0;
              for (final doc in docs) {
                total += (doc.data()['stars'] as num).toDouble();
              }
              final average = total / docs.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${average.toStringAsFixed(1)} / 5 من ${docs.length} مستخدم'),
                  const SizedBox(height: 8),
                  LinearPercentIndicator(
                    lineHeight: 10,
                    percent: average / 5,
                    progressColor: purple,
                    backgroundColor: Colors.white12,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final ratings = RatingService();

    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users')
            .doc(user.uid).snapshots(),
        builder: (context, userSnapshot) {
          final name = userSnapshot.data?.data()?['name'] ?? user.email ?? '';
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: ratings.watchMine(user.uid),
            builder: (context, snapshot) {
              final docs = snapshot.data?.docs ?? [];
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const CircleAvatar(radius: 42,
                      child: Icon(Icons.person, size: 45)),
                  const SizedBox(height: 12),
                  Center(child: Text(name,
                      style: const TextStyle(fontSize: 22,
                          fontWeight: FontWeight.bold))),
                  Center(child: Text(user.email ?? '')),
                  const SizedBox(height: 20),
                  CircularPercentIndicator(
                    radius: 48,
                    lineWidth: 9,
                    percent: (docs.length / 20).clamp(0.0, 1.0).toDouble(),
                    center: Text('${docs.length}'),
                    progressColor: Colors.greenAccent,
                    animation: true,
                  ),
                  const Center(child: Text('عدد الألعاب التي قيّمتها')),
                  const SizedBox(height: 20),
                  const Text('تقييماتي',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  if (docs.isEmpty) const Text('لم تقيّم أي لعبة بعد'),
                  ...docs.map((doc) {
                    final data = doc.data();
                    return Card(
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: GamePoster(
                            imageUrl: (data['image'] ?? '').toString(),
                            width: 64,
                            height: 64,
                          ),
                        ),
                        title: Text(
                          (data['gameName'] ?? 'لعبة بدون اسم').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Row(
                          children: [
                            const Text('تقييمك: '),
                            ...List.generate(5, (index) => Icon(
                              Icons.star,
                              size: 15,
                              color: index < ((data['stars'] ?? 0) as num).toInt()
                                  ? Colors.amber
                                  : Colors.white24,
                            )),
                            const SizedBox(width: 5),
                            Text('${data['stars'] ?? 0}/5'),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
