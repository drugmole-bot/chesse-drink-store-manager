import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StoreDb.instance.init();
  runApp(const ChesseDrinkApp());
}

const navy = Color(0xFF071B35);
const blue = Color(0xFF1769E0);
const cyan = Color(0xFF35C8F2);
final money = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 2);
String stamp([DateTime? d]) => DateFormat('yyyy-MM-dd HH:mm:ss').format(d ?? DateTime.now());
String dayKey([DateTime? d]) => DateFormat('yyyy-MM-dd').format(d ?? DateTime.now());

class PinGate extends StatefulWidget{const PinGate({super.key,required this.child});final Widget child;@override State<PinGate>createState()=>_PinGateState();}
class _PinGateState extends State<PinGate>{
 final pin=TextEditingController(),confirm=TextEditingController();bool loading=true,setup=false,visible=false;String? saved;
 @override void initState(){super.initState();load();}
 Future<void> load()async{final p=await SharedPreferences.getInstance();saved=p.getString('admin_pin_sha256');if(mounted)setState((){setup=saved==null;loading=false;});}
 Future<void> submit()async{
  final value=pin.text.trim();if(!RegExp(r'^\d{6} {
  const ChesseDrinkApp({super.key});
  @override State<ChesseDrinkApp> createState() => _ChesseDrinkAppState();
}
class _ChesseDrinkAppState extends State<ChesseDrinkApp> {
  ThemeMode mode = ThemeMode.light;
  Color accent = blue;
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'CHESSE Drink Store Manager',
    themeMode: mode,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF4F7FC), cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))))),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark), useMaterial3: true),
    home: PinGate(child: StoreHome(onTheme: (v) => setState(() => mode = v), onAccent: (v) => setState(() => accent = v), mode: mode, accent: accent)),
  );
}

class StoreDb {
  StoreDb._(); static final instance = StoreDb._(); Database? _db;
  Future<void> init() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'CHESSE Drink Store Manager'));
    await dir.create(recursive: true);
    _db = await openDatabase(p.join(dir.path, 'chesse_drink_store.db'), version: 1, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE customers(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,phone TEXT,address TEXT,category TEXT,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,brand TEXT,category TEXT,unit TEXT NOT NULL DEFAULT 'crate',bottles_per_pack INTEGER NOT NULL DEFAULT 1,packs_per_crate INTEGER NOT NULL DEFAULT 1,stock_bottles INTEGER NOT NULL DEFAULT 0,cost_price REAL NOT NULL DEFAULT 0,sell_price REAL NOT NULL DEFAULT 0,crate_price REAL NOT NULL DEFAULT 0,low_stock INTEGER NOT NULL DEFAULT 0,archived INTEGER NOT NULL DEFAULT 0)''');
      await db.execute('''CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,ref TEXT UNIQUE NOT NULL,customer_id INTEGER,total REAL NOT NULL,paid REAL NOT NULL,balance REAL NOT NULL,status TEXT NOT NULL,created_at TEXT NOT NULL,notes TEXT)''');
      await db.execute('''CREATE TABLE sale_items(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,product_id INTEGER NOT NULL,qty REAL NOT NULL,unit TEXT NOT NULL,unit_price REAL NOT NULL,line_total REAL NOT NULL,cost_total REAL NOT NULL)''');
      await db.execute('''CREATE TABLE payments(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,customer_id INTEGER,amount REAL NOT NULL,method TEXT NOT NULL,reference TEXT UNIQUE NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE crate_ledger(id INTEGER PRIMARY KEY AUTOINCREMENT,customer_id INTEGER,crate_type TEXT NOT NULL,qty INTEGER NOT NULL,kind TEXT NOT NULL,value REAL NOT NULL DEFAULT 0,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE bookings(id INTEGER PRIMARY KEY AUTOINCREMENT,customer_id INTEGER NOT NULL,ref TEXT UNIQUE NOT NULL,required_date TEXT NOT NULL,status TEXT NOT NULL,total REAL NOT NULL,deposit REAL NOT NULL DEFAULT 0,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE booking_items(id INTEGER PRIMARY KEY AUTOINCREMENT,booking_id INTEGER NOT NULL,product_id INTEGER NOT NULL,qty REAL NOT NULL,unit TEXT NOT NULL,unit_price REAL NOT NULL)''');
      await db.execute('''CREATE TABLE requests(id INTEGER PRIMARY KEY AUTOINCREMENT,customer_id INTEGER NOT NULL,ref TEXT UNIQUE NOT NULL,required_date TEXT,status TEXT NOT NULL,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE request_items(id INTEGER PRIMARY KEY AUTOINCREMENT,request_id INTEGER NOT NULL,product_name TEXT NOT NULL,qty REAL NOT NULL,unit TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE expenses(id INTEGER PRIMARY KEY AUTOINCREMENT,category TEXT NOT NULL,amount REAL NOT NULL,note TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE stock_movements(id INTEGER PRIMARY KEY AUTOINCREMENT,product_id INTEGER NOT NULL,qty_bottles INTEGER NOT NULL,kind TEXT NOT NULL,reference TEXT,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE activity(id INTEGER PRIMARY KEY AUTOINCREMENT,action TEXT NOT NULL,details TEXT,created_at TEXT NOT NULL)''');
      await db.insert('settings', {'key':'store_name','value':'My Drink Store'});
      await db.insert('settings', {'key':'currency','value':'NGN'});
    });
  }
  Database get db => _db!;
  Future<List<Map<String,Object?>>> rows(String table,{String? where,List<Object?>? args,String order='id DESC'}) => db.query(table,where:where,whereArgs:args,orderBy:order);
  Future<int> addCustomer(Map<String,Object?> v) async { final id=await db.insert('customers',{...v,'created_at':stamp()}); await log('Customer created',v['name'].toString()); return id; }
  Future<int> addProduct(Map<String,Object?> v) async { final id=await db.insert('products',v); await log('Product created',v['name'].toString()); return id; }
  Future<void> log(String a,String d) => db.insert('activity',{'action':a,'details':d,'created_at':stamp()});
  Future<Map<String,double>> summary() async {
    final now=dayKey();
    final s=await db.rawQuery("SELECT COALESCE(SUM(total),0) sales,COALESCE(SUM(paid),0) paid,COALESCE(SUM(balance),0) debt FROM sales WHERE substr(created_at,1,10)=? AND status!='reversed'",[now]);
    final e=await db.rawQuery("SELECT COALESCE(SUM(amount),0) amount FROM expenses WHERE substr(created_at,1,10)=?",[now]);
    final c=await db.rawQuery("SELECT COALESCE(SUM(CASE WHEN kind IN ('issued','owed') THEN qty WHEN kind IN ('returned','settled') THEN -qty ELSE 0 END),0) qty FROM crate_ledger");
    final b=await db.rawQuery("SELECT COUNT(*) n FROM bookings WHERE status IN ('Pending','Confirmed','Ready')");
    final r=await db.rawQuery("SELECT COUNT(*) n FROM requests WHERE status IN ('Pending','Approved')");
    final pdt=await db.rawQuery("SELECT COUNT(*) n FROM products WHERE archived=0");
    return {'sales':(s.first['sales'] as num).toDouble(),'paid':(s.first['paid'] as num).toDouble(),'debt':(s.first['debt'] as num).toDouble(),'expenses':(e.first['amount'] as num).toDouble(),'crateDebt':(c.first['qty'] as num).toDouble(),'bookings':(b.first['n'] as num).toDouble(),'requests':(r.first['n'] as num).toDouble(),'products':(pdt.first['n'] as num).toDouble()};
  }
  Future<void> recordSale({required int? customerId,required List<CartLine> lines,required double paid,required String method}) async {
    if(lines.isEmpty) throw Exception('Add at least one product.');
    await db.transaction((txn) async {
      double total=0; for(final l in lines){total+=l.qty*l.price;}
      if(paid<0||paid>total) throw Exception('Payment must be between zero and the sale total.');
      final ref='SAL-${DateTime.now().millisecondsSinceEpoch}';
      final saleId=await txn.insert('sales',{'ref':ref,'customer_id':customerId,'total':total,'paid':paid,'balance':total-paid,'status':'completed','created_at':stamp()});
      for(final l in lines){
        final pr=(await txn.query('products',where:'id=?',whereArgs:[l.productId],limit:1)).first;
        final factor=l.unit=='crate'?(pr['bottles_per_pack'] as int)*(pr['packs_per_crate'] as int):l.unit=='pack'?(pr['bottles_per_pack'] as int):1;
        final bottles=(l.qty*factor).round(); final stock=pr['stock_bottles'] as int;
        if(stock<bottles) throw Exception('Insufficient stock for ${pr['name']}. Available: $stock bottles.');
        await txn.update('products',{'stock_bottles':stock-bottles},where:'id=?',whereArgs:[l.productId]);
        await txn.insert('sale_items',{'sale_id':saleId,'product_id':l.productId,'qty':l.qty,'unit':l.unit,'unit_price':l.price,'line_total':l.qty*l.price,'cost_total':l.qty*(pr['cost_price'] as num).toDouble()*factor});
        await txn.insert('stock_movements',{'product_id':l.productId,'qty_bottles':-bottles,'kind':'sale','reference':ref,'created_at':stamp()});
      }
      if(paid>0) await txn.insert('payments',{'sale_id':saleId,'customer_id':customerId,'amount':paid,'method':method,'reference':'PAY-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
    });
    await log('Sale recorded','Payment: ${money.format(paid)}');
  }
  Future<void> addPayment(int saleId,int? customerId,double amount,String method) async => db.transaction((txn) async {
    final s=(await txn.query('sales',where:'id=?',whereArgs:[saleId])).first; final bal=(s['balance'] as num).toDouble();
    if(amount<=0||amount>bal) throw Exception('Payment exceeds outstanding balance.');
    await txn.insert('payments',{'sale_id':saleId,'customer_id':customerId,'amount':amount,'method':method,'reference':'PAY-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
    await txn.update('sales',{'paid':(s['paid'] as num).toDouble()+amount,'balance':bal-amount,'status':bal-amount<0.01?'paid':'partial'},where:'id=?',whereArgs:[saleId]);
  });
  Future<void> addCrate({int? customerId,required String type,required int qty,required String kind,double value=0,String? note}) async {
    if(customerId==null) throw Exception('Select a customer for every crate movement.');
    if(type.trim().isEmpty || qty<=0) throw Exception('Enter a crate type and a positive quantity.');
    final movement=kind.toLowerCase().trim();
    if(!['issued','owed','returned','settled','charge'].contains(movement)) throw Exception('Use issued, owed, returned, settled, or charge.');
    await db.transaction((txn) async {
      final rows=await txn.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind) IN ('issued','owed','charge') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END),0) balance FROM crate_ledger WHERE customer_id=? AND lower(crate_type)=lower(?)",[customerId,type.trim()]);
      final balance=(rows.first['balance'] as num).toInt();
      if(['returned','settled'].contains(movement) && qty>balance) throw Exception('Cannot settle more crates than owed. Current balance: $balance.');
      await txn.insert('crate_ledger',{'customer_id':customerId,'crate_type':type.trim(),'qty':qty,'kind':movement,'value':value,'created_at':stamp(),'note':note});
      await txn.insert('activity',{'action':'Crate movement','details':'Customer #$customerId · $movement · $qty × $type','created_at':stamp()});
    });
  }
  Future<List<Map<String,Object?>>> crateBalances() async => db.rawQuery("SELECT c.id customer_id,c.name customer_name,l.crate_type,SUM(CASE WHEN lower(l.kind) IN ('issued','owed','charge') THEN l.qty WHEN lower(l.kind) IN ('returned','settled') THEN -l.qty ELSE 0 END) balance,MAX(l.created_at) updated_at FROM crate_ledger l LEFT JOIN customers c ON c.id=l.customer_id GROUP BY l.customer_id,lower(l.crate_type) HAVING balance>0 ORDER BY c.name,l.crate_type");
  Future<List<Map<String,Object?>>> customerStatement(int customerId) async => db.rawQuery("SELECT s.id,s.ref,s.total,s.paid,s.balance,s.status,s.created_at FROM sales s WHERE s.customer_id=? ORDER BY s.id DESC",[customerId]);
  Future<void> fulfillBooking(int bookingId) async {
    await db.transaction((txn) async {
      final booking=(await txn.query('bookings',where:'id=?',whereArgs:[bookingId],limit:1)).first;
      if(['Collected','Cancelled'].contains(booking['status'])) throw Exception('This booking cannot be fulfilled again.');
      final items=await txn.query('booking_items',where:'booking_id=?',whereArgs:[bookingId]);
      if(items.isEmpty) throw Exception('This booking has no product lines.');
      final ref=booking['ref'].toString();
      final total=(booking['total'] as num).toDouble();
      final deposit=(booking['deposit'] as num).toDouble();
      if(deposit<0||deposit>total) throw Exception('Booking deposit is invalid.');
      final saleId=await txn.insert('sales',{'ref':'FUL-$ref','customer_id':booking['customer_id'],'total':total,'paid':deposit,'balance':total-deposit,'status':deposit>=total?'paid':'completed','created_at':stamp(),'notes':'Fulfilled booking $ref'});
      for(final item in items){
        final product=(await txn.query('products',where:'id=?',whereArgs:[item['product_id']])).first;
        final factor=item['unit']=='crate'?(product['bottles_per_pack'] as int)*(product['packs_per_crate'] as int):item['unit']=='pack'?(product['bottles_per_pack'] as int):1;
        final bottles=((item['qty'] as num)*factor).round();
        final stock=product['stock_bottles'] as int;
        if(stock<bottles) throw Exception('Insufficient stock to fulfil '+product['name'].toString()+'.');
        final line=(item['qty'] as num).toDouble()*(item['unit_price'] as num).toDouble();
        await txn.update('products',{'stock_bottles':stock-bottles},where:'id=?',whereArgs:[item['product_id']]);
        await txn.insert('sale_items',{'sale_id':saleId,'product_id':item['product_id'],'qty':item['qty'],'unit':item['unit'],'unit_price':item['unit_price'],'line_total':line,'cost_total':(item['qty'] as num).toDouble()*(product['cost_price'] as num).toDouble()*factor});
        await txn.insert('stock_movements',{'product_id':item['product_id'],'qty_bottles':-bottles,'kind':'booking_fulfilment','reference':ref,'created_at':stamp()});
      }
      if(deposit>0) await txn.insert('payments',{'sale_id':saleId,'customer_id':booking['customer_id'],'amount':deposit,'method':'Deposit','reference':'DEP-'+DateTime.now().microsecondsSinceEpoch,'created_at':stamp(),'note':'Booking deposit'});
      await txn.update('bookings',{'status':'Collected'},where:'id=?',whereArgs:[bookingId]);
      await txn.insert('activity',{'action':'Booking fulfilled','details':ref,'created_at':stamp()});
    });
  }
  Future<void> addExpense(String category,double amount,String note) async { if(amount<=0) throw Exception('Enter a valid amount.'); await db.insert('expenses',{'category':category,'amount':amount,'note':note,'created_at':stamp()}); await log('Expense recorded','$category · ${money.format(amount)}'); }
  Future<void> restoreBackup(String sourcePath) async {
    final candidate=await openDatabase(sourcePath,readOnly:true);
    try {
      final tables=await candidate.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final names=tables.map((r)=>r['name'].toString()).toSet();
      for(final required in ['customers','products','sales','crate_ledger','bookings','requests']){if(!names.contains(required))throw Exception('This file is not a valid CHESSE Drink Store backup.');}
    } finally {await candidate.close();}
    final root=await getApplicationDocumentsDirectory();
    final target=File(p.join(root.path,'CHESSE Drink Store Manager','chesse_drink_store.db'));
    await _db?.close();_db=null;
    await File(sourcePath).copy(target.path);
    await init();
    await log('Database restored','Backup imported from selected file');
  }
  Future<void> backup() async {
    final root=await getApplicationDocumentsDirectory(); final source=File(p.join(root.path,'CHESSE Drink Store Manager','chesse_drink_store.db'));
    final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Recovery Backups')); await dir.create(recursive:true);
    await source.copy(p.join(dir.path,'backup_${DateTime.now().millisecondsSinceEpoch}.db'));
  }
}

class CartLine { CartLine(this.productId,this.name,this.qty,this.unit,this.price); final int productId; final String name; final double qty; final String unit; final double price; }

class StoreHome extends StatefulWidget {
  const StoreHome({super.key,required this.onTheme,required this.onAccent,required this.mode,required this.accent});
  final ValueChanged<ThemeMode> onTheme; final ValueChanged<Color> onAccent; final ThemeMode mode; final Color accent;
  @override State<StoreHome> createState()=>_StoreHomeState();
}
class _StoreHomeState extends State<StoreHome> {
  int index=0; int refresh=0;
  final pages=['Overview','Sales','Customers','Inventory','Crates','Bookings','Requests','Debts','Expenses','Reports','Settings'];
  void reload(){setState(()=>refresh++);}
  @override Widget build(BuildContext context){
    final bodies=<Widget>[Dashboard(key:ValueKey(refresh),onNavigate:(i)=>setState(()=>index=i)),SalesPage(key:ValueKey('s$refresh'),onDone:reload),CustomersPage(key:ValueKey('c$refresh')),InventoryPage(key:ValueKey('i$refresh')),CratesPage(key:ValueKey('cr$refresh')),BookingsPage(key:ValueKey('b$refresh')),RequestsPage(key:ValueKey('r$refresh')),DebtsPage(key:ValueKey('d$refresh')),ExpensesPage(key:ValueKey('e$refresh')),ReportsPage(key:ValueKey('rp$refresh')),SettingsPage(onTheme:widget.onTheme,onAccent:widget.onAccent,mode:widget.mode,accent:widget.accent)];
    return Scaffold(appBar:AppBar(title:Row(children:[Container(width:34,height:34,decoration:BoxDecoration(gradient:const LinearGradient(colors:[blue,cyan]),borderRadius:BorderRadius.circular(11)),child:const Icon(Icons.local_drink,color:Colors.white)),const SizedBox(width:10),Expanded(child:Text('CHESSE  /  ${pages[index]}',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))) ]),actions:[IconButton(tooltip:'Refresh',onPressed:reload,icon:const Icon(Icons.refresh))]),drawer:Drawer(child:SafeArea(child:Column(children:[const SizedBox(height:18),const Text('CHESSE',style:TextStyle(fontSize:26,fontWeight:FontWeight.w900,letterSpacing:2)),const Text('DRINK STORE MANAGER',style:TextStyle(fontSize:10,letterSpacing:1.5)),const SizedBox(height:18),const Divider(),Expanded(child:ListView.builder(itemCount:pages.length,itemBuilder:(c,i)=>ListTile(selected:index==i,leading:Icon(_icons[i]),title:Text(pages[i]),onTap:(){setState(()=>index=i);Navigator.pop(context);}))),const Padding(padding:EdgeInsets.all(16),child:Text('Powered by CHESSE Digital Solutions',style:TextStyle(fontSize:11,color:Colors.grey)))]))),body:SafeArea(child:bodies[index]),bottomNavigationBar:NavigationBar(selectedIndex:index<5?index:0,onDestinationSelected:(v)=>setState(()=>index=v),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Home'),NavigationDestination(icon:Icon(Icons.point_of_sale),label:'Sales'),NavigationDestination(icon:Icon(Icons.people_outline),label:'Customers'),NavigationDestination(icon:Icon(Icons.inventory_2_outlined),label:'Stock'),NavigationDestination(icon:Icon(Icons.more_horiz),label:'More')]),floatingActionButton:index==1?FloatingActionButton.extended(onPressed:()=>setState(()=>index=1),icon:const Icon(Icons.add),label:const Text('New sale')):null);
  }
  static const _icons=[Icons.dashboard,Icons.point_of_sale,Icons.people,Icons.inventory,Icons.all_inbox,Icons.event,Icons.assignment,Icons.money_off,Icons.receipt_long,Icons.analytics,Icons.settings];
}

class PageShell extends StatelessWidget { const PageShell({super.key,required this.title,required this.child,this.action}); final String title; final Widget child; final Widget? action; @override Widget build(BuildContext c)=>Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(title,style:Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800))),if(action!=null) action!]),const SizedBox(height:14),Expanded(child:child)])); }
class Dashboard extends StatefulWidget { const Dashboard({super.key,required this.onNavigate}); final ValueChanged<int> onNavigate; @override State<Dashboard> createState()=>_DashboardState(); }
class _DashboardState extends State<Dashboard>{Map<String,double> data={}; @override void initState(){super.initState();load();} Future<void> load()async{final v=await StoreDb.instance.summary();if(mounted)setState(()=>data=v);} Widget tile(String label,String value,IconData icon,{Color? color})=>Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:color??blue),const SizedBox(height:12),Text(value,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:19)),Text(label,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:12))]))); @override Widget build(BuildContext c)=>RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(16),children:[Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[navy,blue]),borderRadius:BorderRadius.circular(22)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('BUSINESS OVERVIEW',style:TextStyle(color:Colors.white70,letterSpacing:1.4,fontSize:11)),SizedBox(height:7),Text('Know your numbers.\nRun your store better.',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w800)),SizedBox(height:8),Text('Offline business control, powered by CHESSE.',style:TextStyle(color:Colors.white70))])),const SizedBox(height:15),GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1.55,children:[tile("Today's sales",money.format(data['sales']??0),Icons.trending_up),tile('Cash received',money.format(data['paid']??0),Icons.payments),tile('Customer debt',money.format(data['debt']??0),Icons.account_balance_wallet,color:Colors.orange),tile('Crates owed','${(data['crateDebt']??0).toInt()} crates',Icons.inventory_2),tile("Today's expenses",money.format(data['expenses']??0),Icons.receipt),tile('Pending bookings','${(data['bookings']??0).toInt()}',Icons.event),tile('Pending requests','${(data['requests']??0).toInt()}',Icons.assignment),tile('Active products','${(data['products']??0).toInt()}',Icons.local_drink)]),const SizedBox(height:12),Text('Quick access',style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:8),Wrap(spacing:8,runSpacing:8,children:[('New sale',1,Icons.add_shopping_cart),('Add customer',2,Icons.person_add),('Add product',3,Icons.add_box),('Crate record',4,Icons.all_inbox),('Bookings',5,Icons.calendar_month),('Reports',9,Icons.bar_chart)].map((e)=>ActionChip(avatar:Icon(e.$3,size:17),label:Text(e.$1),onPressed:()=>widget.onNavigate(e.$2))).toList()),const SizedBox(height:20),const Center(child:Text('Powered by CHESSE Digital Solutions',style:TextStyle(color:Colors.grey,fontSize:11)))]));}

Future<void> showForm(BuildContext context,String title,List<FormFieldSpec> fields,Future<void> Function(Map<String,String>) save) async {
 final ctrls={for(final f in fields) f.key:TextEditingController(text:f.initial)};
 final form=GlobalKey<FormState>();
 await showDialog(context:context,builder:(ctx)=>AlertDialog(
  title:Text(title),
  content:Form(key:form,child:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:fields.map((f)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:ctrls[f.key],keyboardType:f.number?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,decoration:InputDecoration(labelText:f.label,border:const OutlineInputBorder(),prefixText:f.prefix),validator:f.required?(v)=>v==null||v.trim().isEmpty?'Required':null:null))).toList())))),
  actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{if(!form.currentState!.validate())return;try{await save({for(final e in ctrls.entries)e.key:e.value.text.trim()});if(ctx.mounted)Navigator.pop(ctx);}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save'))]
 ));
 for(final c in ctrls.values){c.dispose();}
}
class FormFieldSpec{const FormFieldSpec(this.key,this.label,{this.required=true,this.number=false,this.prefix,this.initial=''});final String key,label;final bool required,number;final String? prefix,initial;}
Widget empty(String text)=>Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.inbox_outlined,size:42,color:Colors.grey),const SizedBox(height:8),Text(text,style:const TextStyle(color:Colors.grey))]));
class DataList extends StatelessWidget{const DataList({super.key,required this.future,required this.builder,required this.emptyText});final Future<List<Map<String,Object?>>> future;final Widget Function(BuildContext,Map<String,Object?>) builder;final String emptyText;@override Widget build(BuildContext c)=>FutureBuilder(future:future,builder:(c,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text('Error: ${s.error}'));final rows=s.data??[];if(rows.isEmpty)return empty(emptyText);return ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const SizedBox(height:8),itemBuilder:(c,i)=>builder(c,rows[i]));});}

class CustomersPage extends StatefulWidget{const CustomersPage({super.key});@override State<CustomersPage>createState()=>_CustomersPageState();}
class _CustomersPageState extends State<CustomersPage>{
 String query='';
 @override Widget build(BuildContext c)=>PageShell(title:'Customers',action:IconButton.filled(onPressed:()=>showForm(c,'Add customer',[const FormFieldSpec('name','Customer name'),const FormFieldSpec('phone','Phone number',required:false),const FormFieldSpec('address','Address',required:false),const FormFieldSpec('category','Category',required:false,initial:'Regular'),const FormFieldSpec('notes','Notes',required:false)],(v)async{await StoreDb.instance.addCustomer(v);setState((){});}),icon:const Icon(Icons.add)),child:Column(children:[
 TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search name or phone',border:OutlineInputBorder()),onChanged:(v)=>setState(()=>query=v)),
 const SizedBox(height:10),Expanded(child:FutureBuilder(future:StoreDb.instance.rows('customers'),builder:(c,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());final all=s.data??[];final list=all.where((r)=>(r['name'].toString()+' '+(r['phone']??'').toString()).toLowerCase().contains(query.toLowerCase())).toList();if(list.isEmpty)return empty('No matching customers.');return ListView.separated(itemCount:list.length,separatorBuilder:(_,__)=>const SizedBox(height:7),itemBuilder:(c,i){final r=list[i];return Card(child:ListTile(leading:CircleAvatar(child:Text(r['name'].toString()[0].toUpperCase())),title:Text(r['name'].toString(),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text((r['phone']??'No phone').toString()+' · '+(r['category']??'Regular').toString()),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>CustomerProfilePage(customer:r))));});}))
 ]));
 }
}
class CustomerProfilePage extends StatelessWidget{const CustomerProfilePage({super.key,required this.customer});final Map<String,Object?> customer;@override Widget build(BuildContext c){final id=customer['id'] as int;return Scaffold(appBar:AppBar(title:Text(customer['name'].toString())),body:ListView(padding:const EdgeInsets.all(16),children:[
 Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(customer['name'].toString(),style:Theme.of(c).textTheme.titleLarge),Text((customer['phone']??'No phone').toString()),Text((customer['address']??'No address').toString()),Text('Category: '+(customer['category']??'Regular').toString()),Text('Notes: '+(customer['notes']??'').toString())]))),
 FutureBuilder(future:StoreDb.instance.db.rawQuery("SELECT COALESCE(SUM(balance),0) debt,COALESCE(SUM(total),0) purchases FROM sales WHERE customer_id=? AND status!='reversed'",[id]),builder:(c,s){final row=s.data?.first;final debt=(row?['debt'] as num?)?.toDouble()??0;final purchases=(row?['purchases'] as num?)?.toDouble()??0;return Card(child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Money owed'),Text(money.format(debt),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900))])),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Lifetime purchases'),Text(money.format(purchases),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900))]))])));}),
 const Padding(padding:EdgeInsets.only(top:12,bottom:6),child:Text('SALES HISTORY',style:TextStyle(fontWeight:FontWeight.bold))),
 FutureBuilder(future:StoreDb.instance.customerStatement(id),builder:(c,s){if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();final rows=s.data??[];if(rows.isEmpty)return empty('No sales for this customer.');return Column(children:rows.map((r)=>Card(child:ListTile(title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text(r['created_at'].toString()+' · Paid '+money.format(r['paid'])),trailing:Text(money.format(r['balance']),style:TextStyle(color:(r['balance'] as num)>0?Colors.orange:Colors.green,fontWeight:FontWeight.bold))))).toList());}),
 const Padding(padding:EdgeInsets.only(top:12,bottom:6),child:Text('CRATE BALANCES',style:TextStyle(fontWeight:FontWeight.bold))),
 FutureBuilder(future:StoreDb.instance.db.rawQuery("SELECT crate_type,SUM(CASE WHEN lower(kind) IN ('issued','owed','charge') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END) balance FROM crate_ledger WHERE customer_id=? GROUP BY lower(crate_type) HAVING balance>0",[id]),builder:(c,s){final rows=s.data??[];if(rows.isEmpty)return const Text('No outstanding crates.');return Column(children:rows.map((r)=>ListTile(leading:const Icon(Icons.inventory_2),title:Text(r['crate_type'].toString()),trailing:Text(r['balance'].toString()+' crates owed'))).toList());})
 ]));}}
class InventoryPage extends StatefulWidget
class InventoryPage extends StatefulWidget{const InventoryPage({super.key});@override State<InventoryPage>createState()=>_InventoryPageState();}
class _InventoryPageState extends State<InventoryPage>{
 Future<void> stockMovement(BuildContext c,Map<String,Object?> product,bool purchase)async{
  await showForm(c,purchase?'Receive stock':'Stock adjustment',[FormFieldSpec('qty','Bottle quantity',number:true),FormFieldSpec('note',purchase?'Supplier / purchase note':'Reason for adjustment',required:false)],(v)async{
   final qty=int.parse(v['qty']!);if(qty<=0)throw Exception('Quantity must be greater than zero.');
   await StoreDb.instance.db.transaction((txn)async{
    final current=(await txn.query('products',where:'id=?',whereArgs:[product['id']])).first;
    final old=current['stock_bottles'] as int;final next=purchase?old+qty:old-qty;
    if(next<0)throw Exception('Adjustment would make stock negative.');
    await txn.update('products',{'stock_bottles':next},where:'id=?',whereArgs:[product['id']]);
    await txn.insert('stock_movements',{'product_id':product['id'],'qty_bottles':purchase?qty:-qty,'kind':purchase?'purchase':'adjustment','reference':'STK-'+DateTime.now().millisecondsSinceEpoch,'created_at':stamp(),'note':v['note']});
    await txn.insert('activity',{'action':purchase?'Stock received':'Stock adjusted','details':product['name'].toString()+' · '+qty.toString()+' bottles','created_at':stamp()});
   });
   setState((){});
  });
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Inventory',action:IconButton.filled(onPressed:()=>showForm(c,'Add drink',[const FormFieldSpec('name','Product name'),const FormFieldSpec('brand','Brand',required:false),const FormFieldSpec('category','Category',required:false),const FormFieldSpec('stock_bottles','Opening stock (bottles)',number:true),const FormFieldSpec('bottles_per_pack','Bottles per pack',number:true,initial:'6'),const FormFieldSpec('packs_per_crate','Packs per crate',number:true,initial:'4'),const FormFieldSpec('cost_price','Cost price per bottle',number:true,prefix:'₦'),const FormFieldSpec('sell_price','Selling price per bottle',number:true,prefix:'₦'),const FormFieldSpec('crate_price','Selling price per crate',number:true,prefix:'₦'),const FormFieldSpec('low_stock','Low stock alert (bottles)',number:true,initial:'12')],(v)async{final stock=int.tryParse(v['stock_bottles']!)??0;final id=await StoreDb.instance.addProduct({'name':v['name'],'brand':v['brand'],'category':v['category'],'unit':'crate','stock_bottles':stock,'bottles_per_pack':int.tryParse(v['bottles_per_pack']!)??6,'packs_per_crate':int.tryParse(v['packs_per_crate']!)??4,'cost_price':double.tryParse(v['cost_price']!)??0,'sell_price':double.tryParse(v['sell_price']!)??0,'crate_price':double.tryParse(v['crate_price']!)??0,'low_stock':int.tryParse(v['low_stock']!)??12,'archived':0});if(stock>0)await StoreDb.instance.db.insert('stock_movements',{'product_id':id,'qty_bottles':stock,'kind':'opening','created_at':stamp()});}),icon:const Icon(Icons.add)),child:DataList(future:StoreDb.instance.rows('products',where:'archived=0'),emptyText:'No products yet. Add your first drink.',builder:(c,r){final stock=r['stock_bottles'] as int;final factor=(r['bottles_per_pack'] as int)*(r['packs_per_crate'] as int);return Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.local_drink)),title:Text(r['name'].toString(),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text((r['brand']??'Unbranded').toString()+' · '+(stock~/factor).toString()+' crates + '+(stock%factor).toString()+' bottles\nCost '+money.format(r['cost_price'])+' · Sell '+money.format(r['sell_price']),),isThreeLine:true,trailing:PopupMenuButton<String>(onSelected:(v)=>stockMovement(c,r,v=='purchase'),itemBuilder:(_)=>const [PopupMenuItem(value:'purchase',child:Text('Receive stock')),PopupMenuItem(value:'adjust',child:Text('Adjust / damaged stock'))])));}));
 }
}
class SalesPage extends StatefulWidget{const SalesPage({super.key,required this.onDone});final VoidCallback onDone;@override State<SalesPage>createState()=>_SalesPageState();}
class _SalesPageState extends State<SalesPage>{
 Future<void> newSale(BuildContext c)async{
  final products=await StoreDb.instance.rows('products',where:'archived=0');final customers=await StoreDb.instance.rows('customers');
  if(!c.mounted)return;if(products.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add inventory products first.')));return;}
  int? customerId;int productId=products.first['id'] as int;String unit='bottle';String method='Cash';final qty=TextEditingController(text:'1');final price=TextEditingController(text:(products.first['sell_price'] as num).toString());final paid=TextEditingController(text:'0');
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New sale'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int?>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:[const DropdownMenuItem<int?>(value:null,child:Text('Walk-in')),...customers.map((x)=>DropdownMenuItem<int?>(value:x['id'] as int,child:Text(x['name'].toString())))],onChanged:(v)=>setD(()=>customerId=v)),
   DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Product'),items:products.map((x)=>DropdownMenuItem<int>(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){setD(()=>productId=v!);final p=products.firstWhere((x)=>x['id']==v);price.text=(unit=='crate'?p['crate_price']:p['sell_price']).toString();}),
   DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Unit'),items:const ['bottle','pack','crate'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){setD(()=>unit=v??'bottle');final p=products.firstWhere((x)=>x['id']==productId);price.text=((unit=='crate'?p['crate_price']:unit=='pack'?((p['sell_price'] as num)*(p['bottles_per_pack'] as int)):p['sell_price']) as num).toString();}),
   TextField(controller:qty,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Unit selling price (₦)')),
   TextField(controller:paid,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount received now (₦)')),
   DropdownButtonFormField<String>(value:method,decoration:const InputDecoration(labelText:'Payment method'),items:const ['Cash','Transfer','POS','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>method=v??'Cash')
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{final q=double.parse(qty.text),p=double.parse(price.text),received=double.parse(paid.text);final product=products.firstWhere((x)=>x['id']==productId);await StoreDb.instance.recordSale(customerId:customerId,lines:[CartLine(productId,product['name'].toString(),q,unit,p)],paid:received,method:method);if(ctx.mounted)Navigator.pop(ctx);if(c.mounted){setState((){});widget.onDone();ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('Sale saved · '+money.format(q*p))));}}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Complete sale'))]));
  qty.dispose();price.dispose();paid.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Point of sale',action:FilledButton.icon(onPressed:()=>newSale(c),icon:const Icon(Icons.add),label:const Text('New sale')),child:DataList(future:StoreDb.instance.rows('sales'),emptyText:'No sales recorded.',builder:(c,r)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.receipt_long)),title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text(r['created_at'].toString()+' · Paid '+money.format(r['paid'])+' · Balance '+money.format(r['balance'])),trailing:Text(r['status'].toString())))));
}
class CratesPage extends StatefulWidget{const CratesPage({super.key});@override State<CratesPage>createState()=>_CratesPageState();}
class _CratesPageState extends State<CratesPage>{
 @override Widget build(BuildContext c)=>PageShell(title:'Crate management',action:IconButton.filled(onPressed:()=>showForm(c,'Record crate movement',[const FormFieldSpec('customer_id','Customer ID (from Customers)',number:true),const FormFieldSpec('crate_type','Crate type / brand'),const FormFieldSpec('qty','Quantity',number:true),const FormFieldSpec('kind','Movement: issued / owed / returned / settled'),const FormFieldSpec('value','Money value (₦)',number:true,required:false,initial:'0'),const FormFieldSpec('note','Note',required:false)],(v)async{await StoreDb.instance.addCrate(customerId:int.parse(v['customer_id']!),type:v['crate_type']!,qty:int.parse(v['qty']!),kind:v['kind']!,value:double.tryParse(v['value']!)??0,note:v['note']);setState((){});}),icon:const Icon(Icons.add)),child:Column(children:[
 const Card(child:Padding(padding:EdgeInsets.all(12),child:Text('Crates are tracked independently from money debt. Returns and settlements are blocked if they exceed the customer’s balance for that crate type.'))),
 Expanded(child:FutureBuilder(future:StoreDb.instance.crateBalances(),builder:(c,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());if(s.hasError)return Text(s.error.toString());final rows=s.data??[];if(rows.isEmpty)return empty('No outstanding crate balances.');return ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const SizedBox(height:7),itemBuilder:(c,i){final r=rows[i];return Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.inventory_2)),title:Text((r['customer_name']??'Unknown customer').toString(),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(r['crate_type'].toString()+' · '+r['updated_at'].toString()),trailing:Text(r['balance'].toString()+' owed',style:const TextStyle(fontWeight:FontWeight.w900,color:Colors.orange))));});}))
 ]));
 }
}class BookingsPage extends StatefulWidget{const BookingsPage({super.key});@override State<BookingsPage>createState()=>_BookingsPageState();}
class _BookingsPageState extends State<BookingsPage>{
 Future<void> createBooking(BuildContext c)async{
  final customers=await StoreDb.instance.rows('customers');final products=await StoreDb.instance.rows('products',where:'archived=0');if(!c.mounted)return;
  if(customers.isEmpty||products.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add at least one customer and one product first.')));return;}
  int customerId=customers.first['id'] as int,productId=products.first['id'] as int;String unit='crate';final qty=TextEditingController(text:'1'),price=TextEditingController(text:(products.first['crate_price'] as num).toString()),date=TextEditingController(text:dayKey()),deposit=TextEditingController(text:'0'),notes=TextEditingController();
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New booking'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:customers.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v)=>setD(()=>customerId=v!)),
   DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Product'),items:products.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){setD(()=>productId=v!);price.text=products.firstWhere((x)=>x['id']==v)['crate_price'].toString();}),
   DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Unit'),items:const ['bottle','pack','crate'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>unit=v??'crate'),
   TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Unit price (₦)')),
   TextField(controller:date,decoration:const InputDecoration(labelText:'Required date (YYYY-MM-DD)')),
   TextField(controller:deposit,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Deposit received (₦)')),
   TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes'))
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{final q=double.parse(qty.text),p=double.parse(price.text),d=double.parse(deposit.text);final total=q*p;if(d<0||d>total)throw Exception('Deposit cannot exceed booking total.');final ref='BKG-'+DateTime.now().millisecondsSinceEpoch.toString();final id=await StoreDb.instance.db.insert('bookings',{'customer_id':customerId,'ref':ref,'required_date':date.text,'status':'Pending','total':total,'deposit':d,'notes':notes.text,'created_at':stamp()});await StoreDb.instance.db.insert('booking_items',{'booking_id':id,'product_id':productId,'qty':q,'unit':unit,'unit_price':p});if(ctx.mounted)Navigator.pop(ctx);if(c.mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save booking'))]));
  qty.dispose();price.dispose();date.dispose();deposit.dispose();notes.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Bookings',action:FilledButton.icon(onPressed:()=>createBooking(c),icon:const Icon(Icons.add),label:const Text('New booking')),child:DataList(future:StoreDb.instance.rows('bookings'),emptyText:'No bookings yet.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.event_available),title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text('Customer #'+r['customer_id'].toString()+' · Due '+r['required_date'].toString()+' · Deposit '+money.format(r['deposit'])),trailing:PopupMenuButton<String>(onSelected:(v)async{try{if(v=='Collected'){await StoreDb.instance.fulfillBooking(r['id'] as int);}else{await StoreDb.instance.db.update('bookings',{'status':v},where:'id=?',whereArgs:[r['id']]);}if(c.mounted)setState((){});}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(e.toString())));}},itemBuilder:(_)=>['Pending','Confirmed','Ready','Collected','Cancelled'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList())))));
 }
}
class RequestsPage extends StatefulWidget{const RequestsPage({super.key});@override State<RequestsPage>createState()=>_RequestsPageState();}
class _RequestsPageState extends State<RequestsPage>{
 Future<void> createRequest(BuildContext c)async{
  final customers=await StoreDb.instance.rows('customers');if(!c.mounted)return;if(customers.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add a customer first.')));return;}
  int customerId=customers.first['id'] as int;final product=TextEditingController(),qty=TextEditingController(text:'1'),unit=TextEditingController(text:'crate'),date=TextEditingController(),notes=TextEditingController();
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New product request'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:customers.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v)=>setD(()=>customerId=v!)),
   TextField(controller:product,decoration:const InputDecoration(labelText:'Requested drink / product')),
   TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:unit,decoration:const InputDecoration(labelText:'Unit (bottle / pack / crate)')),
   TextField(controller:date,decoration:const InputDecoration(labelText:'Required date (optional)')),
   TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes'))
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{if(product.text.trim().isEmpty)throw Exception('Enter the requested product.');final q=double.parse(qty.text);if(q<=0)throw Exception('Quantity must be positive.');final ref='REQ-'+DateTime.now().millisecondsSinceEpoch.toString();final id=await StoreDb.instance.db.insert('requests',{'customer_id':customerId,'ref':ref,'required_date':date.text,'status':'Pending','notes':notes.text,'created_at':stamp()});await StoreDb.instance.db.insert('request_items',{'request_id':id,'product_name':product.text.trim(),'qty':q,'unit':unit.text.trim()});if(ctx.mounted)Navigator.pop(ctx);if(c.mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save request'))]));
  product.dispose();qty.dispose();unit.dispose();date.dispose();notes.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Customer requests',action:FilledButton.icon(onPressed:()=>createRequest(c),icon:const Icon(Icons.add),label:const Text('New request')),child:DataList(future:StoreDb.instance.rows('requests'),emptyText:'No requests recorded.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.assignment_outlined),title:Text(r['ref'].toString()+' · Customer #'+r['customer_id'].toString()),subtitle:Text(r['notes'].toString()+' · '+r['required_date'].toString()),trailing:PopupMenuButton<String>(onSelected:(v)async{await StoreDb.instance.db.update('requests',{'status':v},where:'id=?',whereArgs:[r['id']]);if(c.mounted)setState((){});},itemBuilder:(_)=>['Pending','Approved','Rejected','Converted'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList())))));
 }
}
class DebtsPage extends StatefulWidget{const DebtsPage({super.key});@override State<DebtsPage>createState()=>_DebtsPageState();}
class _DebtsPageState extends State<DebtsPage>{@override Widget build(BuildContext c)=>PageShell(title:'Customer debts',child:DataList(future:StoreDb.instance.rows('sales',where:'balance>0 AND status!=?',args:['reversed']),emptyText:'No outstanding money debts.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.account_balance_wallet,color:Colors.orange),title:Text('${r['ref']} · ${money.format(r['balance'])}'),subtitle:Text('Customer #${r['customer_id']??'Walk-in'} · ${r['created_at']}'),trailing:IconButton(icon:const Icon(Icons.add_card),onPressed:()=>showForm(c,'Receive repayment',[const FormFieldSpec('amount','Amount received (₦)',number:true),const FormFieldSpec('method','Method: Cash / Transfer / POS')],(v)async{await StoreDb.instance.addPayment(r['id'] as int,r['customer_id'] as int?,double.parse(v['amount']!),v['method']!);setState((){});}))))));}
class ExpensesPage extends StatefulWidget{const ExpensesPage({super.key});@override State<ExpensesPage>createState()=>_ExpensesPageState();}
class _ExpensesPageState extends State<ExpensesPage>{@override Widget build(BuildContext c)=>PageShell(title:'Expenses',action:IconButton.filled(onPressed:()=>showForm(c,'Record expense',[const FormFieldSpec('category','Category'),const FormFieldSpec('amount','Amount (₦)',number:true,prefix:'₦'),const FormFieldSpec('note','Description',required:false)],(v)async{await StoreDb.instance.addExpense(v['category']!,double.parse(v['amount']!),v['note']??'');setState((){});}),icon:const Icon(Icons.add)),child:DataList(future:StoreDb.instance.rows('expenses'),emptyText:'No expenses recorded.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.receipt_long),title:Text('${r['category']} · ${money.format(r['amount'])}'),subtitle:Text('${r['note']??''} · ${r['created_at']}')))));}
class ReportsPage extends StatefulWidget{const ReportsPage({super.key});@override State<ReportsPage>createState()=>_ReportsPageState();}
class _ReportsPageState extends State<ReportsPage>{
 String range='Today';Map<String,double>d={};bool loading=true;
 @override void initState(){super.initState();load();}
 Future<void>load()async{
  setState(()=>loading=true);final now=DateTime.now();DateTime? start;
  if(range=='Today')start=DateTime(now.year,now.month,now.day);
  if(range=='7 days')start=now.subtract(const Duration(days:7));
  if(range=='This month')start=DateTime(now.year,now.month,1);
  final where=start==null?'':' AND created_at >= ?';final args=start==null?<Object?>[]:[DateFormat('yyyy-MM-dd HH:mm:ss').format(start)];
  final sales=await StoreDb.instance.db.rawQuery("SELECT COALESCE(SUM(total),0) sales,COALESCE(SUM(paid),0) paid,COALESCE(SUM(balance),0) debt,COALESCE(SUM(total-paid),0) outstanding FROM sales WHERE status!='reversed'"+where,args);
  final expenses=await StoreDb.instance.db.rawQuery("SELECT COALESCE(SUM(amount),0) amount FROM expenses WHERE 1=1"+where,args);
  final cost=await StoreDb.instance.db.rawQuery("SELECT COALESCE(SUM(si.cost_total),0) amount FROM sale_items si JOIN sales s ON s.id=si.sale_id WHERE s.status!='reversed'"+(start==null?'':' AND s.created_at >= ?'),args);
  if(mounted)setState(()=>{d={'sales':(sales.first['sales'] as num).toDouble(),'paid':(sales.first['paid'] as num).toDouble(),'debt':(sales.first['debt'] as num).toDouble(),'expenses':(expenses.first['amount'] as num).toDouble(),'cost':(cost.first['amount'] as num).toDouble()},loading=false});
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Reports & performance',action:IconButton(onPressed:load,icon:const Icon(Icons.refresh)),child:ListView(children:[
 Card(child:Padding(padding:const EdgeInsets.all(12),child:DropdownButtonFormField<String>(value:range,decoration:const InputDecoration(labelText:'Reporting period'),items:const ['Today','7 days','This month','All time'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v){if(v!=null){setState(()=>range=v);load();}}))),
 if(loading)const LinearProgressIndicator() else Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(range.toUpperCase(),style:const TextStyle(fontWeight:FontWeight.bold,letterSpacing:1)),const SizedBox(height:12),reportRow('Sales value',money.format(d['sales']??0)),reportRow('Cash received',money.format(d['paid']??0)),reportRow('Customer debt',money.format(d['debt']??0)),reportRow('Cost of goods sold',money.format(d['cost']??0)),reportRow('Expenses',money.format(d['expenses']??0)),const Divider(),reportRow('Estimated net profit',money.format((d['sales']??0)-(d['cost']??0)-(d['expenses']??0)),bold:true),reportRow('Cash after expenses',money.format((d['paid']??0)-(d['expenses']??0)),bold:true)]))),
 const SizedBox(height:12),Card(child:ListTile(leading:const Icon(Icons.backup),title:const Text('Create local backup'),subtitle:const Text('Save a timestamped database copy'),onTap:()async{await StoreDb.instance.backup();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Backup saved in Recovery Backups.')));})),Card(child:ListTile(leading:const Icon(Icons.history),title:const Text('Recent activity'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const ActivityPage()))))
 ]));
}
Widget reportRow(String a,String b,{bool bold=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Expanded(child:Text(a)),Text(b,style:TextStyle(fontWeight:bold?FontWeight.w900:FontWeight.w600))]));
class ActivityPage extends StatelessWidget{const ActivityPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Activity history')),body:Padding(padding:const EdgeInsets.all(16),child:DataList(future:StoreDb.instance.rows('activity'),emptyText:'No activity yet.',builder:(c,r)=>Card(child:ListTile(title:Text('${r['action']}'),subtitle:Text('${r['details']} · ${r['created_at']}'))))));}
class SettingsPage extends StatelessWidget{const SettingsPage({super.key,required this.onTheme,required this.onAccent,required this.mode,required this.accent});final ValueChanged<ThemeMode>onTheme;final ValueChanged<Color>onAccent;final ThemeMode mode;final Color accent;@override Widget build(BuildContext c)=>PageShell(title:'Settings',child:ListView(children:[Card(child:ListTile(leading:const Icon(Icons.store),title:const Text('Business profile'),subtitle:const Text('Store identity and receipt details'),onTap:()=>showForm(c,'Business profile',[const FormFieldSpec('name','Store name',initial:'My Drink Store'),const FormFieldSpec('phone','Phone',required:false),const FormFieldSpec('address','Address',required:false)],(v)async{for(final e in v.entries){await StoreDb.instance.db.insert('settings',{'key':'business_${e.key}','value':e.value},conflictAlgorithm:ConflictAlgorithm.replace);}}))),Card(child:SwitchListTile(value:mode==ThemeMode.dark,title:const Text('Dark appearance'),secondary:const Icon(Icons.dark_mode),onChanged:(v)=>onTheme(v?ThemeMode.dark:ThemeMode.light))),Card(child:ListTile(leading:const Icon(Icons.palette),title:const Text('Accent colour'),subtitle:const Text('Blue · Cyan · Purple · Green'),onTap:()=>showDialog(context:c,builder:(ctx)=>AlertDialog(title:const Text('Choose accent'),content:Wrap(spacing:12,children:[blue,cyan,Colors.deepPurple,Colors.teal,Colors.orange].map((x)=>InkWell(onTap:(){onAccent(x);Navigator.pop(ctx);},child:CircleAvatar(backgroundColor:x))).toList()))))),Card(child:ListTile(leading:const Icon(Icons.backup),title:const Text('Back up database now'),onTap:()async{await StoreDb.instance.backup();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Local backup completed.')));})),Card(child:ListTile(leading:const Icon(Icons.restore),title:const Text('Restore database backup'),subtitle:const Text('Replace current data with a verified backup file'),onTap:()async{try{final result=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['db'],withData:false);final path=result?.files.single.path;if(path==null)return;final ok=await showDialog<bool>(context:c,builder:(ctx)=>AlertDialog(title:const Text('Restore backup?'),content:const Text('This replaces the current database. Create a backup first if you need to keep the current data.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Restore'))]));if(ok==true){await StoreDb.instance.restoreBackup(path);if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Backup restored successfully.')));}}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('Restore failed: '+e.toString())));}})),const Padding(padding:EdgeInsets.all(16),child:Text('CHESSE Drink Store Manager v1.0.0\nPowered by CHESSE Digital Solutions',textAlign:TextAlign.center))]));}
).hasMatch(value)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('PIN must contain exactly 6 digits.')));return;}
  final hash=sha256.convert(utf8.encode(value)).toString();
  if(setup){if(confirm.text.trim()!=value){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('PIN confirmation does not match.')));return;}final p=await SharedPreferences.getInstance();await p.setString('admin_pin_sha256',hash);saved=hash;if(mounted){setState(()=>setup=false);Navigator.of(context).pushReplacement(MaterialPageRoute(builder:(_)=>MaterialApp(home:widget.child,debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:blue),useMaterial3:true))));}return;}
  if(hash==saved){if(mounted)setState(()=>setup=false);Navigator.of(context).pushReplacement(MaterialPageRoute(builder:(_)=>MaterialApp(home:widget.child,debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:blue),useMaterial3:true))));}
  else{pin.clear();ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Incorrect PIN.')));}
 }
 @override Widget build(BuildContext c){if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));return Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(28),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:360),child:Column(mainAxisSize:MainAxisSize.min,children:[
 Container(width:76,height:76,decoration:BoxDecoration(gradient:const LinearGradient(colors:[blue,cyan]),borderRadius:BorderRadius.circular(24)),child:const Icon(Icons.local_drink,color:Colors.white,size:38)),
 const SizedBox(height:20),const Text('CHESSE DRINK STORE',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,letterSpacing:1)),const SizedBox(height:8),Text(setup?'Create your administrator PIN':'Enter administrator PIN',style:const TextStyle(color:Colors.grey)),
 const SizedBox(height:22),TextField(controller:pin,keyboardType:TextInputType.number,maxLength:6,obscureText:!visible,decoration:InputDecoration(labelText:'6-digit PIN',counterText:'',border:const OutlineInputBorder(),suffixIcon:IconButton(onPressed:()=>setState(()=>visible=!visible),icon:Icon(visible?Icons.visibility_off:Icons.visibility)))),
 if(setup)TextField(controller:confirm,keyboardType:TextInputType.number,maxLength:6,obscureText:true,decoration:const InputDecoration(labelText:'Confirm PIN',counterText:'',border:OutlineInputBorder())),
 const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton(onPressed:submit,child:Text(setup?'Set PIN':'Unlock'))),const SizedBox(height:12),const Text('Your PIN is stored on this device.',style:TextStyle(fontSize:11,color:Colors.grey))
 ])))));
 }
 @override void dispose(){pin.dispose();confirm.dispose();super.dispose();}
}

class ChesseDrinkApp extends StatefulWidget {
  const ChesseDrinkApp({super.key});
  @override State<ChesseDrinkApp> createState() => _ChesseDrinkAppState();
}
class _ChesseDrinkAppState extends State<ChesseDrinkApp> {
  ThemeMode mode = ThemeMode.light;
  Color accent = blue;
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'CHESSE Drink Store Manager',
    themeMode: mode,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF4F7FC), cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))))),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark), useMaterial3: true),
    home: PinGate(child: StoreHome(onTheme: (v) => setState(() => mode = v), onAccent: (v) => setState(() => accent = v), mode: mode, accent: accent)),
  );
}

class StoreDb {
  StoreDb._(); static final instance = StoreDb._(); Database? _db;
  Future<void> init() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'CHESSE Drink Store Manager'));
    await dir.create(recursive: true);
    _db = await openDatabase(p.join(dir.path, 'chesse_drink_store.db'), version: 1, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE customers(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,phone TEXT,address TEXT,category TEXT,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,brand TEXT,category TEXT,unit TEXT NOT NULL DEFAULT 'crate',bottles_per_pack INTEGER NOT NULL DEFAULT 1,packs_per_crate INTEGER NOT NULL DEFAULT 1,stock_bottles INTEGER NOT NULL DEFAULT 0,cost_price REAL NOT NULL DEFAULT 0,sell_price REAL NOT NULL DEFAULT 0,crate_price REAL NOT NULL DEFAULT 0,low_stock INTEGER NOT NULL DEFAULT 0,archived INTEGER NOT NULL DEFAULT 0)''');
      await db.execute('''CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,ref TEXT UNIQUE NOT NULL,customer_id INTEGER,total REAL NOT NULL,paid REAL NOT NULL,balance REAL NOT NULL,status TEXT NOT NULL,created_at TEXT NOT NULL,notes TEXT)''');
      await db.execute('''CREATE TABLE sale_items(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,product_id INTEGER NOT NULL,qty REAL NOT NULL,unit TEXT NOT NULL,unit_price REAL NOT NULL,line_total REAL NOT NULL,cost_total REAL NOT NULL)''');
      await db.execute('''CREATE TABLE payments(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,customer_id INTEGER,amount REAL NOT NULL,method TEXT NOT NULL,reference TEXT UNIQUE NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE crate_ledger(id INTEGER PRIMARY KEY AUTOINCREMENT,customer_id INTEGER,crate_type TEXT NOT NULL,qty INTEGER NOT NULL,kind TEXT NOT NULL,value REAL NOT NULL DEFAULT 0,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE bookings(id INTEGER PRIMARY KEY AUTOINCREMENT,customer_id INTEGER NOT NULL,ref TEXT UNIQUE NOT NULL,required_date TEXT NOT NULL,status TEXT NOT NULL,total REAL NOT NULL,deposit REAL NOT NULL DEFAULT 0,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE booking_items(id INTEGER PRIMARY KEY AUTOINCREMENT,booking_id INTEGER NOT NULL,product_id INTEGER NOT NULL,qty REAL NOT NULL,unit TEXT NOT NULL,unit_price REAL NOT NULL)''');
      await db.execute('''CREATE TABLE requests(id INTEGER PRIMARY KEY AUTOINCREMENT,customer_id INTEGER NOT NULL,ref TEXT UNIQUE NOT NULL,required_date TEXT,status TEXT NOT NULL,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE request_items(id INTEGER PRIMARY KEY AUTOINCREMENT,request_id INTEGER NOT NULL,product_name TEXT NOT NULL,qty REAL NOT NULL,unit TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE expenses(id INTEGER PRIMARY KEY AUTOINCREMENT,category TEXT NOT NULL,amount REAL NOT NULL,note TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE stock_movements(id INTEGER PRIMARY KEY AUTOINCREMENT,product_id INTEGER NOT NULL,qty_bottles INTEGER NOT NULL,kind TEXT NOT NULL,reference TEXT,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE activity(id INTEGER PRIMARY KEY AUTOINCREMENT,action TEXT NOT NULL,details TEXT,created_at TEXT NOT NULL)''');
      await db.insert('settings', {'key':'store_name','value':'My Drink Store'});
      await db.insert('settings', {'key':'currency','value':'NGN'});
    });
  }
  Database get db => _db!;
  Future<List<Map<String,Object?>>> rows(String table,{String? where,List<Object?>? args,String order='id DESC'}) => db.query(table,where:where,whereArgs:args,orderBy:order);
  Future<int> addCustomer(Map<String,Object?> v) async { final id=await db.insert('customers',{...v,'created_at':stamp()}); await log('Customer created',v['name'].toString()); return id; }
  Future<int> addProduct(Map<String,Object?> v) async { final id=await db.insert('products',v); await log('Product created',v['name'].toString()); return id; }
  Future<void> log(String a,String d) => db.insert('activity',{'action':a,'details':d,'created_at':stamp()});
  Future<Map<String,double>> summary() async {
    final now=dayKey();
    final s=await db.rawQuery("SELECT COALESCE(SUM(total),0) sales,COALESCE(SUM(paid),0) paid,COALESCE(SUM(balance),0) debt FROM sales WHERE substr(created_at,1,10)=? AND status!='reversed'",[now]);
    final e=await db.rawQuery("SELECT COALESCE(SUM(amount),0) amount FROM expenses WHERE substr(created_at,1,10)=?",[now]);
    final c=await db.rawQuery("SELECT COALESCE(SUM(CASE WHEN kind IN ('issued','owed') THEN qty WHEN kind IN ('returned','settled') THEN -qty ELSE 0 END),0) qty FROM crate_ledger");
    final b=await db.rawQuery("SELECT COUNT(*) n FROM bookings WHERE status IN ('Pending','Confirmed','Ready')");
    final r=await db.rawQuery("SELECT COUNT(*) n FROM requests WHERE status IN ('Pending','Approved')");
    final pdt=await db.rawQuery("SELECT COUNT(*) n FROM products WHERE archived=0");
    return {'sales':(s.first['sales'] as num).toDouble(),'paid':(s.first['paid'] as num).toDouble(),'debt':(s.first['debt'] as num).toDouble(),'expenses':(e.first['amount'] as num).toDouble(),'crateDebt':(c.first['qty'] as num).toDouble(),'bookings':(b.first['n'] as num).toDouble(),'requests':(r.first['n'] as num).toDouble(),'products':(pdt.first['n'] as num).toDouble()};
  }
  Future<void> recordSale({required int? customerId,required List<CartLine> lines,required double paid,required String method}) async {
    if(lines.isEmpty) throw Exception('Add at least one product.');
    await db.transaction((txn) async {
      double total=0; for(final l in lines){total+=l.qty*l.price;}
      if(paid<0||paid>total) throw Exception('Payment must be between zero and the sale total.');
      final ref='SAL-${DateTime.now().millisecondsSinceEpoch}';
      final saleId=await txn.insert('sales',{'ref':ref,'customer_id':customerId,'total':total,'paid':paid,'balance':total-paid,'status':'completed','created_at':stamp()});
      for(final l in lines){
        final pr=(await txn.query('products',where:'id=?',whereArgs:[l.productId],limit:1)).first;
        final factor=l.unit=='crate'?(pr['bottles_per_pack'] as int)*(pr['packs_per_crate'] as int):l.unit=='pack'?(pr['bottles_per_pack'] as int):1;
        final bottles=(l.qty*factor).round(); final stock=pr['stock_bottles'] as int;
        if(stock<bottles) throw Exception('Insufficient stock for ${pr['name']}. Available: $stock bottles.');
        await txn.update('products',{'stock_bottles':stock-bottles},where:'id=?',whereArgs:[l.productId]);
        await txn.insert('sale_items',{'sale_id':saleId,'product_id':l.productId,'qty':l.qty,'unit':l.unit,'unit_price':l.price,'line_total':l.qty*l.price,'cost_total':l.qty*(pr['cost_price'] as num).toDouble()*factor});
        await txn.insert('stock_movements',{'product_id':l.productId,'qty_bottles':-bottles,'kind':'sale','reference':ref,'created_at':stamp()});
      }
      if(paid>0) await txn.insert('payments',{'sale_id':saleId,'customer_id':customerId,'amount':paid,'method':method,'reference':'PAY-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
    });
    await log('Sale recorded','Payment: ${money.format(paid)}');
  }
  Future<void> addPayment(int saleId,int? customerId,double amount,String method) async => db.transaction((txn) async {
    final s=(await txn.query('sales',where:'id=?',whereArgs:[saleId])).first; final bal=(s['balance'] as num).toDouble();
    if(amount<=0||amount>bal) throw Exception('Payment exceeds outstanding balance.');
    await txn.insert('payments',{'sale_id':saleId,'customer_id':customerId,'amount':amount,'method':method,'reference':'PAY-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
    await txn.update('sales',{'paid':(s['paid'] as num).toDouble()+amount,'balance':bal-amount,'status':bal-amount<0.01?'paid':'partial'},where:'id=?',whereArgs:[saleId]);
  });
  Future<void> addCrate({int? customerId,required String type,required int qty,required String kind,double value=0,String? note}) async {
    if(customerId==null) throw Exception('Select a customer for every crate movement.');
    if(type.trim().isEmpty || qty<=0) throw Exception('Enter a crate type and a positive quantity.');
    final movement=kind.toLowerCase().trim();
    if(!['issued','owed','returned','settled','charge'].contains(movement)) throw Exception('Use issued, owed, returned, settled, or charge.');
    await db.transaction((txn) async {
      final rows=await txn.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind) IN ('issued','owed','charge') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END),0) balance FROM crate_ledger WHERE customer_id=? AND lower(crate_type)=lower(?)",[customerId,type.trim()]);
      final balance=(rows.first['balance'] as num).toInt();
      if(['returned','settled'].contains(movement) && qty>balance) throw Exception('Cannot settle more crates than owed. Current balance: $balance.');
      await txn.insert('crate_ledger',{'customer_id':customerId,'crate_type':type.trim(),'qty':qty,'kind':movement,'value':value,'created_at':stamp(),'note':note});
      await txn.insert('activity',{'action':'Crate movement','details':'Customer #$customerId · $movement · $qty × $type','created_at':stamp()});
    });
  }
  Future<List<Map<String,Object?>>> crateBalances() async => db.rawQuery("SELECT c.id customer_id,c.name customer_name,l.crate_type,SUM(CASE WHEN lower(l.kind) IN ('issued','owed','charge') THEN l.qty WHEN lower(l.kind) IN ('returned','settled') THEN -l.qty ELSE 0 END) balance,MAX(l.created_at) updated_at FROM crate_ledger l LEFT JOIN customers c ON c.id=l.customer_id GROUP BY l.customer_id,lower(l.crate_type) HAVING balance>0 ORDER BY c.name,l.crate_type");
  Future<List<Map<String,Object?>>> customerStatement(int customerId) async => db.rawQuery("SELECT s.id,s.ref,s.total,s.paid,s.balance,s.status,s.created_at FROM sales s WHERE s.customer_id=? ORDER BY s.id DESC",[customerId]);
  Future<void> fulfillBooking(int bookingId) async {
    await db.transaction((txn) async {
      final booking=(await txn.query('bookings',where:'id=?',whereArgs:[bookingId],limit:1)).first;
      if(['Collected','Cancelled'].contains(booking['status'])) throw Exception('This booking cannot be fulfilled again.');
      final items=await txn.query('booking_items',where:'booking_id=?',whereArgs:[bookingId]);
      if(items.isEmpty) throw Exception('This booking has no product lines.');
      final ref=booking['ref'].toString();
      final total=(booking['total'] as num).toDouble();
      final deposit=(booking['deposit'] as num).toDouble();
      if(deposit<0||deposit>total) throw Exception('Booking deposit is invalid.');
      final saleId=await txn.insert('sales',{'ref':'FUL-$ref','customer_id':booking['customer_id'],'total':total,'paid':deposit,'balance':total-deposit,'status':deposit>=total?'paid':'completed','created_at':stamp(),'notes':'Fulfilled booking $ref'});
      for(final item in items){
        final product=(await txn.query('products',where:'id=?',whereArgs:[item['product_id']])).first;
        final factor=item['unit']=='crate'?(product['bottles_per_pack'] as int)*(product['packs_per_crate'] as int):item['unit']=='pack'?(product['bottles_per_pack'] as int):1;
        final bottles=((item['qty'] as num)*factor).round();
        final stock=product['stock_bottles'] as int;
        if(stock<bottles) throw Exception('Insufficient stock to fulfil '+product['name'].toString()+'.');
        final line=(item['qty'] as num).toDouble()*(item['unit_price'] as num).toDouble();
        await txn.update('products',{'stock_bottles':stock-bottles},where:'id=?',whereArgs:[item['product_id']]);
        await txn.insert('sale_items',{'sale_id':saleId,'product_id':item['product_id'],'qty':item['qty'],'unit':item['unit'],'unit_price':item['unit_price'],'line_total':line,'cost_total':(item['qty'] as num).toDouble()*(product['cost_price'] as num).toDouble()*factor});
        await txn.insert('stock_movements',{'product_id':item['product_id'],'qty_bottles':-bottles,'kind':'booking_fulfilment','reference':ref,'created_at':stamp()});
      }
      if(deposit>0) await txn.insert('payments',{'sale_id':saleId,'customer_id':booking['customer_id'],'amount':deposit,'method':'Deposit','reference':'DEP-'+DateTime.now().microsecondsSinceEpoch,'created_at':stamp(),'note':'Booking deposit'});
      await txn.update('bookings',{'status':'Collected'},where:'id=?',whereArgs:[bookingId]);
      await txn.insert('activity',{'action':'Booking fulfilled','details':ref,'created_at':stamp()});
    });
  }
  Future<void> addExpense(String category,double amount,String note) async { if(amount<=0) throw Exception('Enter a valid amount.'); await db.insert('expenses',{'category':category,'amount':amount,'note':note,'created_at':stamp()}); await log('Expense recorded','$category · ${money.format(amount)}'); }
  Future<void> backup() async {
    final root=await getApplicationDocumentsDirectory(); final source=File(p.join(root.path,'CHESSE Drink Store Manager','chesse_drink_store.db'));
    final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Recovery Backups')); await dir.create(recursive:true);
    await source.copy(p.join(dir.path,'backup_${DateTime.now().millisecondsSinceEpoch}.db'));
  }
}

class CartLine { CartLine(this.productId,this.name,this.qty,this.unit,this.price); final int productId; final String name; final double qty; final String unit; final double price; }

class StoreHome extends StatefulWidget {
  const StoreHome({super.key,required this.onTheme,required this.onAccent,required this.mode,required this.accent});
  final ValueChanged<ThemeMode> onTheme; final ValueChanged<Color> onAccent; final ThemeMode mode; final Color accent;
  @override State<StoreHome> createState()=>_StoreHomeState();
}
class _StoreHomeState extends State<StoreHome> {
  int index=0; int refresh=0;
  final pages=['Overview','Sales','Customers','Inventory','Crates','Bookings','Requests','Debts','Expenses','Reports','Settings'];
  void reload(){setState(()=>refresh++);}
  @override Widget build(BuildContext context){
    final bodies=<Widget>[Dashboard(key:ValueKey(refresh),onNavigate:(i)=>setState(()=>index=i)),SalesPage(key:ValueKey('s$refresh'),onDone:reload),CustomersPage(key:ValueKey('c$refresh')),InventoryPage(key:ValueKey('i$refresh')),CratesPage(key:ValueKey('cr$refresh')),BookingsPage(key:ValueKey('b$refresh')),RequestsPage(key:ValueKey('r$refresh')),DebtsPage(key:ValueKey('d$refresh')),ExpensesPage(key:ValueKey('e$refresh')),ReportsPage(key:ValueKey('rp$refresh')),SettingsPage(onTheme:widget.onTheme,onAccent:widget.onAccent,mode:widget.mode,accent:widget.accent)];
    return Scaffold(appBar:AppBar(title:Row(children:[Container(width:34,height:34,decoration:BoxDecoration(gradient:const LinearGradient(colors:[blue,cyan]),borderRadius:BorderRadius.circular(11)),child:const Icon(Icons.local_drink,color:Colors.white)),const SizedBox(width:10),Expanded(child:Text('CHESSE  /  ${pages[index]}',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))) ]),actions:[IconButton(tooltip:'Refresh',onPressed:reload,icon:const Icon(Icons.refresh))]),drawer:Drawer(child:SafeArea(child:Column(children:[const SizedBox(height:18),const Text('CHESSE',style:TextStyle(fontSize:26,fontWeight:FontWeight.w900,letterSpacing:2)),const Text('DRINK STORE MANAGER',style:TextStyle(fontSize:10,letterSpacing:1.5)),const SizedBox(height:18),const Divider(),Expanded(child:ListView.builder(itemCount:pages.length,itemBuilder:(c,i)=>ListTile(selected:index==i,leading:Icon(_icons[i]),title:Text(pages[i]),onTap:(){setState(()=>index=i);Navigator.pop(context);}))),const Padding(padding:EdgeInsets.all(16),child:Text('Powered by CHESSE Digital Solutions',style:TextStyle(fontSize:11,color:Colors.grey)))]))),body:SafeArea(child:bodies[index]),bottomNavigationBar:NavigationBar(selectedIndex:index<5?index:0,onDestinationSelected:(v)=>setState(()=>index=v),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Home'),NavigationDestination(icon:Icon(Icons.point_of_sale),label:'Sales'),NavigationDestination(icon:Icon(Icons.people_outline),label:'Customers'),NavigationDestination(icon:Icon(Icons.inventory_2_outlined),label:'Stock'),NavigationDestination(icon:Icon(Icons.more_horiz),label:'More')]),floatingActionButton:index==1?FloatingActionButton.extended(onPressed:()=>setState(()=>index=1),icon:const Icon(Icons.add),label:const Text('New sale')):null);
  }
  static const _icons=[Icons.dashboard,Icons.point_of_sale,Icons.people,Icons.inventory,Icons.all_inbox,Icons.event,Icons.assignment,Icons.money_off,Icons.receipt_long,Icons.analytics,Icons.settings];
}

class PageShell extends StatelessWidget { const PageShell({super.key,required this.title,required this.child,this.action}); final String title; final Widget child; final Widget? action; @override Widget build(BuildContext c)=>Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(title,style:Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800))),if(action!=null) action!]),const SizedBox(height:14),Expanded(child:child)])); }
class Dashboard extends StatefulWidget { const Dashboard({super.key,required this.onNavigate}); final ValueChanged<int> onNavigate; @override State<Dashboard> createState()=>_DashboardState(); }
class _DashboardState extends State<Dashboard>{Map<String,double> data={}; @override void initState(){super.initState();load();} Future<void> load()async{final v=await StoreDb.instance.summary();if(mounted)setState(()=>data=v);} Widget tile(String label,String value,IconData icon,{Color? color})=>Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:color??blue),const SizedBox(height:12),Text(value,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:19)),Text(label,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:12))]))); @override Widget build(BuildContext c)=>RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(16),children:[Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[navy,blue]),borderRadius:BorderRadius.circular(22)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('BUSINESS OVERVIEW',style:TextStyle(color:Colors.white70,letterSpacing:1.4,fontSize:11)),SizedBox(height:7),Text('Know your numbers.\nRun your store better.',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w800)),SizedBox(height:8),Text('Offline business control, powered by CHESSE.',style:TextStyle(color:Colors.white70))])),const SizedBox(height:15),GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1.55,children:[tile("Today's sales",money.format(data['sales']??0),Icons.trending_up),tile('Cash received',money.format(data['paid']??0),Icons.payments),tile('Customer debt',money.format(data['debt']??0),Icons.account_balance_wallet,color:Colors.orange),tile('Crates owed','${(data['crateDebt']??0).toInt()} crates',Icons.inventory_2),tile("Today's expenses",money.format(data['expenses']??0),Icons.receipt),tile('Pending bookings','${(data['bookings']??0).toInt()}',Icons.event),tile('Pending requests','${(data['requests']??0).toInt()}',Icons.assignment),tile('Active products','${(data['products']??0).toInt()}',Icons.local_drink)]),const SizedBox(height:12),Text('Quick access',style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:8),Wrap(spacing:8,runSpacing:8,children:[('New sale',1,Icons.add_shopping_cart),('Add customer',2,Icons.person_add),('Add product',3,Icons.add_box),('Crate record',4,Icons.all_inbox),('Bookings',5,Icons.calendar_month),('Reports',9,Icons.bar_chart)].map((e)=>ActionChip(avatar:Icon(e.$3,size:17),label:Text(e.$1),onPressed:()=>widget.onNavigate(e.$2))).toList()),const SizedBox(height:20),const Center(child:Text('Powered by CHESSE Digital Solutions',style:TextStyle(color:Colors.grey,fontSize:11)))]));}

Future<void> showForm(BuildContext context,String title,List<FormFieldSpec> fields,Future<void> Function(Map<String,String>) save) async {
 final ctrls={for(final f in fields) f.key:TextEditingController(text:f.initial)};
 final form=GlobalKey<FormState>();
 await showDialog(context:context,builder:(ctx)=>AlertDialog(
  title:Text(title),
  content:Form(key:form,child:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:fields.map((f)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:ctrls[f.key],keyboardType:f.number?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,decoration:InputDecoration(labelText:f.label,border:const OutlineInputBorder(),prefixText:f.prefix),validator:f.required?(v)=>v==null||v.trim().isEmpty?'Required':null:null))).toList())))),
  actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{if(!form.currentState!.validate())return;try{await save({for(final e in ctrls.entries)e.key:e.value.text.trim()});if(ctx.mounted)Navigator.pop(ctx);}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save'))]
 ));
 for(final c in ctrls.values){c.dispose();}
}
class FormFieldSpec{const FormFieldSpec(this.key,this.label,{this.required=true,this.number=false,this.prefix,this.initial=''});final String key,label;final bool required,number;final String? prefix,initial;}
Widget empty(String text)=>Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.inbox_outlined,size:42,color:Colors.grey),const SizedBox(height:8),Text(text,style:const TextStyle(color:Colors.grey))]));
class DataList extends StatelessWidget{const DataList({super.key,required this.future,required this.builder,required this.emptyText});final Future<List<Map<String,Object?>>> future;final Widget Function(BuildContext,Map<String,Object?>) builder;final String emptyText;@override Widget build(BuildContext c)=>FutureBuilder(future:future,builder:(c,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text('Error: ${s.error}'));final rows=s.data??[];if(rows.isEmpty)return empty(emptyText);return ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const SizedBox(height:8),itemBuilder:(c,i)=>builder(c,rows[i]));});}

class CustomersPage extends StatefulWidget{const CustomersPage({super.key});@override State<CustomersPage>createState()=>_CustomersPageState();}
class _CustomersPageState extends State<CustomersPage>{
 String query='';
 @override Widget build(BuildContext c)=>PageShell(title:'Customers',action:IconButton.filled(onPressed:()=>showForm(c,'Add customer',[const FormFieldSpec('name','Customer name'),const FormFieldSpec('phone','Phone number',required:false),const FormFieldSpec('address','Address',required:false),const FormFieldSpec('category','Category',required:false,initial:'Regular'),const FormFieldSpec('notes','Notes',required:false)],(v)async{await StoreDb.instance.addCustomer(v);setState((){});}),icon:const Icon(Icons.add)),child:Column(children:[
 TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search name or phone',border:OutlineInputBorder()),onChanged:(v)=>setState(()=>query=v)),
 const SizedBox(height:10),Expanded(child:FutureBuilder(future:StoreDb.instance.rows('customers'),builder:(c,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());final all=s.data??[];final list=all.where((r)=>(r['name'].toString()+' '+(r['phone']??'').toString()).toLowerCase().contains(query.toLowerCase())).toList();if(list.isEmpty)return empty('No matching customers.');return ListView.separated(itemCount:list.length,separatorBuilder:(_,__)=>const SizedBox(height:7),itemBuilder:(c,i){final r=list[i];return Card(child:ListTile(leading:CircleAvatar(child:Text(r['name'].toString()[0].toUpperCase())),title:Text(r['name'].toString(),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text((r['phone']??'No phone').toString()+' · '+(r['category']??'Regular').toString()),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>CustomerProfilePage(customer:r))));});}))
 ]));
 }
}
class CustomerProfilePage extends StatelessWidget{const CustomerProfilePage({super.key,required this.customer});final Map<String,Object?> customer;@override Widget build(BuildContext c){final id=customer['id'] as int;return Scaffold(appBar:AppBar(title:Text(customer['name'].toString())),body:ListView(padding:const EdgeInsets.all(16),children:[
 Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(customer['name'].toString(),style:Theme.of(c).textTheme.titleLarge),Text((customer['phone']??'No phone').toString()),Text((customer['address']??'No address').toString()),Text('Category: '+(customer['category']??'Regular').toString()),Text('Notes: '+(customer['notes']??'').toString())]))),
 FutureBuilder(future:StoreDb.instance.db.rawQuery("SELECT COALESCE(SUM(balance),0) debt,COALESCE(SUM(total),0) purchases FROM sales WHERE customer_id=? AND status!='reversed'",[id]),builder:(c,s){final row=s.data?.first;final debt=(row?['debt'] as num?)?.toDouble()??0;final purchases=(row?['purchases'] as num?)?.toDouble()??0;return Card(child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Money owed'),Text(money.format(debt),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900))])),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Lifetime purchases'),Text(money.format(purchases),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900))]))])));}),
 const Padding(padding:EdgeInsets.only(top:12,bottom:6),child:Text('SALES HISTORY',style:TextStyle(fontWeight:FontWeight.bold))),
 FutureBuilder(future:StoreDb.instance.customerStatement(id),builder:(c,s){if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();final rows=s.data??[];if(rows.isEmpty)return empty('No sales for this customer.');return Column(children:rows.map((r)=>Card(child:ListTile(title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text(r['created_at'].toString()+' · Paid '+money.format(r['paid'])),trailing:Text(money.format(r['balance']),style:TextStyle(color:(r['balance'] as num)>0?Colors.orange:Colors.green,fontWeight:FontWeight.bold))))).toList());}),
 const Padding(padding:EdgeInsets.only(top:12,bottom:6),child:Text('CRATE BALANCES',style:TextStyle(fontWeight:FontWeight.bold))),
 FutureBuilder(future:StoreDb.instance.db.rawQuery("SELECT crate_type,SUM(CASE WHEN lower(kind) IN ('issued','owed','charge') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END) balance FROM crate_ledger WHERE customer_id=? GROUP BY lower(crate_type) HAVING balance>0",[id]),builder:(c,s){final rows=s.data??[];if(rows.isEmpty)return const Text('No outstanding crates.');return Column(children:rows.map((r)=>ListTile(leading:const Icon(Icons.inventory_2),title:Text(r['crate_type'].toString()),trailing:Text(r['balance'].toString()+' crates owed'))).toList());})
 ]));}}
class InventoryPage extends StatefulWidget
class InventoryPage extends StatefulWidget{const InventoryPage({super.key});@override State<InventoryPage>createState()=>_InventoryPageState();}
class _InventoryPageState extends State<InventoryPage>{
 Future<void> stockMovement(BuildContext c,Map<String,Object?> product,bool purchase)async{
  await showForm(c,purchase?'Receive stock':'Stock adjustment',[FormFieldSpec('qty','Bottle quantity',number:true),FormFieldSpec('note',purchase?'Supplier / purchase note':'Reason for adjustment',required:false)],(v)async{
   final qty=int.parse(v['qty']!);if(qty<=0)throw Exception('Quantity must be greater than zero.');
   await StoreDb.instance.db.transaction((txn)async{
    final current=(await txn.query('products',where:'id=?',whereArgs:[product['id']])).first;
    final old=current['stock_bottles'] as int;final next=purchase?old+qty:old-qty;
    if(next<0)throw Exception('Adjustment would make stock negative.');
    await txn.update('products',{'stock_bottles':next},where:'id=?',whereArgs:[product['id']]);
    await txn.insert('stock_movements',{'product_id':product['id'],'qty_bottles':purchase?qty:-qty,'kind':purchase?'purchase':'adjustment','reference':'STK-'+DateTime.now().millisecondsSinceEpoch,'created_at':stamp(),'note':v['note']});
    await txn.insert('activity',{'action':purchase?'Stock received':'Stock adjusted','details':product['name'].toString()+' · '+qty.toString()+' bottles','created_at':stamp()});
   });
   setState((){});
  });
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Inventory',action:IconButton.filled(onPressed:()=>showForm(c,'Add drink',[const FormFieldSpec('name','Product name'),const FormFieldSpec('brand','Brand',required:false),const FormFieldSpec('category','Category',required:false),const FormFieldSpec('stock_bottles','Opening stock (bottles)',number:true),const FormFieldSpec('bottles_per_pack','Bottles per pack',number:true,initial:'6'),const FormFieldSpec('packs_per_crate','Packs per crate',number:true,initial:'4'),const FormFieldSpec('cost_price','Cost price per bottle',number:true,prefix:'₦'),const FormFieldSpec('sell_price','Selling price per bottle',number:true,prefix:'₦'),const FormFieldSpec('crate_price','Selling price per crate',number:true,prefix:'₦'),const FormFieldSpec('low_stock','Low stock alert (bottles)',number:true,initial:'12')],(v)async{final stock=int.tryParse(v['stock_bottles']!)??0;final id=await StoreDb.instance.addProduct({'name':v['name'],'brand':v['brand'],'category':v['category'],'unit':'crate','stock_bottles':stock,'bottles_per_pack':int.tryParse(v['bottles_per_pack']!)??6,'packs_per_crate':int.tryParse(v['packs_per_crate']!)??4,'cost_price':double.tryParse(v['cost_price']!)??0,'sell_price':double.tryParse(v['sell_price']!)??0,'crate_price':double.tryParse(v['crate_price']!)??0,'low_stock':int.tryParse(v['low_stock']!)??12,'archived':0});if(stock>0)await StoreDb.instance.db.insert('stock_movements',{'product_id':id,'qty_bottles':stock,'kind':'opening','created_at':stamp()});}),icon:const Icon(Icons.add)),child:DataList(future:StoreDb.instance.rows('products',where:'archived=0'),emptyText:'No products yet. Add your first drink.',builder:(c,r){final stock=r['stock_bottles'] as int;final factor=(r['bottles_per_pack'] as int)*(r['packs_per_crate'] as int);return Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.local_drink)),title:Text(r['name'].toString(),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text((r['brand']??'Unbranded').toString()+' · '+(stock~/factor).toString()+' crates + '+(stock%factor).toString()+' bottles\nCost '+money.format(r['cost_price'])+' · Sell '+money.format(r['sell_price']),),isThreeLine:true,trailing:PopupMenuButton<String>(onSelected:(v)=>stockMovement(c,r,v=='purchase'),itemBuilder:(_)=>const [PopupMenuItem(value:'purchase',child:Text('Receive stock')),PopupMenuItem(value:'adjust',child:Text('Adjust / damaged stock'))])));}));
 }
}
class SalesPage extends StatefulWidget{const SalesPage({super.key,required this.onDone});final VoidCallback onDone;@override State<SalesPage>createState()=>_SalesPageState();}
class _SalesPageState extends State<SalesPage>{
 Future<void> newSale(BuildContext c)async{
  final products=await StoreDb.instance.rows('products',where:'archived=0');final customers=await StoreDb.instance.rows('customers');
  if(!c.mounted)return;if(products.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add inventory products first.')));return;}
  int? customerId;int productId=products.first['id'] as int;String unit='bottle';String method='Cash';final qty=TextEditingController(text:'1');final price=TextEditingController(text:(products.first['sell_price'] as num).toString());final paid=TextEditingController(text:'0');
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New sale'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int?>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:[const DropdownMenuItem<int?>(value:null,child:Text('Walk-in')),...customers.map((x)=>DropdownMenuItem<int?>(value:x['id'] as int,child:Text(x['name'].toString())))],onChanged:(v)=>setD(()=>customerId=v)),
   DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Product'),items:products.map((x)=>DropdownMenuItem<int>(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){setD(()=>productId=v!);final p=products.firstWhere((x)=>x['id']==v);price.text=(unit=='crate'?p['crate_price']:p['sell_price']).toString();}),
   DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Unit'),items:const ['bottle','pack','crate'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){setD(()=>unit=v??'bottle');final p=products.firstWhere((x)=>x['id']==productId);price.text=((unit=='crate'?p['crate_price']:unit=='pack'?((p['sell_price'] as num)*(p['bottles_per_pack'] as int)):p['sell_price']) as num).toString();}),
   TextField(controller:qty,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Unit selling price (₦)')),
   TextField(controller:paid,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount received now (₦)')),
   DropdownButtonFormField<String>(value:method,decoration:const InputDecoration(labelText:'Payment method'),items:const ['Cash','Transfer','POS','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>method=v??'Cash')
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{final q=double.parse(qty.text),p=double.parse(price.text),received=double.parse(paid.text);final product=products.firstWhere((x)=>x['id']==productId);await StoreDb.instance.recordSale(customerId:customerId,lines:[CartLine(productId,product['name'].toString(),q,unit,p)],paid:received,method:method);if(ctx.mounted)Navigator.pop(ctx);if(c.mounted){setState((){});widget.onDone();ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('Sale saved · '+money.format(q*p))));}}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Complete sale'))]));
  qty.dispose();price.dispose();paid.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Point of sale',action:FilledButton.icon(onPressed:()=>newSale(c),icon:const Icon(Icons.add),label:const Text('New sale')),child:DataList(future:StoreDb.instance.rows('sales'),emptyText:'No sales recorded.',builder:(c,r)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.receipt_long)),title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text(r['created_at'].toString()+' · Paid '+money.format(r['paid'])+' · Balance '+money.format(r['balance'])),trailing:Text(r['status'].toString())))));
}
class CratesPage extends StatefulWidget{const CratesPage({super.key});@override State<CratesPage>createState()=>_CratesPageState();}
class _CratesPageState extends State<CratesPage>{
 @override Widget build(BuildContext c)=>PageShell(title:'Crate management',action:IconButton.filled(onPressed:()=>showForm(c,'Record crate movement',[const FormFieldSpec('customer_id','Customer ID (from Customers)',number:true),const FormFieldSpec('crate_type','Crate type / brand'),const FormFieldSpec('qty','Quantity',number:true),const FormFieldSpec('kind','Movement: issued / owed / returned / settled'),const FormFieldSpec('value','Money value (₦)',number:true,required:false,initial:'0'),const FormFieldSpec('note','Note',required:false)],(v)async{await StoreDb.instance.addCrate(customerId:int.parse(v['customer_id']!),type:v['crate_type']!,qty:int.parse(v['qty']!),kind:v['kind']!,value:double.tryParse(v['value']!)??0,note:v['note']);setState((){});}),icon:const Icon(Icons.add)),child:Column(children:[
 const Card(child:Padding(padding:EdgeInsets.all(12),child:Text('Crates are tracked independently from money debt. Returns and settlements are blocked if they exceed the customer’s balance for that crate type.'))),
 Expanded(child:FutureBuilder(future:StoreDb.instance.crateBalances(),builder:(c,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());if(s.hasError)return Text(s.error.toString());final rows=s.data??[];if(rows.isEmpty)return empty('No outstanding crate balances.');return ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const SizedBox(height:7),itemBuilder:(c,i){final r=rows[i];return Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.inventory_2)),title:Text((r['customer_name']??'Unknown customer').toString(),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(r['crate_type'].toString()+' · '+r['updated_at'].toString()),trailing:Text(r['balance'].toString()+' owed',style:const TextStyle(fontWeight:FontWeight.w900,color:Colors.orange))));});}))
 ]));
 }
}class BookingsPage extends StatefulWidget{const BookingsPage({super.key});@override State<BookingsPage>createState()=>_BookingsPageState();}
class _BookingsPageState extends State<BookingsPage>{
 Future<void> createBooking(BuildContext c)async{
  final customers=await StoreDb.instance.rows('customers');final products=await StoreDb.instance.rows('products',where:'archived=0');if(!c.mounted)return;
  if(customers.isEmpty||products.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add at least one customer and one product first.')));return;}
  int customerId=customers.first['id'] as int,productId=products.first['id'] as int;String unit='crate';final qty=TextEditingController(text:'1'),price=TextEditingController(text:(products.first['crate_price'] as num).toString()),date=TextEditingController(text:dayKey()),deposit=TextEditingController(text:'0'),notes=TextEditingController();
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New booking'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:customers.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v)=>setD(()=>customerId=v!)),
   DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Product'),items:products.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){setD(()=>productId=v!);price.text=products.firstWhere((x)=>x['id']==v)['crate_price'].toString();}),
   DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Unit'),items:const ['bottle','pack','crate'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>unit=v??'crate'),
   TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Unit price (₦)')),
   TextField(controller:date,decoration:const InputDecoration(labelText:'Required date (YYYY-MM-DD)')),
   TextField(controller:deposit,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Deposit received (₦)')),
   TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes'))
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{final q=double.parse(qty.text),p=double.parse(price.text),d=double.parse(deposit.text);final total=q*p;if(d<0||d>total)throw Exception('Deposit cannot exceed booking total.');final ref='BKG-'+DateTime.now().millisecondsSinceEpoch.toString();final id=await StoreDb.instance.db.insert('bookings',{'customer_id':customerId,'ref':ref,'required_date':date.text,'status':'Pending','total':total,'deposit':d,'notes':notes.text,'created_at':stamp()});await StoreDb.instance.db.insert('booking_items',{'booking_id':id,'product_id':productId,'qty':q,'unit':unit,'unit_price':p});if(ctx.mounted)Navigator.pop(ctx);if(c.mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save booking'))]));
  qty.dispose();price.dispose();date.dispose();deposit.dispose();notes.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Bookings',action:FilledButton.icon(onPressed:()=>createBooking(c),icon:const Icon(Icons.add),label:const Text('New booking')),child:DataList(future:StoreDb.instance.rows('bookings'),emptyText:'No bookings yet.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.event_available),title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text('Customer #'+r['customer_id'].toString()+' · Due '+r['required_date'].toString()+' · Deposit '+money.format(r['deposit'])),trailing:PopupMenuButton<String>(onSelected:(v)async{try{if(v=='Collected'){await StoreDb.instance.fulfillBooking(r['id'] as int);}else{await StoreDb.instance.db.update('bookings',{'status':v},where:'id=?',whereArgs:[r['id']]);}if(c.mounted)setState((){});}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(e.toString())));}},itemBuilder:(_)=>['Pending','Confirmed','Ready','Collected','Cancelled'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList())))));
 }
}
class RequestsPage extends StatefulWidget{const RequestsPage({super.key});@override State<RequestsPage>createState()=>_RequestsPageState();}
class _RequestsPageState extends State<RequestsPage>{
 Future<void> createRequest(BuildContext c)async{
  final customers=await StoreDb.instance.rows('customers');if(!c.mounted)return;if(customers.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add a customer first.')));return;}
  int customerId=customers.first['id'] as int;final product=TextEditingController(),qty=TextEditingController(text:'1'),unit=TextEditingController(text:'crate'),date=TextEditingController(),notes=TextEditingController();
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New product request'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:customers.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v)=>setD(()=>customerId=v!)),
   TextField(controller:product,decoration:const InputDecoration(labelText:'Requested drink / product')),
   TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:unit,decoration:const InputDecoration(labelText:'Unit (bottle / pack / crate)')),
   TextField(controller:date,decoration:const InputDecoration(labelText:'Required date (optional)')),
   TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes'))
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{if(product.text.trim().isEmpty)throw Exception('Enter the requested product.');final q=double.parse(qty.text);if(q<=0)throw Exception('Quantity must be positive.');final ref='REQ-'+DateTime.now().millisecondsSinceEpoch.toString();final id=await StoreDb.instance.db.insert('requests',{'customer_id':customerId,'ref':ref,'required_date':date.text,'status':'Pending','notes':notes.text,'created_at':stamp()});await StoreDb.instance.db.insert('request_items',{'request_id':id,'product_name':product.text.trim(),'qty':q,'unit':unit.text.trim()});if(ctx.mounted)Navigator.pop(ctx);if(c.mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save request'))]));
  product.dispose();qty.dispose();unit.dispose();date.dispose();notes.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Customer requests',action:FilledButton.icon(onPressed:()=>createRequest(c),icon:const Icon(Icons.add),label:const Text('New request')),child:DataList(future:StoreDb.instance.rows('requests'),emptyText:'No requests recorded.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.assignment_outlined),title:Text(r['ref'].toString()+' · Customer #'+r['customer_id'].toString()),subtitle:Text(r['notes'].toString()+' · '+r['required_date'].toString()),trailing:PopupMenuButton<String>(onSelected:(v)async{await StoreDb.instance.db.update('requests',{'status':v},where:'id=?',whereArgs:[r['id']]);if(c.mounted)setState((){});},itemBuilder:(_)=>['Pending','Approved','Rejected','Converted'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList())))));
 }
}
class DebtsPage extends StatefulWidget{const DebtsPage({super.key});@override State<DebtsPage>createState()=>_DebtsPageState();}
class _DebtsPageState extends State<DebtsPage>{@override Widget build(BuildContext c)=>PageShell(title:'Customer debts',child:DataList(future:StoreDb.instance.rows('sales',where:'balance>0 AND status!=?',args:['reversed']),emptyText:'No outstanding money debts.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.account_balance_wallet,color:Colors.orange),title:Text('${r['ref']} · ${money.format(r['balance'])}'),subtitle:Text('Customer #${r['customer_id']??'Walk-in'} · ${r['created_at']}'),trailing:IconButton(icon:const Icon(Icons.add_card),onPressed:()=>showForm(c,'Receive repayment',[const FormFieldSpec('amount','Amount received (₦)',number:true),const FormFieldSpec('method','Method: Cash / Transfer / POS')],(v)async{await StoreDb.instance.addPayment(r['id'] as int,r['customer_id'] as int?,double.parse(v['amount']!),v['method']!);setState((){});}))))));}
class ExpensesPage extends StatefulWidget{const ExpensesPage({super.key});@override State<ExpensesPage>createState()=>_ExpensesPageState();}
class _ExpensesPageState extends State<ExpensesPage>{@override Widget build(BuildContext c)=>PageShell(title:'Expenses',action:IconButton.filled(onPressed:()=>showForm(c,'Record expense',[const FormFieldSpec('category','Category'),const FormFieldSpec('amount','Amount (₦)',number:true,prefix:'₦'),const FormFieldSpec('note','Description',required:false)],(v)async{await StoreDb.instance.addExpense(v['category']!,double.parse(v['amount']!),v['note']??'');setState((){});}),icon:const Icon(Icons.add)),child:DataList(future:StoreDb.instance.rows('expenses'),emptyText:'No expenses recorded.',builder:(c,r)=>Card(child:ListTile(leading:const Icon(Icons.receipt_long),title:Text('${r['category']} · ${money.format(r['amount'])}'),subtitle:Text('${r['note']??''} · ${r['created_at']}')))));}
class ReportsPage extends StatefulWidget{const ReportsPage({super.key});@override State<ReportsPage>createState()=>_ReportsPageState();}
class _ReportsPageState extends State<ReportsPage>{Map<String,double>d={};@override void initState(){super.initState();load();}Future<void>load()async{final v=await StoreDb.instance.summary();if(mounted)setState(()=>d=v);}@override Widget build(BuildContext c)=>PageShell(title:'Reports & performance',action:IconButton(onPressed:load,icon:const Icon(Icons.refresh)),child:ListView(children:[Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('TODAY',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:1)),const SizedBox(height:12),reportRow('Sales',money.format(d['sales']??0)),reportRow('Cash received',money.format(d['paid']??0)),reportRow('Credit outstanding',money.format(d['debt']??0)),reportRow('Expenses',money.format(d['expenses']??0)),const Divider(),reportRow('Cash after expenses',money.format((d['paid']??0)-(d['expenses']??0)),bold:true)]))),const SizedBox(height:12),Card(child:ListTile(leading:const Icon(Icons.backup),title:const Text('Create local backup'),subtitle:const Text('Save a timestamped database copy'),onTap:()async{await StoreDb.instance.backup();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Backup saved in Recovery Backups.')));})),Card(child:ListTile(leading:const Icon(Icons.history),title:const Text('Recent activity'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const ActivityPage()))))]));}
Widget reportRow(String a,String b,{bool bold=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Expanded(child:Text(a)),Text(b,style:TextStyle(fontWeight:bold?FontWeight.w900:FontWeight.w600))]));
class ActivityPage extends StatelessWidget{const ActivityPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Activity history')),body:Padding(padding:const EdgeInsets.all(16),child:DataList(future:StoreDb.instance.rows('activity'),emptyText:'No activity yet.',builder:(c,r)=>Card(child:ListTile(title:Text('${r['action']}'),subtitle:Text('${r['details']} · ${r['created_at']}'))))));}
class SettingsPage extends StatelessWidget{const SettingsPage({super.key,required this.onTheme,required this.onAccent,required this.mode,required this.accent});final ValueChanged<ThemeMode>onTheme;final ValueChanged<Color>onAccent;final ThemeMode mode;final Color accent;@override Widget build(BuildContext c)=>PageShell(title:'Settings',child:ListView(children:[Card(child:ListTile(leading:const Icon(Icons.store),title:const Text('Business profile'),subtitle:const Text('Store identity and receipt details'),onTap:()=>showForm(c,'Business profile',[const FormFieldSpec('name','Store name',initial:'My Drink Store'),const FormFieldSpec('phone','Phone',required:false),const FormFieldSpec('address','Address',required:false)],(v)async{for(final e in v.entries){await StoreDb.instance.db.insert('settings',{'key':'business_${e.key}','value':e.value},conflictAlgorithm:ConflictAlgorithm.replace);}}))),Card(child:SwitchListTile(value:mode==ThemeMode.dark,title:const Text('Dark appearance'),secondary:const Icon(Icons.dark_mode),onChanged:(v)=>onTheme(v?ThemeMode.dark:ThemeMode.light))),Card(child:ListTile(leading:const Icon(Icons.palette),title:const Text('Accent colour'),subtitle:const Text('Blue · Cyan · Purple · Green'),onTap:()=>showDialog(context:c,builder:(ctx)=>AlertDialog(title:const Text('Choose accent'),content:Wrap(spacing:12,children:[blue,cyan,Colors.deepPurple,Colors.teal,Colors.orange].map((x)=>InkWell(onTap:(){onAccent(x);Navigator.pop(ctx);},child:CircleAvatar(backgroundColor:x))).toList()))))),Card(child:ListTile(leading:const Icon(Icons.backup),title:const Text('Back up database now'),onTap:()async{await StoreDb.instance.backup();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Local backup completed.')));})),const Padding(padding:EdgeInsets.all(16),child:Text('CHESSE Drink Store Manager v1.0.0\nPowered by CHESSE Digital Solutions',textAlign:TextAlign.center))]));}
