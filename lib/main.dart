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
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

const navy = Color(0xFF050D20), panel = Color(0xFF0B1933), blue = Color(0xFF078BFF), cyan = Color(0xFF19D5FF), gold = Color(0xFFFFC629);
const apiKey = String.fromEnvironment('RAWG_API_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const GamingHub());
}
class GamingHub extends StatelessWidget {
  const GamingHub({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'Gaming Hub', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: navy,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark),
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white, elevation: 0),
      cardTheme: CardThemeData(color: panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))),
    home: const AuthGate(),
  );
}
void msg(BuildContext c, String s) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s)));

class Game {
  final int id, ratingCount;
  final String name, image, released, description, esrb;
  final double rating;
  final List<String> genres, platforms;
  const Game({required this.id, required this.name, required this.image, required this.released, required this.rating, this.ratingCount=0, this.description='', this.esrb='', this.genres=const [], this.platforms=const []});
  factory Game.fromJson(Map<String,dynamic> d) => Game(
    id: (d['id'] as num?)?.toInt() ?? 0, name: (d['name'] ?? 'لعبة').toString(),
    image: (d['background_image'] ?? d['image'] ?? d['background_image_additional'] ?? '').toString(),
    released: (d['released'] ?? 'غير محدد').toString(), rating: (d['rating'] as num?)?.toDouble() ?? 0,
    ratingCount: (d['ratings_count'] as num?)?.toInt() ?? 0, description: (d['description_raw'] ?? '').toString(),
    esrb: (d['esrb_rating'] is Map ? d['esrb_rating']['name'] : '').toString(),
    genres: ((d['genres'] as List?) ?? []).map((e)=>(e is Map ? e['name'] : e).toString()).toList(),
    platforms: ((d['platforms'] as List?) ?? []).map((e)=> e is Map && e['platform'] is Map ? (e['platform']['name'] ?? '').toString() : '').where((e)=>e.isNotEmpty).toList(),
  );
  factory Game.fromMap(Map<String,dynamic> d) => Game(
    id:(d['id'] as num?)?.toInt()??0, name:(d['name']??'').toString(), image:(d['image']??'').toString(),
    released:(d['released']??'').toString(), rating:(d['rating'] as num?)?.toDouble()??0,
    ratingCount:(d['ratingCount'] as num?)?.toInt()??0, description:(d['description']??'').toString(),
    esrb:(d['esrb']??'').toString(), genres:(d['genres'] as List? ?? []).map((e)=>e.toString()).toList(),
    platforms:(d['platforms'] as List? ?? []).map((e)=>e.toString()).toList());
  Map<String,dynamic> toMap()=>{'id':id,'name':name,'image':image,'released':released,'rating':rating,'ratingCount':ratingCount,'description':description,'esrb':esrb,'genres':genres,'platforms':platforms};
  Game withDetails(Game g)=>Game(id:id,name:name,image:image.isEmpty?g.image:image,released:released,rating:rating,ratingCount:ratingCount,description:g.description,esrb:g.esrb,genres:g.genres,platforms:g.platforms);
}
class GameApi {
  Future<List<Game>> games({String search=''}) async {
    if(apiKey.isEmpty) throw Exception('مفتاح RAWG غير مضبوط. أضف RAWG_API_KEY عند التشغيل.');
    final prefs=await SharedPreferences.getInstance(), key='rawg_'+search.toLowerCase();
    try {
      final q={'key':apiKey,'page_size':'40','ordering':'-added'};
      if(search.trim().isNotEmpty) q['search']=search.trim();
      final r=await http.get(Uri.https('api.rawg.io','/api/games',q)).timeout(const Duration(seconds:20));
      if(r.statusCode!=200) throw Exception('تعذر تحميل الألعاب: '+r.statusCode.toString());
      final list=(jsonDecode(r.body)['results'] as List? ?? []).whereType<Map<String,dynamic>>().map(Game.fromJson).toList();
      await Future.wait(list.where((g)=>g.image.isEmpty).take(8).map((g) async {
        final image=await screenshot(g.id); final i=list.indexWhere((x)=>x.id==g.id);
        if(image.isNotEmpty && i>=0) list[i]=Game(id:g.id,name:g.name,image:image,released:g.released,rating:g.rating,ratingCount:g.ratingCount,genres:g.genres,platforms:g.platforms);
      }));
      await prefs.setString(key,jsonEncode(list.map((g)=>g.toMap()).toList())); return list;
    } catch(e) {
      final cached=prefs.getString(key);
      if(cached!=null) return (jsonDecode(cached) as List).map((e)=>Game.fromMap(Map<String,dynamic>.from(e))).toList();
      rethrow;
    }
  }
  Future<String> screenshot(int id) async {
    try { final r=await http.get(Uri.https('api.rawg.io','/api/games/'+id.toString()+'/screenshots',{'key':apiKey,'page_size':'1'})).timeout(const Duration(seconds:12));
      if(r.statusCode!=200)return ''; final a=(jsonDecode(r.body)['results'] as List? ?? []); return a.isEmpty?'':(a.first['image']??'').toString();
    } catch(_){return '';}
  }
  Future<Game> details(Game g) async {
    try { final r=await http.get(Uri.https('api.rawg.io','/api/games/'+g.id.toString(),{'key':apiKey})).timeout(const Duration(seconds:15));
      if(r.statusCode!=200)return g; return g.withDetails(Game.fromJson(jsonDecode(r.body) as Map<String,dynamic>));
    } catch(_){return g;}
  }
  Future<List<Game>> similar(int id) async {
    try { final r=await http.get(Uri.https('api.rawg.io','/api/games/'+id.toString()+'/suggested',{'key':apiKey,'page_size':'8'})).timeout(const Duration(seconds:15));
      if(r.statusCode!=200)return []; return ((jsonDecode(r.body)['results'] as List?)??[]).whereType<Map<String,dynamic>>().map(Game.fromJson).toList();
    } catch(_){return [];}
  }
}
class Store {
  static final auth=FirebaseAuth.instance, db=FirebaseFirestore.instance;
  static CollectionReference<Map<String,dynamic>> ratings()=>db.collection('ratings');
  static CollectionReference<Map<String,dynamic>> favorites(String u)=>db.collection('users').doc(u).collection('favorites');
  static CollectionReference<Map<String,dynamic>> history(String u)=>db.collection('users').doc(u).collection('history');
  static Future<int> myRating(String u,int id) async => (await ratings().doc(id.toString()+'_'+u).get()).data()?['stars'] as int? ?? 0;
  static Future<void> rate(Game g,String u,int s)=>ratings().doc(g.id.toString()+'_'+u).set({'gameId':g.id,'gameName':g.name,'image':g.image,'userId':u,'stars':s,'updatedAt':FieldValue.serverTimestamp()});
  static Stream<QuerySnapshot<Map<String,dynamic>>> gameRatings(int id)=>ratings().where('gameId',isEqualTo:id).snapshots();
  static Stream<QuerySnapshot<Map<String,dynamic>>> mine(String u)=>ratings().where('userId',isEqualTo:u).snapshots();
  static Future<void> favorite(Game g,String u,bool add) async {final r=favorites(u).doc(g.id.toString()); if(add){await r.set({...g.toMap(),'savedAt':FieldValue.serverTimestamp()});}else{await r.delete();}}
  static Future<void> viewed(Game g,String u)=>history(u).doc(g.id.toString()).set({...g.toMap(),'viewedAt':FieldValue.serverTimestamp()});
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override Widget build(BuildContext c)=>StreamBuilder<User?>(stream:Store.auth.authStateChanges(),builder:(c,s){
    if(s.connectionState==ConnectionState.waiting)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    return s.data==null?const LoginPage():const MainShell();
  });
}
class LoginPage extends StatefulWidget {const LoginPage({super.key}); @override State<LoginPage> createState()=>_LoginPageState();}
class _LoginPageState extends State<LoginPage>{
  final email=TextEditingController(),pass=TextEditingController(); bool busy=false;
  Future<void> login() async {if(email.text.trim().isEmpty||pass.text.isEmpty){msg(context,'أدخل البريد وكلمة المرور');return;}setState(()=>busy=true);
    try{await Store.auth.signInWithEmailAndPassword(email:email.text.trim(),password:pass.text);}
    on FirebaseAuthException catch(e){msg(context,'تعذر تسجيل الدخول: '+(e.message??e.code));}catch(_){msg(context,'تحقق من اتصال الإنترنت');}
    if(mounted)setState(()=>busy=false);
  }
  @override void dispose(){email.dispose();pass.dispose();super.dispose();}
  @override Widget build(BuildContext c)=>Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    const Icon(Icons.sports_esports,size:82,color:cyan),const Text('Gaming Hub',style:TextStyle(fontSize:32,fontWeight:FontWeight.w900)),const Text('عالم الألعاب بين يديك'),
    const SizedBox(height:28),TextField(controller:email,decoration:const InputDecoration(labelText:'البريد الإلكتروني',prefixIcon:Icon(Icons.email))),
    const SizedBox(height:12),TextField(controller:pass,obscureText:true,decoration:const InputDecoration(labelText:'كلمة المرور',prefixIcon:Icon(Icons.lock))),
    const SizedBox(height:20),SizedBox(width:double.infinity,child:FilledButton(onPressed:busy?null:login,child:Text(busy?'جارٍ الدخول...':'تسجيل الدخول'))),
    TextButton(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const RegisterPage())),child:const Text('إنشاء حساب جديد')),
  ]))));
}
class RegisterPage extends StatefulWidget {const RegisterPage({super.key});@override State<RegisterPage> createState()=>_RegisterPageState();}
class _RegisterPageState extends State<RegisterPage>{
  final name=TextEditingController(),email=TextEditingController(),pass=TextEditingController(),confirm=TextEditingController();bool busy=false;
  bool get valid=>pass.text.length>=8&&RegExp(r'[A-Z]').hasMatch(pass.text)&&RegExp(r'[a-z]').hasMatch(pass.text)&&RegExp(r'[0-9]').hasMatch(pass.text)&&RegExp(r'^[A-Za-z0-9]+$').hasMatch(pass.text);
  Future<void> register() async {
    if(name.text.trim().isEmpty||!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.text.trim())){msg(context,'أدخل الاسم وبريداً صحيحاً');return;}
    if(!valid){msg(context,'كلمة المرور: 8 أحرف، كبير وصغير ورقم، دون رموز');return;}
    if(pass.text!=confirm.text){msg(context,'كلمتا المرور غير متطابقتين');return;}
    setState(()=>busy=true);
    try{final u=await Store.auth.createUserWithEmailAndPassword(email:email.text.trim(),password:pass.text);
      await Store.db.collection('users').doc(u.user!.uid).set({'name':name.text.trim(),'email':email.text.trim(),'createdAt':FieldValue.serverTimestamp()});
    }on FirebaseAuthException catch(e){msg(context,'تعذر إنشاء الحساب: '+(e.message??e.code));}catch(_){msg(context,'تعذر إنشاء الحساب، تحقق من الإنترنت');}
    if(mounted)setState(()=>busy=false);
  }
  @override void dispose(){name.dispose();email.dispose();pass.dispose();confirm.dispose();super.dispose();}
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('إنشاء حساب')),body:ListView(padding:const EdgeInsets.all(22),children:[
    TextField(controller:name,decoration:const InputDecoration(labelText:'اسم المستخدم')),const SizedBox(height:12),
    TextField(controller:email,decoration:const InputDecoration(labelText:'البريد الإلكتروني')),const SizedBox(height:12),
    TextField(controller:pass,obscureText:true,onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'كلمة المرور')),
    const Text('8 أحرف على الأقل، حرف كبير وصغير ورقم، دون رموز أو مسافات',style:TextStyle(color:Colors.white60,fontSize:12)),
    const SizedBox(height:12),TextField(controller:confirm,obscureText:true,decoration:const InputDecoration(labelText:'تأكيد كلمة المرور')),
    const SizedBox(height:20),FilledButton(onPressed:busy?null:register,child:Text(busy?'جارٍ إنشاء الحساب...':'إنشاء الحساب')),
  ]));
}
class MainShell extends StatefulWidget {const MainShell({super.key});@override State<MainShell> createState()=>_MainShellState();}
class _MainShellState extends State<MainShell>{int index=0;@override Widget build(BuildContext c)=>Scaffold(
  body:IndexedStack(index:index,children:const [HomePage(),FavoritesPage(),ProfilePage()]),
  bottomNavigationBar:NavigationBar(selectedIndex:index,onDestinationSelected:(v)=>setState(()=>index=v),backgroundColor:panel,indicatorColor:blue.withOpacity(.25),destinations:const [
    NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home,color:cyan),label:'الرئيسية'),
    NavigationDestination(icon:Icon(Icons.favorite_border),selectedIcon:Icon(Icons.favorite,color:cyan),label:'المفضلة'),
    NavigationDestination(icon:Icon(Icons.person_outline),selectedIcon:Icon(Icons.person,color:cyan),label:'حسابي'),
  ]));}
class GameFilters{final String genre,platform,year;final double rating;const GameFilters({this.genre='الكل',this.platform='الكل',this.year='الكل',this.rating=0});bool get active=>genre!='الكل'||platform!='الكل'||year!='الكل'||rating>0;}
class HomePage extends StatefulWidget{const HomePage({super.key});@override State<HomePage> createState()=>_HomePageState();}
class _HomePageState extends State<HomePage>{
  final search=TextEditingController();Timer? timer;String query='';late Future<List<Game>> future;List<Game> games=[];GameFilters filters=const GameFilters();
  @override void initState(){super.initState();future=load();}
  Future<List<Game>> load()async{final x=await GameApi().games(search:query);if(mounted)setState(()=>games=x);return x;}
  void changed(String v){timer?.cancel();timer=Timer(const Duration(milliseconds:400),(){query=v;setState(()=>future=load());});}
  List<Game> get shown=>games.where((g)=>(filters.genre=='الكل'||g.genres.contains(filters.genre))&&(filters.platform=='الكل'||g.platforms.contains(filters.platform))&&(filters.year=='الكل'||(g.released.length>=4&&g.released.substring(0,4)==filters.year))&&g.rating>=filters.rating).toList();
  Future<void> filter()async{final f=await showModalBottomSheet<GameFilters>(context:context,backgroundColor:panel,isScrollControlled:true,builder:(_)=>FilterSheet(games:games,initial:filters));if(f!=null)setState(()=>filters=f);}
  @override void dispose(){timer?.cancel();search.dispose();super.dispose();}
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Gaming Hub',style:TextStyle(fontWeight:FontWeight.w900)),actions:[IconButton(onPressed:()=>Store.auth.signOut(),icon:const Icon(Icons.logout))]),
    body:FutureBuilder<List<Game>>(future:future,builder:(c,s){
      if(s.connectionState==ConnectionState.waiting&&games.isEmpty)return const Center(child:CircularProgressIndicator(color:cyan));
      if(s.hasError&&games.isEmpty)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(s.error.toString()),FilledButton(onPressed:()=>setState(()=>future=load()),child:const Text('إعادة المحاولة'))]));
      return RefreshIndicator(onRefresh:()async{setState(()=>future=load());await future;},child:ListView(padding:const EdgeInsets.only(bottom:20),children:[
        const Padding(padding:EdgeInsets.all(18),child:Text('أهلاً بك في عالم الألعاب',style:TextStyle(fontSize:24,fontWeight:FontWeight.w900))),
        if(games.isNotEmpty)CarouselSlider(options:CarouselOptions(height:195,autoPlay:true,enlargeCenterPage:true),items:games.take(5).map((g)=>GestureDetector(onTap:()=>openGame(c,g),child:ClipRRect(borderRadius:BorderRadius.circular(20),child:Stack(fit:StackFit.expand,children:[Poster(url:g.image),Container(alignment:Alignment.bottomLeft,padding:const EdgeInsets.all(14),decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Colors.black87])),child:Text(g.name,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)))])))).toList()),
        Padding(padding:const EdgeInsets.all(16),child:Row(children:[Expanded(child:TextField(controller:search,onChanged:changed,decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'ابحث عن لعبة...'))),const SizedBox(width:8),IconButton.filledTonal(onPressed:filter,icon:const Icon(Icons.tune))])),
        Padding(padding:const EdgeInsets.symmetric(horizontal:18,vertical:8),child:Row(children:[const Expanded(child:Text('الألعاب والاقتراحات',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold))),if(filters.active)TextButton(onPressed:()=>setState(()=>filters=const GameFilters()),child:const Text('مسح'))])),
        if(shown.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('لا توجد نتائج مطابقة')),
        ...shown.map((g)=>GameCard(game:g)),
        if(games.isNotEmpty) ...[
          const Padding(padding:EdgeInsets.all(16),child:Text('الأعلى تقييماً',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
          SizedBox(height:205,child:Swiper(itemCount:games.length<8?games.length:8,viewportFraction:.82,autoplay:true,itemBuilder:(_,i){final list=games.toList()..sort((a,b)=>b.rating.compareTo(a.rating));return GameCard(game:list[i]);})),
          const Padding(padding:EdgeInsets.all(16),child:Text('الأكثر شعبية',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
          SizedBox(height:205,child:Swiper(itemCount:games.length<8?games.length:8,viewportFraction:.82,autoplay:true,itemBuilder:(_,i)=>GameCard(game:games[i]))),
        ],
      ]));
    }));
}
class FilterSheet extends StatefulWidget{final List<Game> games;final GameFilters initial;const FilterSheet({super.key,required this.games,required this.initial});@override State<FilterSheet> createState()=>_FilterSheetState();}
class _FilterSheetState extends State<FilterSheet>{late String genre=widget.initial.genre,platform=widget.initial.platform,year=widget.initial.year;late double rating=widget.initial.rating;
  @override Widget build(BuildContext c){final gs=widget.games.expand((g)=>g.genres).toSet().toList()..sort();final ps=widget.games.expand((g)=>g.platforms).toSet().toList()..sort();final ys=widget.games.map((g)=>g.released.length>=4?g.released.substring(0,4):'').where((x)=>x.isNotEmpty).toSet().toList()..sort((a,b)=>b.compareTo(a));
    Widget drop(String label,String value,List<String> opts,ValueChanged<String> change)=>Padding(padding:const EdgeInsets.only(bottom:10),child:DropdownButtonFormField<String>(value:opts.contains(value)?value:'الكل',decoration:InputDecoration(labelText:label),items:opts.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(x){if(x!=null)change(x);}));
    return SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('تصفية الألعاب',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:12),
      drop('النوع',genre,['الكل',...gs],(v)=>setState(()=>genre=v)),drop('المنصة',platform,['الكل',...ps],(v)=>setState(()=>platform=v)),drop('سنة الإصدار',year,['الكل',...ys],(v)=>setState(()=>year=v)),
      Text('أقل تقييم: '+rating.toStringAsFixed(1)),Slider(value:rating,min:0,max:5,divisions:10,onChanged:(v)=>setState(()=>rating=v)),
      Row(children:[TextButton(onPressed:()=>setState((){genre='الكل';platform='الكل';year='الكل';rating=0;}),child:const Text('إعادة ضبط')),const Spacer(),FilledButton(onPressed:()=>Navigator.pop(c,GameFilters(genre:genre,platform:platform,year:year,rating:rating)),child:const Text('تطبيق'))]),
    ])));
  }}
class GameCard extends StatelessWidget{final Game game;const GameCard({super.key,required this.game});@override Widget build(BuildContext c)=>Card(clipBehavior:Clip.antiAlias,margin:const EdgeInsets.symmetric(horizontal:15,vertical:7),child:InkWell(onTap:()=>openGame(c,game),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  SizedBox(height:155,width:double.infinity,child:Poster(url:game.image)),
  Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(game.name,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold),maxLines:2,overflow:TextOverflow.ellipsis),
    Text('تاريخ الإصدار: '+game.released,style:const TextStyle(color:Colors.white70)),
    Row(children:[const Icon(Icons.star,color:gold,size:18),Text(' '+game.rating.toStringAsFixed(1)+' / 5  •  '+game.ratingCount.toString()+' تقييم')]),
    if(game.genres.isNotEmpty)Text(game.genres.take(3).map(arGenre).join(' • '),style:const TextStyle(color:cyan)),
  ])),
])));}
class Poster extends StatelessWidget{final String url;const Poster({super.key,required this.url});@override Widget build(BuildContext c)=>url.isEmpty?fallback():CachedNetworkImage(imageUrl:url,fit:BoxFit.cover,placeholder:(_,__)=>Container(color:panel,child:const Center(child:CircularProgressIndicator(strokeWidth:2,color:cyan))),errorWidget:(_,__,___)=>fallback());Widget fallback()=>Container(color:panel,alignment:Alignment.center,child:const Icon(Icons.sports_esports,size:45,color:Colors.white38));}
class GameDetailsPage extends StatefulWidget{final Game game;const GameDetailsPage({super.key,required this.game});@override State<GameDetailsPage> createState()=>_GameDetailsPageState();}
class _GameDetailsPageState extends State<GameDetailsPage>{Game? full;List<Game> similar=[];int mine=0;bool loading=true,fav=false,saving=false;
  @override void initState(){super.initState();load();}
  Future<void> load()async{final u=Store.auth.currentUser!.uid;await Store.viewed(widget.game,u);final x=await Future.wait([Store.myRating(u,widget.game.id),Store.favorites(u).doc(widget.game.id.toString()).get(),GameApi().details(widget.game),GameApi().similar(widget.game.id)]);if(!mounted)return;setState((){mine=x[0] as int;fav=(x[1] as DocumentSnapshot).exists;full=x[2] as Game;similar=x[3] as List<Game>;loading=false;});}
  Future<void> rate(int s)async{setState(()=>saving=true);try{await Store.rate(widget.game,Store.auth.currentUser!.uid,s);if(mounted){setState(()=>mine=s);msg(context,'تم حفظ تقييمك');}}catch(_){if(mounted)msg(context,'تعذر حفظ التقييم، تحقق من Firestore');}if(mounted)setState(()=>saving=false);}
  Future<void> toggleFav()async{try{await Store.favorite(full??widget.game,Store.auth.currentUser!.uid,!fav);if(mounted)setState(()=>fav=!fav);}catch(_){if(mounted)msg(context,'تعذر تحديث المفضلة');}}
  @override Widget build(BuildContext c){final g=full??widget.game;return Scaffold(appBar:AppBar(title:const Text('تفاصيل اللعبة')),body:ListView(padding:const EdgeInsets.all(18),children:[
    ClipRRect(borderRadius:BorderRadius.circular(20),child:SizedBox(height:215,child:Poster(url:g.image))),
    const SizedBox(height:14),Text(g.name,style:const TextStyle(fontSize:26,fontWeight:FontWeight.w900)),
    Text(g.genres.isEmpty?'لعبة إلكترونية':g.genres.map(arGenre).join(' • '),style:const TextStyle(color:cyan)),
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:Store.gameRatings(g.id),builder:(c,s){final docs=s.data?.docs??[];final avg=docs.isEmpty?0.0:docs.fold<double>(0,(v,d)=>v+((d.data()['stars'] as num?)?.toDouble()??0))/docs.length;return Row(children:[const Icon(Icons.star,color:gold),Text(' '+avg.toStringAsFixed(1)+' / 5  •  '+docs.length.toString()+' مستخدم')]);}),
    const SizedBox(height:12),GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:2.5,mainAxisSpacing:8,crossAxisSpacing:8,children:[
      InfoTile(icon:Icons.calendar_month,label:'تاريخ الإصدار',value:g.released),InfoTile(icon:Icons.category,label:'نوع اللعبة',value:g.genres.isEmpty?'غير محدد':arGenre(g.genres.first)),
      InfoTile(icon:Icons.devices,label:'المنصات',value:g.platforms.isEmpty?'غير محدد':g.platforms.take(2).join('، ')),InfoTile(icon:Icons.star,label:'تقييم RAWG',value:g.rating.toStringAsFixed(1)+'/5'),
    ]),
    const SizedBox(height:18),const Text('نبذة عن اللعبة',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
    Text(arSummary(g),style:const TextStyle(height:1.7)),if(g.esrb.isNotEmpty)Text('التصنيف العمري: '+g.esrb),
    const SizedBox(height:20),const Text('قيّم اللعبة',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
    if(loading)const LinearProgressIndicator(color:cyan),
    Row(children:List.generate(5,(i)=>IconButton(onPressed:saving?null:()=>rate(i+1),icon:Icon(Icons.star_rounded,size:40,color:i<mine?gold:Colors.white24)))),
    Text('تقييمك: '+mine.toString()+' من 5'),
    OutlinedButton.icon(onPressed:toggleFav,icon:Icon(fav?Icons.favorite:Icons.favorite_border,color:fav?Colors.pink:cyan),label:Text(fav?'إزالة من المفضلة':'إضافة للمفضلة')),
    const SizedBox(height:12),const Text('مقارنة التقييمات',style:TextStyle(fontWeight:FontWeight.bold,fontSize:20)),
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:Store.gameRatings(g.id),builder:(c,s){final docs=s.data?.docs??[];final avg=docs.isEmpty?0.0:docs.fold<double>(0,(v,d)=>v+((d.data()['stars'] as num?)?.toDouble()??0))/docs.length;return Text('تقييمك: '+mine.toString()+'/5 • المستخدمون: '+avg.toStringAsFixed(1)+'/5 • RAWG: '+g.rating.toStringAsFixed(1)+'/5');}),
    if(similar.isNotEmpty) ...[const SizedBox(height:20),const Text('ألعاب مشابهة',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),SizedBox(height:200,child:Swiper(itemCount:similar.length,viewportFraction:.82,autoplay:true,itemBuilder:(_,i)=>GameCard(game:similar[i])))],
  ]));}}
class InfoTile extends StatelessWidget{final IconData icon;final String label,value;const InfoTile({super.key,required this.icon,required this.label,required this.value});@override Widget build(BuildContext c)=>Container(padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:blue.withOpacity(.5))),child:Row(children:[Icon(icon,color:cyan),const SizedBox(width:7),Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white60,fontSize:11)),Text(value,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold))]))]));}
class FavoritesPage extends StatelessWidget{const FavoritesPage({super.key});@override Widget build(BuildContext c){final u=Store.auth.currentUser!.uid;return Scaffold(appBar:AppBar(title:const Text('قائمة المفضلة')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:Store.favorites(u).snapshots(),builder:(c,s){if(s.hasError)return const Center(child:Text('تعذر تحميل المفضلة'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final games=s.data!.docs.map((d)=>Game.fromMap(d.data())).toList();if(games.isEmpty)return const Center(child:Text('لم تضف ألعاباً للمفضلة بعد'));return ListView(children:games.map((g)=>GameCard(game:g)).toList());}));}}
class ProfilePage extends StatelessWidget{const ProfilePage({super.key});@override Widget build(BuildContext c){final u=Store.auth.currentUser!;return Scaffold(appBar:AppBar(title:const Text('حسابي'),actions:[IconButton(onPressed:()=>Store.auth.signOut(),icon:const Icon(Icons.logout))]),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:Store.db.collection('users').doc(u.uid).snapshots(),builder:(c,us){final name=us.data?.data()?['name']??'لاعب Gaming Hub';return ListView(padding:const EdgeInsets.all(18),children:[
  Center(child:Container(width:110,height:110,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[blue,cyan])),child:const CircleAvatar(backgroundColor:panel,child:Icon(Icons.person,size:60)))),
  const SizedBox(height:12),Center(child:Text(name.toString(),style:const TextStyle(fontSize:25,fontWeight:FontWeight.bold))),Center(child:Text(u.email??'',style:const TextStyle(color:Colors.white60))),
  const SizedBox(height:18),StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:Store.mine(u.uid),builder:(c,s){final docs=s.data?.docs??[];final count=docs.length;final avg=count==0?0.0:docs.fold<double>(0,(v,d)=>v+((d.data()['stars'] as num?)?.toDouble()??0))/count;return Column(children:[
    CircularPercentIndicator(radius:60,lineWidth:10,percent:(count/20).clamp(0.0,1.0).toDouble(),center:Text(count.toString(),style:const TextStyle(fontSize:24)),progressColor:cyan,backgroundColor:Colors.white12,circularStrokeCap:CircularStrokeCap.round),
    const Text('عدد الألعاب التي قيّمتها'),Text('متوسط تقييماتك: '+avg.toStringAsFixed(1)+'/5',style:const TextStyle(color:gold)),
    const SizedBox(height:20),const Text('تقييماتي',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
    ...docs.map((d)=>RatingTile(data:d.data(),docId:d.id)),
    const SizedBox(height:18),const Text('إنجازاتك',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
    Wrap(spacing:8,children:[Chip(avatar:Icon(Icons.star,color:count>=1?gold:Colors.white30),label:const Text('أول تقييم')),Chip(avatar:Icon(Icons.workspace_premium,color:count>=5?gold:Colors.white30),label:const Text('5 تقييمات')),Chip(avatar:Icon(Icons.military_tech,color:count>=10?gold:Colors.white30),label:const Text('10 تقييمات'))]),
  ]);}),
  const SizedBox(height:18),const Text('آخر الألعاب التي شاهدتها',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:Store.history(u.uid).orderBy('viewedAt',descending:true).limit(10).snapshots(),builder:(c,s){final docs=s.data?.docs??[];return SizedBox(height:140,child:ListView(scrollDirection:Axis.horizontal,children:docs.map((d){final g=Game.fromMap(d.data());return SizedBox(width:115,child:InkWell(onTap:()=>openGame(c,g),child:Column(children:[Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(10),child:Poster(url:g.image))),Text(g.name,maxLines:2,overflow:TextOverflow.ellipsis)])));}).toList()));}),
]);}));}}
class RatingTile extends StatelessWidget{final Map<String,dynamic> data;final String docId;const RatingTile({super.key,required this.data,required this.docId});@override Widget build(BuildContext c){final stars=(data['stars'] as num?)?.toInt()??0;return Card(child:ListTile(leading:SizedBox(width:55,height:55,child:ClipRRect(borderRadius:BorderRadius.circular(9),child:Poster(url:(data['image']??'').toString()))),title:Text((data['gameName']??'لعبة').toString()),subtitle:Text('تقييمك: '+'★'*stars+'  '+stars.toString()+'/5'),trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='delete'){await Store.ratings().doc(docId).delete();if(c.mounted)msg(c,'تم حذف التقييم');}else{final n=await showDialog<int>(context:c,builder:(_)=>const StarEditDialog());if(n!=null){await Store.ratings().doc(docId).update({'stars':n,'updatedAt':FieldValue.serverTimestamp()});if(c.mounted)msg(c,'تم تعديل التقييم');}}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('تعديل')),PopupMenuItem(value:'delete',child:Text('حذف'))])));}}
class StarEditDialog extends StatefulWidget{const StarEditDialog({super.key});@override State<StarEditDialog> createState()=>_StarEditDialogState();}
class _StarEditDialogState extends State<StarEditDialog>{int value=5;@override Widget build(BuildContext c)=>AlertDialog(title:const Text('تعديل التقييم'),content:Row(mainAxisSize:MainAxisSize.min,children:List.generate(5,(i)=>IconButton(onPressed:()=>setState(()=>value=i+1),icon:Icon(Icons.star,color:i<value?gold:Colors.white24)))),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,value),child:const Text('حفظ'))]);}
String arGenre(String x){const m={'Action':'أكشن','Adventure':'مغامرة','RPG':'تقمص أدوار','Shooter':'تصويب','Strategy':'استراتيجية','Puzzle':'ألغاز','Sports':'رياضة','Racing':'سباق','Simulation':'محاكاة','Platformer':'منصات','Fighting':'قتال','Indie':'مستقلة','Arcade':'أركيد'};return m[x]??x;}
String arSummary(Game g){final a=g.genres.map(arGenre).take(3).toList();return a.isEmpty?'استكشف اللعبة وتعرّف على تفاصيلها ومنصاتها وتقييماتها.':('تقدم '+g.name+' تجربة '+a.join(' و')+'، وتتيح للاعب التعرف على أسلوب اللعب والعالم الذي تقدمه. هذا ملخص عربي مبني على تصنيفات اللعبة المتاحة من RAWG.');}
void openGame(BuildContext c,Game g)=>Navigator.push(c,MaterialPageRoute(builder:(_)=>GameDetailsPage(game:g)));
