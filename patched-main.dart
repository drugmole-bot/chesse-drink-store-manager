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
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StoreDb.instance.init();
  await StoreDb.instance.backupIfDue();
  runApp(const ChesseDrinkApp());
}

const navy = Color(0xFF071B35);
const blue = Color(0xFF1769E0);
const cyan = Color(0xFF35C8F2);
final money = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 2);
String stamp([DateTime? d]) => DateFormat('yyyy-MM-dd HH:mm:ss').format(d ?? DateTime.now());
String dayKey([DateTime? d]) => DateFormat('yyyy-MM-dd').format(d ?? DateTime.now());

class PinGate extends StatefulWidget{const PinGate({super.key,required this.child});final Widget child;@override State<PinGate>createState()=>_PinGateState();}
class _PinGateState extends State<PinGate> with WidgetsBindingObserver{final pin=TextEditingController(),confirm=TextEditingController();bool loading=true,setup=false,visible=false,unlocked=false;String? saved;int failedAttempts=0;DateTime? lockedUntil;
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);load();}
 @override void didChangeAppLifecycleState(AppLifecycleState state){if(state==AppLifecycleState.paused||state==AppLifecycleState.inactive){if(unlocked&&mounted)setState(()=>unlocked=false);pin.clear();confirm.clear();}}
 Future<void> load()async{final prefs=await SharedPreferences.getInstance();saved=prefs.getString('admin_pin_sha256');if(mounted)setState((){setup=saved==null;loading=false;});}
 Future<void> submit()async{if(lockedUntil!=null&&DateTime.now().isBefore(lockedUntil!)){final seconds=lockedUntil!.difference(DateTime.now()).inSeconds+1;ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Too many attempts. Try again in $seconds seconds.')));return;}if(lockedUntil!=null){lockedUntil=null;failedAttempts=0;}final value=pin.text.trim();if(value.length!=6||int.tryParse(value)==null){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('PIN must contain exactly six digits.')));return;}final hash=sha256.convert(utf8.encode(value)).toString();if(setup){if(confirm.text.trim()!=value){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('PIN confirmation does not match.')));return;}final prefs=await SharedPreferences.getInstance();await prefs.setString('admin_pin_sha256',hash);saved=hash;if(mounted)setState(()=>unlocked=true);return;}if(hash==saved){failedAttempts=0;if(mounted)setState(()=>unlocked=true);}else{pin.clear();failedAttempts++;if(failedAttempts>=5){lockedUntil=DateTime.now().add(const Duration(seconds:30));failedAttempts=0;}ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(lockedUntil==null?'Incorrect PIN.':'Too many attempts. App locked for 30 seconds.')));}}
 @override Widget build(BuildContext c){if(unlocked)return widget.child;if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));return Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(28),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:360),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.local_drink,size:60,color:blue),const Text('CHESSE DRINK STORE',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),Text(setup?'Create administrator PIN':'Enter administrator PIN'),TextField(controller:pin,keyboardType:TextInputType.number,maxLength:6,obscureText:!visible,decoration:InputDecoration(labelText:'6-digit PIN',counterText:'',suffixIcon:IconButton(onPressed:()=>setState(()=>visible=!visible),icon:Icon(visible?Icons.visibility_off:Icons.visibility)))),if(setup)TextField(controller:confirm,keyboardType:TextInputType.number,maxLength:6,obscureText:true,decoration:const InputDecoration(labelText:'Confirm PIN',counterText:'')),FilledButton(onPressed:submit,child:Text(setup?'Set PIN':'Unlock'))])))));}
 @override void dispose(){WidgetsBinding.instance.removeObserver(this);pin.dispose();confirm.dispose();super.dispose();}
}
class ChesseDrinkApp extends StatefulWidget {
 const ChesseDrinkApp({super.key});
 @override State<ChesseDrinkApp> createState()=>_ChesseDrinkAppState();
}
class _ChesseDrinkAppState extends State<ChesseDrinkApp> {
 ThemeMode mode=ThemeMode.light;
 Color accent=blue;
 @override void initState(){super.initState();_loadAppearance();}
 Future<void> _loadAppearance() async {final p=await SharedPreferences.getInstance();final m=p.getString('appearance_mode');final a=p.getInt('appearance_accent');if(!mounted)return;setState((){mode=m=='dark'?ThemeMode.dark:ThemeMode.light;if(a!=null)accent=Color(a);});}
 Future<void> _saveTheme(ThemeMode v) async {setState(()=>mode=v);final p=await SharedPreferences.getInstance();await p.setString('appearance_mode',v==ThemeMode.dark?'dark':'light');}
 Future<void> _saveAccent(Color v) async {setState(()=>accent=v);final p=await SharedPreferences.getInstance();await p.setInt('appearance_accent',v.toARGB32());}
 @override Widget build(BuildContext context)=>MaterialApp(
  debugShowCheckedModeBanner:false,
  title:'CHESSE Drink Store Manager',
  themeMode:mode,
  theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:accent,brightness:Brightness.light),useMaterial3:true,scaffoldBackgroundColor:const Color(0xFFF4F7FC),cardTheme:const CardThemeData(elevation:0,margin:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.all(Radius.circular(18))))),
  darkTheme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:accent,brightness:Brightness.dark),useMaterial3:true),
  home:PinGate(child:StoreHome(onTheme:_saveTheme,onAccent:_saveAccent,mode:mode,accent:accent)),
 );
}
class StoreDb {
  StoreDb._(); static final instance = StoreDb._(); Database? _db;
  Future<void> init() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'CHESSE Drink Store Manager'));
    await dir.create(recursive: true);
    _db = await openDatabase(p.join(dir.path, 'chesse_drink_store.db'), version: 6, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE customers(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,phone TEXT,address TEXT,category TEXT,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,brand TEXT,category TEXT,unit TEXT NOT NULL DEFAULT 'crate',product_type TEXT NOT NULL DEFAULT 'bottled',stock_unit TEXT NOT NULL DEFAULT 'bottle',packaging_type TEXT NOT NULL DEFAULT 'crate',units_per_pack INTEGER NOT NULL DEFAULT 1,units_per_crate INTEGER NOT NULL DEFAULT 1,bottles_per_pack INTEGER NOT NULL DEFAULT 1,packs_per_crate INTEGER NOT NULL DEFAULT 1,stock_bottles INTEGER NOT NULL DEFAULT 0,cost_price REAL NOT NULL DEFAULT 0,sell_price REAL NOT NULL DEFAULT 0,crate_price REAL NOT NULL DEFAULT 0,low_stock INTEGER NOT NULL DEFAULT 0,archived INTEGER NOT NULL DEFAULT 0)''');
      await db.execute('''CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,ref TEXT UNIQUE NOT NULL,customer_id INTEGER,subtotal REAL NOT NULL DEFAULT 0,discount REAL NOT NULL DEFAULT 0,total REAL NOT NULL,paid REAL NOT NULL,balance REAL NOT NULL,status TEXT NOT NULL,created_at TEXT NOT NULL,notes TEXT)''');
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
      await db.execute('''CREATE TABLE suppliers(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,phone TEXT,address TEXT,notes TEXT,created_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE purchases(id INTEGER PRIMARY KEY AUTOINCREMENT,supplier_id INTEGER,ref TEXT UNIQUE NOT NULL,total REAL NOT NULL,paid REAL NOT NULL,balance REAL NOT NULL,status TEXT NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE purchase_items(id INTEGER PRIMARY KEY AUTOINCREMENT,purchase_id INTEGER NOT NULL,product_id INTEGER NOT NULL,qty_bottles INTEGER NOT NULL,cost_per_bottle REAL NOT NULL,line_total REAL NOT NULL)''');
      await db.execute('''CREATE TABLE damaged_stock(id INTEGER PRIMARY KEY AUTOINCREMENT,product_id INTEGER NOT NULL,qty_bottles INTEGER NOT NULL,reason TEXT NOT NULL,expiry_date TEXT,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE refunds(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,amount REAL NOT NULL,reason TEXT NOT NULL,created_at TEXT NOT NULL,restocked INTEGER NOT NULL DEFAULT 0)''');
      await db.execute('''CREATE TABLE booking_payments(id INTEGER PRIMARY KEY AUTOINCREMENT,booking_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,reference TEXT UNIQUE NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
      await db.execute('''CREATE TABLE booking_refunds(id INTEGER PRIMARY KEY AUTOINCREMENT,booking_id INTEGER NOT NULL,amount REAL NOT NULL,reason TEXT NOT NULL,created_at TEXT NOT NULL,reference TEXT UNIQUE NOT NULL)''');
      await db.execute('''CREATE TABLE purchase_payments(id INTEGER PRIMARY KEY AUTOINCREMENT,purchase_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,reference TEXT UNIQUE NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
      await db.insert('settings', {'key':'store_name','value':'My Drink Store'});
      await db.insert('settings', {'key':'currency','value':'NGN'});
    }, onUpgrade: (db, oldVersion, newVersion) async {
      if(oldVersion<2){
        await db.execute("ALTER TABLE sales ADD COLUMN subtotal REAL NOT NULL DEFAULT 0");
        await db.execute("ALTER TABLE sales ADD COLUMN discount REAL NOT NULL DEFAULT 0");
        await db.execute('''CREATE TABLE IF NOT EXISTS suppliers(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,phone TEXT,address TEXT,notes TEXT,created_at TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE IF NOT EXISTS purchases(id INTEGER PRIMARY KEY AUTOINCREMENT,supplier_id INTEGER,ref TEXT UNIQUE NOT NULL,total REAL NOT NULL,paid REAL NOT NULL,balance REAL NOT NULL,status TEXT NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
        await db.execute('''CREATE TABLE IF NOT EXISTS purchase_items(id INTEGER PRIMARY KEY AUTOINCREMENT,purchase_id INTEGER NOT NULL,product_id INTEGER NOT NULL,qty_bottles INTEGER NOT NULL,cost_per_bottle REAL NOT NULL,line_total REAL NOT NULL)''');
        await db.execute('''CREATE TABLE IF NOT EXISTS damaged_stock(id INTEGER PRIMARY KEY AUTOINCREMENT,product_id INTEGER NOT NULL,qty_bottles INTEGER NOT NULL,reason TEXT NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
        await db.execute('''CREATE TABLE IF NOT EXISTS refunds(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER NOT NULL,amount REAL NOT NULL,reason TEXT NOT NULL,created_at TEXT NOT NULL,restocked INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE IF NOT EXISTS booking_payments(id INTEGER PRIMARY KEY AUTOINCREMENT,booking_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,reference TEXT UNIQUE NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
        await db.execute("UPDATE sales SET subtotal=total WHERE subtotal=0 AND discount=0");
      }
      if(oldVersion<3){await db.execute('ALTER TABLE damaged_stock ADD COLUMN expiry_date TEXT');}
      if(oldVersion<4){
        await db.execute('''CREATE TABLE IF NOT EXISTS purchase_payments(id INTEGER PRIMARY KEY AUTOINCREMENT,purchase_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,reference TEXT UNIQUE NOT NULL,created_at TEXT NOT NULL,note TEXT)''');
        await db.execute("INSERT INTO purchase_payments(purchase_id,amount,method,reference,created_at,note) SELECT id,paid,'Purchase','PP-MIG-'||id,created_at,note FROM purchases WHERE paid>0 AND id NOT IN (SELECT purchase_id FROM purchase_payments)");
      }
      if(oldVersion<5){await db.execute('''CREATE TABLE IF NOT EXISTS booking_refunds(id INTEGER PRIMARY KEY AUTOINCREMENT,booking_id INTEGER NOT NULL,amount REAL NOT NULL,reason TEXT NOT NULL,created_at TEXT NOT NULL,reference TEXT UNIQUE NOT NULL)''');}
      if(oldVersion<6){
        await db.execute("ALTER TABLE products ADD COLUMN product_type TEXT NOT NULL DEFAULT 'bottled'");
        await db.execute("ALTER TABLE products ADD COLUMN stock_unit TEXT NOT NULL DEFAULT 'bottle'");
        await db.execute("ALTER TABLE products ADD COLUMN packaging_type TEXT NOT NULL DEFAULT 'crate'");
        await db.execute("ALTER TABLE products ADD COLUMN units_per_pack INTEGER NOT NULL DEFAULT 1");
        await db.execute("ALTER TABLE products ADD COLUMN units_per_crate INTEGER NOT NULL DEFAULT 1");
        await db.execute("UPDATE products SET product_type=CASE WHEN lower(COALESCE(category,'')) LIKE '%wine%' OR lower(COALESCE(category,'')) LIKE '%spirit%' THEN 'wine_spirits' WHEN lower(COALESCE(category,'')) LIKE '%can%' THEN 'canned' ELSE 'bottled' END");
        await db.execute("UPDATE products SET stock_unit=CASE WHEN product_type='bottled' THEN 'bottle' ELSE 'unit' END");
        await db.execute("UPDATE products SET packaging_type=CASE WHEN product_type='bottled' THEN 'crate' WHEN product_type='canned' THEN 'can' ELSE 'bottle' END");
        await db.execute("UPDATE products SET units_per_pack=MAX(1,bottles_per_pack),units_per_crate=MAX(1,bottles_per_pack*packs_per_crate)");
      }
    });
    await seedStarterCatalogue();
  }
  Future<void> seedStarterCatalogue() async {
    final bottled=<String>['Guinness Stout Small','Guinness Stout Medium','Legend Big','Legend Medium','Hennessy Big','Hennessy Medium','Desperados','Champ Malt','Beta Malt','Amstel Malt','Origin','Star','Life','Hero','Coca-Cola','Sprite','Fanta','Pepsi','7Up','Maltina','Climax Energy','Predator Energy'];
    final canned=<String>['Guinness Stout Can','Hennessy Can','High Malt Can','Beta Malt Can','Dubic Malt Can','Amstel Malt Can','Coca-Cola Can','Sprite Can','Fanta Can','Pepsi Can','Monster Energy Can'];
    final wine=<String>['Dry Gin','Noz','Red Wine','White Wine','Sparkling Wine','Vodka','Brandy','Whisky','Rum','Tequila'];
    var added=0;
    await db.transaction((txn) async {
      Future<void> seed(List<String> names,String type,String category,String unit,String packaging) async {
        for(final name in names) {
          final found=await txn.rawQuery('SELECT id FROM products WHERE lower(name)=lower(?) LIMIT 1',[name]);
          if(found.isNotEmpty) continue;
          final bottledType=type=='bottled';
          await txn.insert('products',{'name':name,'brand':null,'category':category,'unit':unit,'product_type':type,'stock_unit':bottledType?'bottle':unit,'packaging_type':packaging,'units_per_pack':1,'units_per_crate':bottledType?24:1,'bottles_per_pack':1,'packs_per_crate':bottledType?24:1,'stock_bottles':0,'cost_price':0,'sell_price':0,'crate_price':0,'low_stock':0,'archived':0});
          added++;
        }
      }
      await seed(bottled,'bottled','Bottled drinks','crate','crate');
      await seed(canned,'canned','Canned drinks','can','can');
      await seed(wine,'wine_spirits','Wine and spirits','bottle','bottle');
    });
    if(added>0) await log('Starter catalogue updated','$added missing starter SKUs added; existing products and stock preserved');
  }
  Database get db => _db!;
  Future<List<Map<String,Object?>>> rows(String table,{String? where,List<Object?>? args,String order='id DESC'}) => db.query(table,where:where,whereArgs:args,orderBy:order);
  Future<int> addCustomer(Map<String,Object?> v) async { final id=await db.insert('customers',{...v,'created_at':stamp()}); await log('Customer created',v['name'].toString()); return id; }
  Future<void> updateCustomer(int id,Map<String,Object?> v) async {await db.update('customers',v,where:'id=?',whereArgs:[id]);await log('Customer updated',v['name']?.toString()??'#$id');}
  Future<List<Map<String,Object?>>> paymentHistory(int customerId) async => db.rawQuery("SELECT p.id,p.amount,p.method,p.reference,p.created_at,p.note,s.ref sale_ref,'Sale payment' source FROM payments p LEFT JOIN sales s ON s.id=p.sale_id WHERE p.customer_id=? UNION ALL SELECT bp.id,bp.amount,bp.method,bp.reference,bp.created_at,bp.note,b.ref sale_ref,'Booking deposit' source FROM booking_payments bp JOIN bookings b ON b.id=bp.booking_id WHERE b.customer_id=? AND b.status NOT IN ('Fulfilled','Collected') UNION ALL SELECT r.id,-r.amount,'Refund','REF-'||r.id,r.created_at,r.reason,s.ref sale_ref,'Refund' source FROM refunds r JOIN sales s ON s.id=r.sale_id WHERE s.customer_id=? UNION ALL SELECT br.id,-br.amount,'Refund','BREF-'||br.id,br.created_at,br.reason,b.ref sale_ref,'Booking refund' source FROM booking_refunds br JOIN bookings b ON b.id=br.booking_id WHERE b.customer_id=? ORDER BY created_at DESC",[customerId,customerId,customerId,customerId]);
  Future<double> stockValuation() async {final r=await db.rawQuery('SELECT COALESCE(SUM(stock_bottles*cost_price),0) value FROM products WHERE archived=0');return (r.first['value'] as num).toDouble();}
  Future<int> addSupplier(Map<String,Object?> v) async => db.insert('suppliers',{...v,'created_at':stamp()});
  Future<void> recordPurchase({required int productId,required int qtyBottles,required double costPerBottle,int? supplierId,double? paidAmount,String? note}) async {
    if(qtyBottles<=0||costPerBottle<0)throw Exception('Enter a positive stock quantity and valid cost.');
    await db.transaction((txn)async{
      final product=(await txn.query('products',where:'id=?',whereArgs:[productId],limit:1)).first;
      final total=qtyBottles*costPerBottle;final paid=paidAmount??total;if(paid<0||paid>total)throw Exception('Amount paid must be between zero and the purchase total.');final balance=total-paid;final ref='PUR-'+DateTime.now().microsecondsSinceEpoch.toString();
      final purchaseId=await txn.insert('purchases',{'supplier_id':supplierId,'ref':ref,'total':total,'paid':paid,'balance':balance,'status':balance<0.01?'paid':paid>0?'partial':'unpaid','created_at':stamp(),'note':note});
      if(paid>0)await txn.insert('purchase_payments',{'purchase_id':purchaseId,'amount':paid,'method':'Initial purchase payment','reference':'PP-'+DateTime.now().microsecondsSinceEpoch.toString(),'created_at':stamp(),'note':note});
      await txn.insert('purchase_items',{'purchase_id':purchaseId,'product_id':productId,'qty_bottles':qtyBottles,'cost_per_bottle':costPerBottle,'line_total':total});
      final oldStock=product['stock_bottles'] as int;final oldCost=(product['cost_price'] as num).toDouble();final weightedCost=((oldStock*oldCost)+(qtyBottles*costPerBottle))/(oldStock+qtyBottles);await txn.update('products',{'stock_bottles':oldStock+qtyBottles,'cost_price':weightedCost},where:'id=?',whereArgs:[productId]);
      await txn.insert('stock_movements',{'product_id':productId,'qty_bottles':qtyBottles,'kind':'purchase','reference':ref,'created_at':stamp(),'note':note});
    });
    await log('Stock purchased','$qtyBottles bottles · ${money.format(qtyBottles*costPerBottle)}');
  }
  Future<void> addPurchasePayment(int purchaseId,double amount,String method) async {
    if(amount<=0)throw Exception('Enter a positive supplier payment.');
    await db.transaction((txn)async{
      final purchase=(await txn.query('purchases',where:'id=?',whereArgs:[purchaseId],limit:1)).first;
      final balance=(purchase['balance'] as num).toDouble();if(amount>balance)throw Exception('Payment exceeds supplier balance.');
      final paid=(purchase['paid'] as num).toDouble()+amount;final next=balance-amount;
      await txn.insert('purchase_payments',{'purchase_id':purchaseId,'amount':amount,'method':method,'reference':'PP-'+DateTime.now().microsecondsSinceEpoch.toString(),'created_at':stamp()});
      await txn.update('purchases',{'paid':paid,'balance':next,'status':next<0.01?'paid':'partial'},where:'id=?',whereArgs:[purchaseId]);
    });
    await log('Supplier payment recorded','Purchase #$purchaseId · ${money.format(amount)}');
  }
  Future<void> recordDamagedStock(int productId,int qty,String reason,String note,{String? expiryDate}) async {
    if(qty<=0||reason.trim().isEmpty)throw Exception('Enter quantity and damage reason.');
    await db.transaction((txn)async{
      final product=(await txn.query('products',where:'id=?',whereArgs:[productId],limit:1)).first;
      final stock=product['stock_bottles'] as int;if(qty>stock)throw Exception('Damaged quantity exceeds available stock.');
      await txn.update('products',{'stock_bottles':stock-qty},where:'id=?',whereArgs:[productId]);
      await txn.insert('damaged_stock',{'product_id':productId,'qty_bottles':qty,'reason':reason,'expiry_date':expiryDate,'created_at':stamp(),'note':note});
      await txn.insert('stock_movements',{'product_id':productId,'qty_bottles':-qty,'kind':'damaged','created_at':stamp(),'note':'$reason · $note'});
    });
    await log('Stock marked damaged','$qty bottles · $reason');
  }
  Future<void> cancelSale(int saleId,String reason) async {
    await db.transaction((txn)async{
      final sale=(await txn.query('sales',where:'id=?',whereArgs:[saleId],limit:1)).first;
      if(sale['status']=='reversed')throw Exception('Sale is already cancelled.');
      final items=await txn.query('sale_items',where:'sale_id=?',whereArgs:[saleId]);
      for(final item in items){
        final product=(await txn.query('products',where:'id=?',whereArgs:[item['product_id']])).first;
        final factor=item['unit']=='crate'?(product['units_per_crate'] as num).toInt():item['unit']=='pack'?(product['units_per_pack'] as num).toInt():1;
        final bottles=((item['qty'] as num)*factor).round();
        await txn.update('products',{'stock_bottles':(product['stock_bottles'] as int)+bottles},where:'id=?',whereArgs:[item['product_id']]);
        await txn.insert('stock_movements',{'product_id':item['product_id'],'qty_bottles':bottles,'kind':'sale_reversal','reference':sale['ref'],'created_at':stamp(),'note':reason});
      }
      final previous=(await txn.rawQuery('SELECT COALESCE(SUM(amount),0) amount FROM refunds WHERE sale_id=?',[saleId])).first['amount'] as num;
      final remaining=((sale['paid'] as num).toDouble()-previous.toDouble()).clamp(0.0,double.infinity);
      if(remaining>0)await txn.insert('refunds',{'sale_id':saleId,'amount':remaining,'reason':reason,'created_at':stamp(),'restocked':1});
      await txn.update('sales',{'status':'reversed','balance':0},where:'id=?',whereArgs:[saleId]);
    });
    await log('Sale cancelled','Sale #$saleId · $reason');
  }
  Future<void> recordRefund(int saleId,double amount,String reason) async {
    if(amount<=0||reason.trim().isEmpty)throw Exception('Enter a refund amount and reason.');
    await db.transaction((txn)async{
      final sale=(await txn.query('sales',where:'id=?',whereArgs:[saleId],limit:1)).first;
      if(sale['status']=='reversed')throw Exception('Cancelled sales cannot be refunded again.');
      final paid=(sale['paid'] as num).toDouble();
      final refunded=(await txn.rawQuery('SELECT COALESCE(SUM(amount),0) amount FROM refunds WHERE sale_id=?',[saleId])).first['amount'] as num;
      if(amount>paid-refunded.toDouble())throw Exception('Refund exceeds the amount received.');
      await txn.insert('refunds',{'sale_id':saleId,'amount':amount,'reason':reason,'created_at':stamp(),'restocked':0});
      final totalRefund=refunded.toDouble()+amount;
      await txn.update('sales',{'status':totalRefund>=paid-0.005?'refunded':'partially_refunded','balance':totalRefund>=paid-0.005?0:sale['balance']},where:'id=?',whereArgs:[saleId]);
    });
    await log('Refund recorded','Sale #$saleId · ${money.format(amount)}');
  }
  Future<int> addProduct(Map<String,Object?> v) async { final id=await db.insert('products',v); await log('Product created',v['name'].toString()); return id; }
  Future<void> log(String a,String d) => db.insert('activity',{'action':a,'details':d,'created_at':stamp()});
  Future<Map<String,double>> summary() async {
    final now=dayKey();
    final s=await db.rawQuery("SELECT COALESCE(SUM(total),0) sales,COALESCE(SUM(paid),0) paid,COALESCE(SUM(balance),0) debt FROM sales WHERE substr(created_at,1,10)=? AND status!='reversed'",[now]);
    final e=await db.rawQuery("SELECT COALESCE(SUM(amount),0) amount FROM expenses WHERE substr(created_at,1,10)=?",[now]);
    final c=await db.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind) IN ('issued','owed') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END),0) qty FROM crate_ledger");
    final b=await db.rawQuery("SELECT COUNT(*) n FROM bookings WHERE status IN ('Pending','Confirmed','Ready')");
    final r=await db.rawQuery("SELECT COUNT(*) n FROM requests WHERE status IN ('Pending','Approved')");
    final pdt=await db.rawQuery("SELECT COUNT(*) n FROM products WHERE archived=0");
    return {'sales':(s.first['sales'] as num).toDouble(),'paid':(s.first['paid'] as num).toDouble(),'debt':(s.first['debt'] as num).toDouble(),'expenses':(e.first['amount'] as num).toDouble(),'crateDebt':(c.first['qty'] as num).toDouble(),'bookings':(b.first['n'] as num).toDouble(),'requests':(r.first['n'] as num).toDouble(),'products':(pdt.first['n'] as num).toDouble()};
  }
  Future<void> recordSale({required int? customerId,required List<CartLine> lines,required double paid,required String method,double discount=0}) async {
    if(lines.isEmpty) throw Exception('Add at least one product.');
    await db.transaction((txn) async {
      double subtotal=0; for(final l in lines){subtotal+=l.qty*l.price;}
      if(discount<0||discount>subtotal)throw Exception('Discount must be between zero and the subtotal.');
      final total=subtotal-discount;
      if(paid<0||paid>total) throw Exception('Payment must be between zero and the sale total after discount.');
      final ref='SAL-${DateTime.now().millisecondsSinceEpoch}';
      final saleId=await txn.insert('sales',{'ref':ref,'customer_id':customerId,'subtotal':subtotal,'discount':discount,'total':total,'paid':paid,'balance':total-paid,'status':total-paid<0.01?'paid':'completed','created_at':stamp()});
      for(final l in lines){
        final pr=(await txn.query('products',where:'id=?',whereArgs:[l.productId],limit:1)).first;
        final factor=l.unit=='crate'?(pr['units_per_crate'] as num).toInt():l.unit=='pack'?(pr['units_per_pack'] as num).toInt():1;
        final type=pr['product_type'].toString();
        if((l.unit=='crate'&&type!='bottled')||(type=='canned'&&l.unit!='can')||(type=='wine_spirits'&&l.unit!='bottle')||(type=='bottled'&&!['bottle','crate'].contains(l.unit))) throw Exception('Invalid selling unit for ${pr['name']}.');
        final bottles=(l.qty*factor).round(); final stock=pr['stock_bottles'] as int;
        if(stock<bottles) throw Exception('Insufficient stock for ${pr['name']}. Available: $stock bottles.');
        await txn.update('products',{'stock_bottles':stock-bottles},where:'id=?',whereArgs:[l.productId]);
        await txn.insert('sale_items',{'sale_id':saleId,'product_id':l.productId,'qty':l.qty,'unit':l.unit,'unit_price':l.price,'line_total':l.qty*l.price,'cost_total':l.qty*(pr['cost_price'] as num).toDouble()*factor});
        await txn.insert('stock_movements',{'product_id':l.productId,'qty_bottles':-bottles,'kind':'sale','reference':ref,'created_at':stamp()});
        if(type=='bottled'&&l.unit=='crate'&&customerId!=null){
          final crateType='${pr['name']} (${(pr['units_per_crate'] as num).toInt()} bottles/crate)';
          await txn.insert('crate_ledger',{'customer_id':customerId,'crate_type':crateType,'qty':l.qty.round(),'kind':'issued','value':0,'created_at':stamp(),'note':'Sale $ref · customer collection'});
          await txn.insert('activity',{'action':'Crates issued on sale','details':'$ref · ${l.qty.round()} × $crateType','created_at':stamp()});
        }
      }
      if(paid>0) await txn.insert('payments',{'sale_id':saleId,'customer_id':customerId,'amount':paid,'method':method,'reference':'PAY-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
    });
    await log('Sale recorded','Payment: ${money.format(paid)}');
  }
  Future<void> addPayment(int saleId,int? customerId,double amount,String method) async => db.transaction((txn) async {
    final s=(await txn.query('sales',where:'id=?',whereArgs:[saleId])).first; final bal=(s['balance'] as num).toDouble();
    if(amount<=0||amount>bal) throw Exception('Payment exceeds outstanding balance.');
    await txn.insert('payments',{'sale_id':saleId,'customer_id':customerId,'amount':amount,'method':method,'reference':'PAY-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
    final priorRefund=(await txn.rawQuery('SELECT COALESCE(SUM(amount),0) amount FROM refunds WHERE sale_id=?',[saleId])).first['amount'] as num;
    final nextBalance=bal-amount;final nextPaid=(s['paid'] as num).toDouble()+amount;
    final nextStatus=priorRefund.toDouble()>0?(priorRefund.toDouble()>=nextPaid?'refunded':'partially_refunded'):(nextBalance<0.01?'paid':'partial');
    await txn.update('sales',{'paid':nextPaid,'balance':nextBalance,'status':nextStatus},where:'id=?',whereArgs:[saleId]);
  });
  Future<void> addCrate({int? customerId,required String type,required int qty,required String kind,double value=0,String? note}) async {
    if(customerId==null) throw Exception('Select a customer for every crate movement.');
    final movement=kind.toLowerCase().trim();
    if(type.trim().isEmpty || (movement!='charge' && movement!='charge_payment' && qty<=0) || ((movement=='charge'||movement=='charge_payment') && value<=0)) throw Exception('Enter a crate type and a positive physical quantity or monetary amount.');
    if(!['issued','owed','returned','settled','charge','charge_payment'].contains(movement)) throw Exception('Use issued, owed, returned, settled, charge, or charge payment.');
    await db.transaction((txn) async {
      final rows=await txn.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind) IN ('issued','owed') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END),0) balance FROM crate_ledger WHERE customer_id=? AND lower(crate_type)=lower(?)",[customerId,type.trim()]);
      final balance=(rows.first['balance'] as num).toInt();
      if(['returned','settled'].contains(movement) && qty>balance) throw Exception('Cannot settle more crates than owed. Current balance: $balance.');
      if(movement=='charge_payment'){final chargeRows=await txn.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind)='charge' THEN value WHEN lower(kind)='charge_payment' THEN -value ELSE 0 END),0) balance FROM crate_ledger WHERE customer_id=? AND lower(crate_type)=lower(?)",[customerId,type.trim()]);final due=(chargeRows.first['balance'] as num).toDouble();if(value>due+0.005)throw Exception('Charge payment exceeds the outstanding monetary charge of ${money.format(due)}.');}
      await txn.insert('crate_ledger',{'customer_id':customerId,'crate_type':type.trim(),'qty':qty,'kind':movement,'value':value,'created_at':stamp(),'note':note});
      await txn.insert('activity',{'action':'Crate movement','details':'Customer #$customerId · $movement · $qty × $type','created_at':stamp()});
    });
  }
  Future<List<Map<String,Object?>>> crateBalances() async => db.rawQuery("SELECT c.id customer_id,c.name customer_name,l.crate_type,SUM(CASE WHEN lower(l.kind) IN ('issued','owed') THEN l.qty WHEN lower(l.kind) IN ('returned','settled') THEN -l.qty ELSE 0 END) balance,MAX(l.created_at) updated_at FROM crate_ledger l LEFT JOIN customers c ON c.id=l.customer_id GROUP BY l.customer_id,lower(l.crate_type) HAVING balance>0 ORDER BY c.name,l.crate_type");
  Future<String> exportCustomerStatementPdf(int customerId) async {
    final customerRows=await db.query('customers',where:'id=?',whereArgs:[customerId],limit:1);
    if(customerRows.isEmpty) throw Exception('Customer not found.');
    final customer=customerRows.first;
    final statements=await customerStatement(customerId);
    final payments=await paymentHistory(customerId);
    final settings=await rows('settings',order:'key ASC');
    final store={for(final x in settings)x['key'].toString():x['value'].toString()};
    final doc=pw.Document();
    doc.addPage(pw.MultiPage(build:(ctx)=>[
      pw.Text(store['business_name']??'CHESSE Drink Store',style:pw.TextStyle(fontSize:20,fontWeight:pw.FontWeight.bold)),
      if((store['business_address']??'').isNotEmpty)pw.Text(store['business_address']!),
      if((store['business_phone']??'').isNotEmpty)pw.Text('Tel: ${store['business_phone']}'),
      pw.SizedBox(height:12),
      pw.Text('CUSTOMER STATEMENT',style:pw.TextStyle(fontSize:16,fontWeight:pw.FontWeight.bold)),
      pw.Text('Customer: ${customer['name']}'),
      if((customer['phone']??'').toString().isNotEmpty)pw.Text('Phone: ${customer['phone']}'),
      if((customer['address']??'').toString().isNotEmpty)pw.Text('Address: ${customer['address']}'),
      pw.SizedBox(height:12),
      pw.Text('Sales and bookings',style:pw.TextStyle(fontWeight:pw.FontWeight.bold)),
      pw.Table.fromTextArray(headers:['Type / Ref','Date','Total','Paid','Balance','Status'],data:statements.map((x)=>['${x['kind']} ${x['ref']}','${x['created_at']}',money.format(x['total']),money.format(x['paid']),money.format(x['balance']),'${x['status']}']).toList()),
      pw.SizedBox(height:12),
      pw.Text('Payment history',style:pw.TextStyle(fontWeight:pw.FontWeight.bold)),
      pw.Table.fromTextArray(headers:['Date','Reference','Type','Method','Amount'],data:payments.map((x)=>['${x['created_at']}','${x['reference']}','${x['source']}','${x['method']}',money.format(x['amount'])]).toList()),
      pw.SizedBox(height:12),
      pw.Text('Generated: ${stamp()}',style:const pw.TextStyle(fontSize:9)),
    ]));
    final root=await getApplicationDocumentsDirectory();
    final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Customer Reports'));
    await dir.create(recursive:true);
    final safe=customer['name'].toString().replaceAll(RegExp(r'[^A-Za-z0-9_-]+'),'_');
    final file=File(p.join(dir.path,'statement_${safe}_${DateTime.now().millisecondsSinceEpoch}.pdf'));
    await file.writeAsBytes(await doc.save(),flush:true);
    return file.path;
  }
  Future<List<Map<String,Object?>>> customerStatement(int customerId) async => db.rawQuery("SELECT s.id,s.ref,s.total,s.paid,s.balance,s.status,s.created_at,'Sale' kind FROM sales s WHERE s.customer_id=? UNION ALL SELECT b.id,b.ref,b.total,(b.deposit-COALESCE((SELECT SUM(br.amount) FROM booking_refunds br WHERE br.booking_id=b.id),0)) paid,(b.total-b.deposit+COALESCE((SELECT SUM(br.amount) FROM booking_refunds br WHERE br.booking_id=b.id),0)) balance,b.status,b.created_at,'Booking' kind FROM bookings b WHERE b.customer_id=? AND b.status NOT IN ('Fulfilled','Collected') ORDER BY created_at DESC",[customerId,customerId]);
  Future<Map<String,double>> customerAccountSummary(int customerId) async {
    final payments=await paymentHistory(customerId);
    final received=payments.fold<double>(0,(sum,row)=>sum+(row['amount'] as num).toDouble());
    final debtRows=await db.rawQuery("SELECT COALESCE(SUM(balance),0) amount FROM sales WHERE customer_id=? AND status!='reversed'",[customerId]);
    final crateRows=await db.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind) IN ('issued','owed') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END),0) amount FROM crate_ledger WHERE customer_id=? AND lower(kind) NOT IN ('charge','charge_payment')",[customerId]);
    final purchaseRows=await db.rawQuery("SELECT COALESCE(SUM(s.total),0) total FROM sales s WHERE s.customer_id=? AND s.status!='reversed'",[customerId]);
    final refundRows=await db.rawQuery("SELECT COALESCE(SUM(r.amount),0) amount FROM refunds r JOIN sales s ON s.id=r.sale_id WHERE s.customer_id=? AND s.status!='reversed'",[customerId]);
    return {'payments':received,'debt':(debtRows.first['amount'] as num).toDouble(),'crates':(crateRows.first['amount'] as num).toDouble(),'purchases':((purchaseRows.first['total'] as num).toDouble()-(refundRows.first['amount'] as num).toDouble()).clamp(0.0,double.infinity)};
  }
  Future<List<Map<String,Object?>>> customerActivity(int customerId) async => db.rawQuery("""
    SELECT * FROM (
      SELECT s.created_at created_at,'Collection' event,'Collected '||i.qty||' '||i.unit||' of '||p.name details,s.ref reference,i.line_total amount,s.status status
      FROM sale_items i JOIN sales s ON s.id=i.sale_id JOIN products p ON p.id=i.product_id WHERE s.customer_id=? AND s.status!='reversed'
      UNION ALL
      SELECT p.created_at,'Payment',p.method||' payment received',p.reference,p.amount,'Received'
      FROM payments p WHERE p.customer_id=?
      UNION ALL
      SELECT b.created_at,'Booking','Booked order '||b.ref,b.ref,b.total,b.status
      FROM bookings b WHERE b.customer_id=?
      UNION ALL
      SELECT l.created_at,'Crate',lower(l.kind)||' '||l.qty||' empty '||l.crate_type||' crate(s)','CRATE-'||l.id,l.qty,l.kind
      FROM crate_ledger l WHERE l.customer_id=? AND lower(l.kind) IN ('issued','owed','returned','settled')
      UNION ALL
      SELECT r.created_at,'Refund','Refund issued: '||r.reason,'REF-'||r.id,-r.amount,'Refund'
      FROM refunds r JOIN sales s ON s.id=r.sale_id WHERE s.customer_id=?
      UNION ALL
      SELECT br.created_at,'Refund','Booking refund: '||br.reason,'BREF-'||br.id,-br.amount,'Refund'
      FROM booking_refunds br JOIN bookings b ON b.id=br.booking_id WHERE b.customer_id=?
    ) ORDER BY created_at DESC
  """,[customerId,customerId,customerId,customerId,customerId,customerId]);
  Future<void> fulfillBooking(int bookingId) async {
    await db.transaction((txn) async {
      final booking=(await txn.query('bookings',where:'id=?',whereArgs:[bookingId],limit:1)).first;
      if(booking['status']!='Ready') throw Exception('Mark the booking Ready before fulfilling it.');
      final items=await txn.query('booking_items',where:'booking_id=?',whereArgs:[bookingId]);
      if(items.isEmpty) throw Exception('This booking has no product lines.');
      final ref=booking['ref'].toString();final total=(booking['total'] as num).toDouble();final deposit=(booking['deposit'] as num).toDouble();
      if(deposit<0||deposit>total) throw Exception('Booking deposit is invalid.');
      final saleId=await txn.insert('sales',{'ref':'FUL-'+ref,'customer_id':booking['customer_id'],'subtotal':total,'discount':0,'total':total,'paid':deposit,'balance':total-deposit,'status':deposit>=total?'paid':'completed','created_at':stamp(),'notes':'Fulfilled booking '+ref});
      for(final item in items){
        final product=(await txn.query('products',where:'id=?',whereArgs:[item['product_id']])).first;
        final unit=item['unit'];final factor=unit=='crate'?(product['units_per_crate'] as num).toInt():unit=='pack'?(product['units_per_pack'] as num).toInt():1;
        final bottles=((item['qty'] as num)*factor).round();final stock=product['stock_bottles'] as int;
        if(stock<bottles)throw Exception('Insufficient stock to fulfil '+product['name'].toString()+'.');
        final line=(item['qty'] as num).toDouble()*(item['unit_price'] as num).toDouble();
        await txn.update('products',{'stock_bottles':stock-bottles},where:'id=?',whereArgs:[item['product_id']]);
        await txn.insert('sale_items',{'sale_id':saleId,'product_id':item['product_id'],'qty':item['qty'],'unit':unit,'unit_price':item['unit_price'],'line_total':line,'cost_total':(item['qty'] as num).toDouble()*(product['cost_price'] as num).toDouble()*factor});
        await txn.insert('stock_movements',{'product_id':item['product_id'],'qty_bottles':-bottles,'kind':'booking_fulfilment','reference':ref,'created_at':stamp()});
        if(product['product_type']=='bottled'&&unit=='crate'&&booking['customer_id']!=null){
          final crateType='${product['name']} (${(product['units_per_crate'] as num).toInt()} bottles/crate)';
          final crateQty=(item['qty'] as num).round();
          await txn.insert('crate_ledger',{'customer_id':booking['customer_id'],'crate_type':crateType,'qty':crateQty,'kind':'issued','value':0,'created_at':stamp(),'note':'Booking fulfilment $ref · customer collection'});
          await txn.insert('activity',{'action':'Crates issued on booking collection','details':'$ref · $crateQty × $crateType','created_at':stamp()});
        }
      }
      if(deposit>0)await txn.insert('payments',{'sale_id':saleId,'customer_id':booking['customer_id'],'amount':deposit,'method':'Deposit','reference':'DEP-'+DateTime.now().microsecondsSinceEpoch.toString(),'created_at':stamp(),'note':'Booking deposit'});
      await txn.update('bookings',{'status':'Collected'},where:'id=?',whereArgs:[bookingId]);
      await txn.insert('activity',{'action':'Booking fulfilled','details':ref,'created_at':stamp()});
    });
  }
  Future<void> cancelBooking(int bookingId,double refundAmount,String reason) async {
    if(refundAmount<0) throw Exception('Refund cannot be negative.');
    await db.transaction((txn)async{
      final rows=await txn.query('bookings',where:'id=?',whereArgs:[bookingId],limit:1);
      if(rows.isEmpty)throw Exception('Booking not found.');
      final b=rows.first;
      if(!['Pending','Confirmed','Ready'].contains(b['status']))throw Exception('Only unfulfilled bookings can be cancelled.');
      final deposit=(b['deposit'] as num).toDouble();
      final alreadyRows=await txn.rawQuery('SELECT COALESCE(SUM(amount),0) amount FROM booking_refunds WHERE booking_id=?',[bookingId]);
      final already=(alreadyRows.first['amount'] as num).toDouble();
      if(refundAmount>deposit-already+0.005)throw Exception('Refund exceeds the unrefunded deposit.');
      if(refundAmount>0)await txn.insert('booking_refunds',{'booking_id':bookingId,'amount':refundAmount,'reason':reason.trim().isEmpty?'Booking cancellation':reason.trim(),'created_at':stamp(),'reference':'BREF-${DateTime.now().microsecondsSinceEpoch}'});
      await txn.update('bookings',{'status':'Cancelled'},where:'id=?',whereArgs:[bookingId]);
      await txn.insert('activity',{'action':'Booking cancelled','details':'${b['ref']} · Refund ${money.format(refundAmount)} · Deposit retained ${money.format(deposit-already-refundAmount)}','created_at':stamp()});
    });
  }
  Future<void> changeBookingStatus(int bookingId,String nextStatus) async {
    await db.transaction((txn)async{
      final rows=await txn.query('bookings',where:'id=?',whereArgs:[bookingId],limit:1);
      if(rows.isEmpty)throw Exception('Booking not found.');
      final b=rows.first;final current=b['status'].toString();
      final allowed=current=='Pending'?['Confirmed','Cancelled']:current=='Confirmed'?['Ready','Cancelled']:current=='Ready'?['Cancelled']:<String>[];
      if(!allowed.contains(nextStatus))throw Exception('Invalid booking status change: $current → $nextStatus.');
      await txn.update('bookings',{'status':nextStatus},where:'id=?',whereArgs:[bookingId]);
      await txn.insert('activity',{'action':'Booking status changed','details':'${b['ref']} · $current → $nextStatus','created_at':stamp()});
    });
  }
  Future<void> addBookingDeposit(int bookingId,double amount,String method) async {
    if(amount<=0)throw Exception('Deposit must be greater than zero.');
    await db.transaction((txn)async{
      final b=(await txn.query('bookings',where:'id=?',whereArgs:[bookingId],limit:1)).first;
      if(['Collected','Cancelled'].contains(b['status']))throw Exception('This booking cannot accept another deposit.');
      final total=(b['total'] as num).toDouble();final current=(b['deposit'] as num).toDouble();
      if(current+amount>total)throw Exception('Deposit cannot exceed the booking total.');
      await txn.update('bookings',{'deposit':current+amount},where:'id=?',whereArgs:[bookingId]);
      final ref=b['ref'].toString();final saleRows=await txn.query('sales',where:'notes=?',whereArgs:['Fulfilled booking '+ref],limit:1);
      if(saleRows.isNotEmpty){final sale=saleRows.first;final paid=(sale['paid'] as num).toDouble()+amount;final balance=((sale['total'] as num).toDouble()-paid).clamp(0.0,double.infinity);await txn.update('sales',{'paid':paid,'balance':balance,'status':balance==0?'paid':'completed'},where:'id=?',whereArgs:[sale['id']]);await txn.insert('payments',{'sale_id':sale['id'],'customer_id':b['customer_id'],'amount':amount,'method':method,'reference':'BDEP-SALE-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp(),'note':'Additional booking deposit'});}
      await txn.insert('booking_payments',{'booking_id':bookingId,'amount':amount,'method':method,'reference':'BDEP-${DateTime.now().microsecondsSinceEpoch}','created_at':stamp()});
      await txn.insert('activity',{'action':'Booking deposit received','details':'${b['ref']} · ${money.format(amount)}','created_at':stamp()});
    });
  }
  Future<List<Map<String,Object?>>> crateCharges() async => db.rawQuery("SELECT c.name customer_name,l.crate_type,SUM(CASE WHEN lower(l.kind)='charge' THEN l.value WHEN lower(l.kind)='charge_payment' THEN -l.value ELSE 0 END) amount,MAX(l.created_at) updated_at FROM crate_ledger l LEFT JOIN customers c ON c.id=l.customer_id WHERE lower(l.kind) IN ('charge','charge_payment') GROUP BY l.customer_id,lower(l.crate_type) HAVING amount>0 ORDER BY c.name");
  Future<double> totalCrateCharges() async {final r=await db.rawQuery("SELECT COALESCE(SUM(CASE WHEN lower(kind)='charge' THEN value WHEN lower(kind)='charge_payment' THEN -value ELSE 0 END),0) amount FROM crate_ledger WHERE lower(kind) IN ('charge','charge_payment')");return (r.first['amount'] as num).toDouble();}
  Future<void> addExpense(String category,double amount,String note) async { if(amount<=0) throw Exception('Enter a valid amount.'); await db.insert('expenses',{'category':category,'amount':amount,'note':note,'created_at':stamp()}); await log('Expense recorded','$category · ${money.format(amount)}'); }
  Future<void> restoreBackup(String sourcePath) async {
    final candidate=await openDatabase(sourcePath,readOnly:true);
    try {
      final integrity=await candidate.rawQuery('PRAGMA integrity_check');
      if(integrity.isEmpty||integrity.first.values.first.toString().toLowerCase()!='ok')throw Exception('Backup failed SQLite integrity validation.');
      final tables=await candidate.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final names=tables.map((r)=>r['name'].toString()).toSet();
      for(final required in ['customers','products','sales','sale_items','payments','crate_ledger','bookings','booking_items','requests','expenses','settings']){if(!names.contains(required))throw Exception('This is not a CHESSE database backup. Missing table: $required');}
      final versionRows=await candidate.rawQuery('PRAGMA user_version');final backupVersion=(versionRows.first.values.first as num).toInt();if(backupVersion>5)throw Exception('This backup was created by a newer app version. Update CHESSE before restoring it.');
    } finally {await candidate.close();}
    final root=await getApplicationDocumentsDirectory();
    final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager'));await dir.create(recursive:true);
    final target=File(p.join(dir.path,'chesse_drink_store.db'));
    final safety=File(p.join(dir.path,'Recovery Backups','pre_restore_${DateTime.now().millisecondsSinceEpoch}.db'));
    await safety.parent.create(recursive:true);
    await _db?.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');await _db?.close();_db=null;
    if(await target.exists())await target.copy(safety.path);
    try {await File(sourcePath).copy(target.path);await init();await log('Database restored','Backup imported; previous database saved to ${safety.path}');}
    catch(e){await _db?.close();_db=null;if(await safety.exists())await safety.copy(target.path);await init();throw Exception('Restore failed; previous data was recovered. $e');}
  }

  Future<Map<String,double>> financialReport({DateTime? from,DateTime? to}) async {
    final start=from==null?null:DateFormat('yyyy-MM-dd').format(from);
    final end=to==null?null:DateFormat('yyyy-MM-dd').format(to.add(const Duration(days:1)));
    final dateClauses=<String>[];final dateArgs=<Object?>[];
    if(start!=null){dateClauses.add('substr(created_at,1,10) >= ?');dateArgs.add(start);}
    if(end!=null){dateClauses.add('substr(created_at,1,10) < ?');dateArgs.add(end);}
    final where=[...dateClauses,'status != ?'].join(' AND ');
    final args=[...dateArgs,'reversed'];
    final sales=await db.rawQuery('SELECT COALESCE(SUM(total),0) total,COALESCE(SUM(paid),0) paid,COALESCE(SUM(balance),0) debt,COUNT(*) count FROM sales WHERE $where',args);
    final costDateClauses=<String>[];if(start!=null)costDateClauses.add('substr(s.created_at,1,10) >= ?');if(end!=null)costDateClauses.add('substr(s.created_at,1,10) < ?');
    final cost=await db.rawQuery('SELECT COALESCE(SUM(i.cost_total),0) cost FROM sale_items i JOIN sales s ON s.id=i.sale_id WHERE ${[...costDateClauses,'s.status != ?'].join(' AND ')}',args);
    final expenseWhere=dateClauses.isEmpty?'1=1':dateClauses.join(' AND ');
    final expense=await db.rawQuery('SELECT COALESCE(SUM(amount),0) amount FROM expenses WHERE $expenseWhere',dateArgs);
    final refund=await db.rawQuery('SELECT COALESCE(SUM(r.amount),0) amount FROM refunds r JOIN sales s ON s.id=r.sale_id WHERE ${expenseWhere.replaceAll('created_at','r.created_at')} AND s.status!=?', [...dateArgs,'reversed']);
    final gross=(sales.first['total'] as num).toDouble();final paid=(sales.first['paid'] as num).toDouble();
    final refunds=(refund.first['amount'] as num).toDouble();final revenue=gross-refunds;final cash=paid-refunds;
    final cogs=(cost.first['cost'] as num).toDouble();final expenses=(expense.first['amount'] as num).toDouble();
    return {'sales':revenue,'grossSales':gross,'paid':cash,'refunds':refunds,'debt':(sales.first['debt'] as num).toDouble(),'cost':cogs,'expenses':expenses,'grossProfit':revenue-cogs,'netProfit':revenue-cogs-expenses,'count':(sales.first['count'] as num).toDouble()};
  }
  Future<String> exportFinancialCsv({DateTime? from,DateTime? to}) async {
    final report=await financialReport(from:from,to:to);
    String cell(String value)=>'"'+value.replaceAll('"','""')+'"';
    final rows=<List<String>>[
      ['Metric','Amount'],
      ['Sales',report['sales'].toString()],
      ['Cash received',report['paid'].toString()],
      ['Outstanding debt',report['debt'].toString()],
      ['Cost of goods sold',report['cost'].toString()],
      ['Gross profit',report['grossProfit'].toString()],
      ['Expenses',report['expenses'].toString()],
      ['Net profit',report['netProfit'].toString()],
      ['Transactions',report['count'].toString()],
      ['Generated',stamp()],
    ];
    final csv=rows.map((r)=>r.map(cell).join(',')).join('\n');
    final root=await getApplicationDocumentsDirectory();
    final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Exported Reports'));
    await dir.create(recursive:true);
    final file=File(p.join(dir.path,'financial_report_${DateTime.now().millisecondsSinceEpoch}.csv'));
    await file.writeAsString(csv,flush:true);
    await log('Report exported',file.path);
    return file.path;
  }
  Future<void> convertRequestToBooking(int requestId) async {
    await db.transaction((txn) async {
      final request=(await txn.query('requests',where:'id=?',whereArgs:[requestId],limit:1)).first;
      if(request['status']=='Converted') throw Exception('This request has already been converted.');
      if(request['status']=='Rejected') throw Exception('Rejected requests cannot be converted.');
      final items=await txn.query('request_items',where:'request_id=?',whereArgs:[requestId]);
      if(items.isEmpty) throw Exception('This request has no product lines.');
      final customerId=request['customer_id'] as int;
      final ref='BKG-REQ-'+request['id'].toString()+'-'+DateTime.now().millisecondsSinceEpoch.toString();
      double total=0;
      final resolved=<Map<String,Object?>>[];
      for(final item in items){
        final matches=await txn.query('products',where:'lower(name)=lower(?) AND archived=0',whereArgs:[item['product_name']],limit:1);
        if(matches.isEmpty) throw Exception('Add "${item['product_name']}" to inventory before converting this request.');
        final product=matches.first;
        final unit=(item['unit']??'crate').toString().toLowerCase();
        final price=unit=='crate'?(product['crate_price'] as num).toDouble():unit=='pack'?(product['sell_price'] as num).toDouble()*(product['bottles_per_pack'] as num).toDouble():(product['sell_price'] as num).toDouble();
        final line=(item['qty'] as num).toDouble()*price;
        total+=line;
        resolved.add({'product_id':product['id'],'qty':item['qty'],'unit':unit,'unit_price':price});
      }
      final bookingId=await txn.insert('bookings',{'customer_id':customerId,'ref':ref,'required_date':request['required_date']??dayKey(),'status':'Pending','total':total,'deposit':0,'notes':'Converted from request ${request['ref']}','created_at':stamp()});
      for(final item in resolved){await txn.insert('booking_items',{'booking_id':bookingId,...item});}
      await txn.update('requests',{'status':'Converted'},where:'id=?',whereArgs:[requestId]);
      await txn.insert('activity',{'action':'Request converted to booking','details':'${request['ref']} → $ref','created_at':stamp()});
    });
  }
  Future<String> backup() async {
    final checkpoint=await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    if(checkpoint.isNotEmpty&&(checkpoint.first['busy'] as num? ?? 0)>0)throw Exception('Database is busy. Close active operations and retry the backup.');
    final root=await getApplicationDocumentsDirectory();final source=File(db.path);
    if(!await source.exists())throw Exception('The live database file could not be found.');
    final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Recovery Backups'));await dir.create(recursive:true);
    final target=File(p.join(dir.path,'backup_${DateTime.now().millisecondsSinceEpoch}.db'));
    await source.copy(target.path);
    try{final check=await openDatabase(target.path,readOnly:true);try{final result=await check.rawQuery('PRAGMA integrity_check');if(result.isEmpty||result.first.values.first.toString().toLowerCase()!='ok')throw Exception('Backup integrity verification failed.');}finally{await check.close();}}catch(e){if(await target.exists())await target.delete();throw Exception('Backup was not verified and has been discarded. $e');}
    return target.path;
  }
  Future<void> backupIfDue() async {
    final prefs=await SharedPreferences.getInstance();final today=dayKey();
    if(prefs.getString('last_auto_backup')==today)return;
    await backup();await prefs.setString('last_auto_backup',today);
    final dir=Directory(p.join((await getApplicationDocumentsDirectory()).path,'CHESSE Drink Store Manager','Recovery Backups'));
    final files=await dir.list().where((x)=>x is File && p.basename(x.path).startsWith('backup_')).cast<File>().toList();
    files.sort((a,b)=>b.path.compareTo(a.path));for(final old in files.skip(30)){await old.delete();}
  }
  Future<List<Map<String,Object?>>> cashFlow({DateTime? from,DateTime? to}) async {
    final clauses=<String>[];final args=<Object?>[];
    if(from!=null){clauses.add('substr(created_at,1,10)>=?');args.add(dayKey(from));}
    if(to!=null){clauses.add('substr(created_at,1,10)<=?');args.add(dayKey(to));}
    String filtered(String alias)=>clauses.isEmpty?'1=1':clauses.map((x)=>x.replaceAll('created_at','$alias.created_at')).join(' AND ');
    return db.rawQuery("SELECT 'Sale payment' kind,'IN' direction,p.amount,p.method,p.created_at,p.reference FROM payments p WHERE ${filtered('p')} UNION ALL SELECT 'Booking deposit' kind,'IN' direction,bp.amount,bp.method,bp.created_at,bp.reference FROM booking_payments bp JOIN bookings b ON b.id=bp.booking_id WHERE ${filtered('bp')} AND b.status NOT IN ('Fulfilled','Collected') UNION ALL SELECT 'Expense' kind,'OUT' direction,e.amount,e.category method,e.created_at,'EXP-'||e.id reference FROM expenses e WHERE ${filtered('e')} UNION ALL SELECT 'Supplier payment' kind,'OUT' direction,pp.amount,pp.method,pp.created_at,pp.reference FROM purchase_payments pp WHERE ${filtered('pp')} UNION ALL SELECT 'Refund' kind,'OUT' direction,r.amount,r.reason method,r.created_at,'REF-'||r.id reference FROM refunds r WHERE ${filtered('r')} UNION ALL SELECT 'Booking refund' kind,'OUT' direction,br.amount,br.reason method,br.created_at,br.reference FROM booking_refunds br WHERE ${filtered('br')} ORDER BY created_at DESC",[...args,...args,...args,...args,...args,...args]);
  }
  Future<String> exportCashFlowCsv({DateTime? from,DateTime? to}) async {
    final data=await cashFlow(from:from,to:to);
    String cell(Object? v)=>'"'+(v?.toString()??'').replaceAll('"','""')+'"';
    final rows=<List<Object?>>[['Type','Direction','Amount','Method / Details','Date','Reference'],...data.map((r)=>[r['kind'],r['direction'],r['amount'],r['method'],r['created_at'],r['reference']])];
    final csv=rows.map((r)=>r.map(cell).join(',')).join('\n');
    final root=await getApplicationDocumentsDirectory();final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Exported Reports'));await dir.create(recursive:true);
    final file=File(p.join(dir.path,'cash_flow_${DateTime.now().millisecondsSinceEpoch}.csv'));await file.writeAsString(csv,flush:true);return file.path;
  }
  Future<String> exportTransactionsCsv({DateTime? from,DateTime? to}) async {
    final clauses=<String>[];final args=<Object?>[];
    if(from!=null){clauses.add('substr(s.created_at,1,10)>=?');args.add(dayKey(from));}
    if(to!=null){clauses.add('substr(s.created_at,1,10)<=?');args.add(dayKey(to));}
    final where=clauses.isEmpty?'1=1':clauses.join(' AND ');
    final data=await db.rawQuery('SELECT s.ref,s.created_at,c.name customer,s.subtotal,s.discount,s.total,s.paid,s.balance,s.status FROM sales s LEFT JOIN customers c ON c.id=s.customer_id WHERE $where ORDER BY s.id DESC',args);
    String cell(Object? v)=>'"'+(v?.toString()??'').replaceAll('"','""')+'"';
    final csv=[['Reference','Date','Customer','Subtotal','Discount','Total','Paid','Balance','Status'],...data.map((r)=>['ref','created_at','customer','subtotal','discount','total','paid','balance','status'].map((k)=>r[k]).toList())].map((r)=>r.map(cell).join(',')).join('\n');
    final root=await getApplicationDocumentsDirectory();final dir=Directory(p.join(root.path,'CHESSE Drink Store Manager','Exported Reports'));await dir.create(recursive:true);
    final file=File(p.join(dir.path,'sales_transactions_${DateTime.now().millisecondsSinceEpoch}.csv'));await file.writeAsString(csv,flush:true);return file.path;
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


class CustomersPage extends StatefulWidget {
 const CustomersPage({super.key});
 @override State<CustomersPage> createState()=>_CustomersPageState();
}
class _CustomersPageState extends State<CustomersPage> {
 String query='';
 @override Widget build(BuildContext c) => PageShell(title:'Customers',
  action:IconButton.filled(onPressed:()=>showForm(c,'Add customer',[
   const FormFieldSpec('name','Customer name'),
   const FormFieldSpec('phone','Phone',required:false),
   const FormFieldSpec('address','Address',required:false),
   const FormFieldSpec('category','Category',required:false),
   const FormFieldSpec('notes','Notes',required:false)
  ],(v)async{await StoreDb.instance.addCustomer(v);setState((){});}),icon:const Icon(Icons.add)),
  child:Column(children:[
   TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search customers',border:OutlineInputBorder()),onChanged:(v)=>setState(()=>query=v)),
   Expanded(child:FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.rows('customers'),builder:(ctx,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    final rows=(s.data??[]).where((r)=>(r['name'].toString()+' '+(r['phone']??'').toString()).toLowerCase().contains(query.toLowerCase())).toList();
    if(rows.isEmpty)return empty('No customers found.');
    return ListView.builder(itemCount:rows.length,itemBuilder:(ctx,i){
     final r=rows[i];
     return Card(child:ListTile(title:Text(r['name'].toString()),subtitle:Text((r['phone']??'No phone').toString()),onTap:()=>Navigator.push(ctx,MaterialPageRoute(builder:(_)=>CustomerProfilePage(customer:r)))));
    });
   }))
  ]));
}
class CustomerProfilePage extends StatefulWidget {
 const CustomerProfilePage({super.key,required this.customer});
 final Map<String,Object?> customer;
 @override State<CustomerProfilePage> createState()=>_CustomerProfilePageState();
}
class _CustomerProfilePageState extends State<CustomerProfilePage>{
 late Map<String,Object?> customer;
 @override void initState(){super.initState();customer=Map<String,Object?>.from(widget.customer);}
 Future<void> edit() async {await showForm(context,'Edit customer',[FormFieldSpec('name','Customer name',initial:customer['name']?.toString()??''),FormFieldSpec('phone','Phone',required:false,initial:customer['phone']?.toString()??''),FormFieldSpec('address','Address',required:false,initial:customer['address']?.toString()??''),FormFieldSpec('category','Category',required:false,initial:customer['category']?.toString()??''),FormFieldSpec('notes','Notes',required:false,initial:customer['notes']?.toString()??'')],(v)async{await StoreDb.instance.updateCustomer(customer['id'] as int,v);if(mounted)setState(()=>customer={...customer,...v});});}
 @override Widget build(BuildContext c) {
  final id=customer['id'] as int;
  return Scaffold(appBar:AppBar(title:Text(customer['name'].toString()),actions:[IconButton(onPressed:()async{try{final path=await StoreDb.instance.exportCustomerStatementPdf(id);await Share.shareXFiles([XFile(path)],text:'Customer statement · ${customer['name']}');}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(e.toString())));}},icon:const Icon(Icons.picture_as_pdf),tooltip:'Export customer statement'),IconButton(onPressed:edit,icon:const Icon(Icons.edit),tooltip:'Edit customer')]),body:ListView(padding:const EdgeInsets.all(16),children:[
   Card(child:ListTile(title:Text(customer['name'].toString()),subtitle:Text((customer['phone']??'').toString()+' · '+(customer['address']??'').toString()))),
   FutureBuilder<Map<String,double>>(future:StoreDb.instance.customerAccountSummary(id),builder:(ctx,s){
    if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
    if(s.hasError)return Text('Account summary error: ${s.error}');
    final a=s.data??{};
    Widget metric(String label,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:blue),const SizedBox(height:8),Text(value,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17)),Text(label,style:const TextStyle(fontSize:12,color:Colors.grey))])));
    return GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.6,mainAxisSpacing:8,crossAxisSpacing:8,children:[
     metric('Payments made',money.format(a['payments']??0),Icons.payments),
     metric('Outstanding debt',money.format(a['debt']??0),Icons.account_balance_wallet),
     metric('Outstanding crates',(a['crates']??0).toInt().toString()+' crates',Icons.inventory_2),
     metric('Total purchases',money.format(a['purchases']??0),Icons.shopping_bag)
    ]);
   }),
   const Padding(padding:EdgeInsets.only(top:14,bottom:8),child:Text('Account activity · newest first',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17))),
   FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.customerActivity(id),builder:(ctx,s){
    if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
    if(s.hasError)return Text('Activity error: ${s.error}');
    final rows=s.data??[];if(rows.isEmpty)return const Text('No account activity yet.');
    return Column(children:rows.map((r)=>Card(child:ListTile(leading:Icon(r['event']=='Collection'?Icons.shopping_bag:r['event']=='Payment'?Icons.payments:r['event']=='Crate'?Icons.inventory_2:r['event']=='Refund'?Icons.undo:Icons.event),title:Text(r['details'].toString()),subtitle:Text('${r['created_at']} · ${r['reference']} · ${r['status']}'),trailing:r['event']=='Collection'||r['event']=='Booking'?Text(money.format(r['amount'])):null))).toList());
   }),
   FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.customerStatement(id),builder:(ctx,s){
    if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
    final rows=s.data??[];
    return Column(children:rows.map((r)=>Card(child:ListTile(title:Text('${r['kind']??'Sale'} · '+r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text('Paid '+money.format(r['paid'])+' · Balance '+money.format(r['balance']))))).toList());
   }),
   const Padding(padding:EdgeInsets.only(top:18,bottom:8),child:Text('Payment history',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17))),
   FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.paymentHistory(id),builder:(ctx,s){if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();final rows=s.data??[];if(rows.isEmpty)return const Text('No payments recorded.');return Column(children:rows.map((r)=>Card(child:ListTile(leading:const Icon(Icons.payments),title:Text(money.format(r['amount'])),subtitle:Text('${r['sale_ref']??'Payment'} · ${r['source']??'Payment'} · ${r['method']} · ${r['created_at']}')))).toList());}),
   FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.db.rawQuery("SELECT crate_type,SUM(CASE WHEN lower(kind) IN ('issued','owed') THEN qty WHEN lower(kind) IN ('returned','settled') THEN -qty ELSE 0 END) balance FROM crate_ledger WHERE customer_id=? GROUP BY lower(crate_type) HAVING balance>0",[id]),builder:(ctx,s){
    final rows=s.data??[];
    return Column(children:rows.map((r)=>ListTile(title:Text(r['crate_type'].toString()),trailing:Text(r['balance'].toString()+' owed'))).toList());
   })
  ]));
 }
}
class InventoryPage extends StatefulWidget {
 const InventoryPage({super.key});
 @override State<InventoryPage> createState()=>_InventoryPageState();
}
class _InventoryPageState extends State<InventoryPage> {
 Future<void> editProduct(Map<String,Object?> pdt) async {
  await showForm(context,'Edit product',[
   FormFieldSpec('name','Product name',initial:pdt['name'].toString()),
   FormFieldSpec('brand','Brand (optional)',required:false,initial:(pdt['brand']??'').toString()),
   FormFieldSpec('product_type','Category: bottled / canned / wine_spirits',initial:(pdt['product_type']??'bottled').toString()),
   FormFieldSpec('units_per_crate','Units per crate (bottled only)',number:true,initial:(pdt['units_per_crate']??24).toString()),
   FormFieldSpec('cost_price','Cost per individual bottle / can / unit',number:true,initial:pdt['cost_price'].toString()),
   FormFieldSpec('sell_price','Selling price per individual bottle / can / unit',number:true,initial:pdt['sell_price'].toString()),
   FormFieldSpec('crate_price','Selling price per crate (bottled only)',number:true,initial:pdt['crate_price'].toString()),
   FormFieldSpec('low_stock','Low-stock threshold (individual units)',number:true,initial:pdt['low_stock'].toString())
  ],(v)async{
   final type=v['product_type']!.trim().toLowerCase();
   if(!['bottled','canned','wine_spirits'].contains(type))throw Exception('Category must be bottled, canned, or wine_spirits.');
   final units=int.parse(v['units_per_crate']!);if(type=='bottled'&&units<=0)throw Exception('Units per crate must be greater than zero.');
   await StoreDb.instance.db.update('products',{'name':v['name'],'brand':v['brand'],'product_type':type,'category':type=='bottled'?'Bottled drinks':type=='canned'?'Canned drinks':'Wine and spirits','stock_unit':type=='canned'?'can':'bottle','packaging_type':type=='bottled'?'crate':type=='canned'?'can':'bottle','units_per_crate':type=='bottled'?units:1,'bottles_per_pack':1,'packs_per_crate':type=='bottled'?units:1,'cost_price':double.parse(v['cost_price']!),'sell_price':double.parse(v['sell_price']!),'crate_price':double.parse(v['crate_price']!),'low_stock':int.parse(v['low_stock']!)},where:'id=?',whereArgs:[pdt['id']]);
   if(mounted)setState((){});
  });
 }
 Future<void> addSupplier() async {await showForm(context,'Add supplier',[const FormFieldSpec('name','Supplier name'),const FormFieldSpec('phone','Phone',required:false),const FormFieldSpec('address','Address',required:false),const FormFieldSpec('notes','Notes',required:false)],(v)async{await StoreDb.instance.addSupplier(v);});}
 Future<void> stockDialog({required bool damaged}) async {
  final products=await StoreDb.instance.rows('products',where:'archived=0');
  final suppliers=damaged?<Map<String,Object?>>[]:await StoreDb.instance.rows('suppliers');
  if(!mounted||products.isEmpty)return;
  int productId=products.first['id'] as int;int? supplierId=suppliers.isEmpty?null:suppliers.first['id'] as int;
  final qty=TextEditingController(text:'1'),cost=TextEditingController(text:(products.first['cost_price'] as num).toString()),paid=TextEditingController(text:'0'),reason=TextEditingController(),expiry=TextEditingController(),note=TextEditingController();
  await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD){
   final selected=products.firstWhere((x)=>x['id']==productId);
   final isBottled=selected['product_type']=='bottled';
   final unitLabel=isBottled?'crates':'individual units';
   final factor=isBottled?(selected['units_per_crate'] as num).toInt():1;
   return AlertDialog(title:Text(damaged?'Record damaged / expired stock':'Restock existing product'),content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Existing product'),items:products.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){if(v!=null)setD((){productId=v;cost.text=products.firstWhere((x)=>x['id']==v)['cost_price'].toString();});}),
    if(!damaged&&suppliers.isNotEmpty)DropdownButtonFormField<int?>(value:supplierId,decoration:const InputDecoration(labelText:'Supplier'),items:[const DropdownMenuItem<int?>(value:null,child:Text('No supplier selected')),...suppliers.map((x)=>DropdownMenuItem<int?>(value:x['id'] as int,child:Text(x['name'].toString())))],onChanged:(v)=>setD(()=>supplierId=v)),
    TextField(controller:qty,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:damaged?'Damaged quantity in individual units':'Quantity purchased in $unitLabel')),
    if(isBottled)Padding(padding:const EdgeInsets.only(top:4),child:Text('1 crate = $factor bottles',style:const TextStyle(color:Colors.grey))),
    if(!damaged)TextField(controller:cost,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Purchase cost per individual bottle / can / unit')),
    if(!damaged)TextField(controller:paid,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount paid to supplier (0 if unpaid)')),
    if(damaged)TextField(controller:reason,decoration:const InputDecoration(labelText:'Damage / expiry reason')),
    if(damaged)TextField(controller:expiry,decoration:const InputDecoration(labelText:'Expiry date (YYYY-MM-DD, optional)')),
    TextField(controller:note,decoration:const InputDecoration(labelText:'Notes (optional)'))
   ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{
    final entered=double.parse(qty.text);if(entered<=0)throw Exception('Quantity must be greater than zero.');
    final individualQty=(entered*factor).round();
    if(damaged){await StoreDb.instance.recordDamagedStock(productId,individualQty,reason.text,note.text,expiryDate:expiry.text.trim().isEmpty?null:expiry.text.trim());}
    else{await StoreDb.instance.recordPurchase(productId:productId,qtyBottles:individualQty,costPerBottle:double.parse(cost.text),paidAmount:double.parse(paid.text),supplierId:supplierId,note:'Quantity entered: '+entered.toString()+' '+unitLabel+'. '+note.text);}
    if(ctx.mounted)Navigator.pop(ctx);if(mounted)setState((){});
   }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save'))]);
  }));
  qty.dispose();cost.dispose();paid.dispose();reason.dispose();expiry.dispose();note.dispose();
 }
 Future<void> move(Map<String,Object?> product,bool receive) async {
  final isBottled=product['product_type']=='bottled';
  final factor=isBottled?(product['units_per_crate'] as num).toInt():1;
  await showForm(context,receive?'Receive stock':'Adjust stock',[FormFieldSpec('qty',isBottled?'Crate quantity':'Individual unit quantity',number:true),const FormFieldSpec('note','Note',required:false)],(v)async{
   final entered=int.parse(v['qty']!);if(entered<=0)throw Exception('Quantity must be positive.');
   final qty=entered*factor;
   await StoreDb.instance.db.transaction((txn)async{
    final row=(await txn.query('products',where:'id=?',whereArgs:[product['id']])).first;
    final old=row['stock_bottles'] as int;final next=receive?old+qty:old-qty;
    if(next<0)throw Exception('Stock cannot become negative.');
    await txn.update('products',{'stock_bottles':next},where:'id=?',whereArgs:[product['id']]);
    await txn.insert('stock_movements',{'product_id':product['id'],'qty_bottles':receive?qty:-qty,'kind':receive?'purchase':'adjustment','created_at':stamp(),'note':(v['note']??'')+' · entered '+entered.toString()+(isBottled?' crates':' units')});
   });
   if(mounted)setState((){});
  });
 }
 Future<void> addProduct() async {
  await showForm(context,'Add product',[
   const FormFieldSpec('name','Product name'),
   const FormFieldSpec('brand','Brand (optional)',required:false),
   const FormFieldSpec('product_type','Category: bottled / canned / wine_spirits',initial:'bottled'),
   const FormFieldSpec('opening_qty','Opening quantity (crates for bottled; units otherwise)',number:true,initial:'0'),
   const FormFieldSpec('units_per_crate','Bottles per crate (bottled only)',number:true,initial:'24'),
   const FormFieldSpec('cost_price','Cost per individual bottle / can / unit',number:true,initial:'0'),
   const FormFieldSpec('sell_price','Selling price per individual bottle / can / unit',number:true,initial:'0'),
   const FormFieldSpec('crate_price','Selling price per crate (bottled only)',number:true,initial:'0'),
   const FormFieldSpec('low_stock','Low-stock threshold (individual units)',number:true,initial:'12')
  ],(v)async{
   final type=v['product_type']!.trim().toLowerCase();
   if(!['bottled','canned','wine_spirits'].contains(type))throw Exception('Category must be bottled, canned, or wine_spirits.');
   final entered=double.parse(v['opening_qty']!);final perCrate=int.parse(v['units_per_crate']!);
   if(entered<0||(type=='bottled'&&perCrate<=0))throw Exception('Check opening quantity and units per crate.');
   final stock=(entered*(type=='bottled'?perCrate:1)).round();
   final id=await StoreDb.instance.addProduct({'name':v['name'],'brand':v['brand'],'category':type=='bottled'?'Bottled drinks':type=='canned'?'Canned drinks':'Wine and spirits','product_type':type,'stock_unit':type=='canned'?'can':'bottle','packaging_type':type=='bottled'?'crate':type=='canned'?'can':'bottle','units_per_crate':type=='bottled'?perCrate:1,'unit':type=='bottled'?'crate':type=='canned'?'can':'bottle','stock_bottles':stock,'bottles_per_pack':1,'packs_per_crate':type=='bottled'?perCrate:1,'cost_price':double.parse(v['cost_price']!),'sell_price':double.parse(v['sell_price']!),'crate_price':double.parse(v['crate_price']!),'low_stock':int.parse(v['low_stock']!),'archived':0});
   if(stock>0)await StoreDb.instance.db.insert('stock_movements',{'product_id':id,'qty_bottles':stock,'kind':'opening','created_at':stamp(),'note':'Opening stock: '+entered.toString()});
   if(mounted)setState((){});
  });
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Inventory',action:PopupMenuButton<String>(onSelected:(v){if(v=='add')addProduct();if(v=='supplier')addSupplier();if(v=='purchase')stockDialog(damaged:false);if(v=='damage')stockDialog(damaged:true);},itemBuilder:(_)=>const [PopupMenuItem(value:'add',child:Text('Add product')),PopupMenuItem(value:'supplier',child:Text('Add supplier')),PopupMenuItem(value:'purchase',child:Text('Record stock purchase')),PopupMenuItem(value:'damage',child:Text('Record damaged / expired stock'))],child:const Icon(Icons.add_circle,size:32)),child:Column(children:[
  FutureBuilder<double>(future:StoreDb.instance.stockValuation(),builder:(ctx,s)=>Card(child:ListTile(leading:const Icon(Icons.account_balance_wallet),title:const Text('Inventory cost valuation'),trailing:Text(money.format(s.data??0),style:const TextStyle(fontWeight:FontWeight.bold))))),
  FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.rows('suppliers'),builder:(ctx,s)=>Card(child:ExpansionTile(leading:const Icon(Icons.local_shipping),title:Text('Suppliers (${s.data?.length??0})'),children:(s.data??[]).map((x)=>ListTile(title:Text(x['name'].toString()),subtitle:Text('${x['phone']??''} · ${x['address']??''}'))).toList()))),
  FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.db.rawQuery('SELECT p.*,s.name supplier_name FROM purchases p LEFT JOIN suppliers s ON s.id=p.supplier_id ORDER BY p.id DESC LIMIT 10'),builder:(ctx,s)=>Card(child:ExpansionTile(leading:const Icon(Icons.receipt_long),title:const Text('Purchase records'),subtitle:Text('${s.data?.length??0} recent records'),children:(s.data??[]).map((x)=>ListTile(title:Text('${x['ref']} · ${money.format(x['total'])}'),subtitle:Text('${x['supplier_name']??'No supplier'} · Paid ${money.format(x['paid'])} · Due ${money.format(x['balance'])}'),trailing:(x['balance'] as num)>0?IconButton(icon:const Icon(Icons.payments),tooltip:'Pay supplier balance',onPressed:()=>showForm(context,'Supplier payment',[const FormFieldSpec('amount','Amount',number:true),const FormFieldSpec('method','Method',initial:'Cash')],(v)async{await StoreDb.instance.addPurchasePayment(x['id'] as int,double.parse(v['amount']!),v['method']!);if(mounted)setState((){});})):null)).toList()))),
  FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.db.rawQuery('SELECT d.*,p.name product FROM damaged_stock d JOIN products p ON p.id=d.product_id ORDER BY d.id DESC LIMIT 10'),builder:(ctx,s)=>Card(child:ExpansionTile(leading:const Icon(Icons.warning_amber),title:const Text('Damaged / expired stock log'),children:(s.data??[]).map((x)=>ListTile(title:Text('${x['product']} · ${x['qty_bottles']} bottles'),subtitle:Text('${x['reason']} · Expiry: ${x['expiry_date']??'Not recorded'} · ${x['created_at']}'))).toList()))),
  FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.rows('products',where:'archived=0'),builder:(ctx,s){final low=(s.data??[]).where((x)=>(x['stock_bottles'] as int)<=(x['low_stock'] as int)).toList();return low.isEmpty?const SizedBox.shrink():Card(child:ExpansionTile(leading:const Icon(Icons.notifications_active,color:Colors.red),title:Text('Low-stock alerts (${low.length})'),children:low.map((x){final unit=x['product_type']=='canned'?'cans':x['product_type']=='bottled'?'bottles':'units';return ListTile(title:Text(x['name'].toString()),trailing:Text('${x['stock_bottles']} $unit'));}).toList()));}),
  Expanded(child:DataList(future:StoreDb.instance.rows('products',where:'archived=0'),emptyText:'No products yet.',builder:(ctx,r){final low=(r['stock_bottles'] as int)<=(r['low_stock'] as int);final unit=r['product_type']=='canned'?'cans':r['product_type']=='bottled'?'bottles':'units';final crates=r['product_type']=='bottled'?(r['stock_bottles'] as int)~/((r['units_per_crate'] as num).toInt().clamp(1,999999)):0;return Card(child:ListTile(title:Text(r['name'].toString()),subtitle:Text('${r['stock_bottles']} $unit'+(r['product_type']=='bottled'?' · $crates full crates':'')+' · Cost/unit ${money.format(r['cost_price'])}'+(low?' · LOW STOCK':''),style:TextStyle(color:low?Colors.red:null)),trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')editProduct(r);if(v=='receive')move(r,true);if(v=='adjust')move(r,false);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit product')),PopupMenuItem(value:'receive',child:Text('Receive stock')),PopupMenuItem(value:'adjust',child:Text('Adjust stock'))])));}))
 ]));
}
class SalesPage extends StatefulWidget {
 const SalesPage({super.key,required this.onDone});
 final VoidCallback onDone;
 @override State<SalesPage> createState()=>_SalesPageState();
}
class _SalesPageState extends State<SalesPage> {
 Future<void> newSale(BuildContext c) async {
  final products=await StoreDb.instance.rows('products',where:'archived=0');
  final customers=await StoreDb.instance.rows('customers');
  if(!c.mounted)return;
  if(products.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add products first.')));return;}
  int? customerId;
  int productId=products.first['id'] as int;
  String unit=products.first['product_type']=='canned'?'can':'bottle',method='Cash';
  final qty=TextEditingController(text:'1');
  final price=TextEditingController(text:(products.first['sell_price'] as num).toString());
  final paid=TextEditingController(text:'0');
  final discount=TextEditingController(text:'0');
  final cart=<CartLine>[];
  double priceFor(Map<String,Object?> product,String selectedUnit){
   final bottle=(product['sell_price'] as num).toDouble();
   if(selectedUnit=='crate')return (product['crate_price'] as num).toDouble();
   if(selectedUnit=='pack')return bottle*(product['bottles_per_pack'] as num).toDouble();
   return bottle;
  }
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD){
   final total=cart.fold<double>(0,(sum,line)=>sum+line.qty*line.price);
   return AlertDialog(title:const Text('New sale'),content:SizedBox(width:440,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    DropdownButtonFormField<int?>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:[const DropdownMenuItem<int?>(value:null,child:Text('Walk-in')),...customers.map((x)=>DropdownMenuItem<int?>(value:x['id'] as int,child:Text(x['name'].toString())))],onChanged:(v)=>setD(()=>customerId=v)),
    DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Product'),items:products.map((x)=>DropdownMenuItem<int>(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){if(v!=null)setD((){productId=v;final pr=products.firstWhere((x)=>x['id']==v);unit=pr['product_type']=='canned'?'can':'bottle';price.text=priceFor(pr,unit).toString();});}),
    DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Sell as'),items:(products.firstWhere((x)=>x['id']==productId)['product_type']=='bottled'?const ['bottle','crate']:products.firstWhere((x)=>x['id']==productId)['product_type']=='canned'?const ['can']:const ['bottle']).map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setD((){unit=v??'bottle';final pr=products.firstWhere((x)=>x['id']==productId);price.text=priceFor(pr,unit).toString();})),
    TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),
    TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Unit price')),
    Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:(){try{final q=double.parse(qty.text),p=double.parse(price.text);if(q<=0||p<0)throw Exception();final pr=products.firstWhere((x)=>x['id']==productId);setD(()=>cart.add(CartLine(productId,pr['name'].toString(),q,unit,p)));qty.text='1';}catch(_){ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('Enter a valid quantity and price.')));}},icon:const Icon(Icons.add_shopping_cart),label:const Text('Add item'))),
    if(cart.isNotEmpty) ...[
     const Divider(),
     ...cart.asMap().entries.map((entry)=>ListTile(dense:true,title:Text(entry.value.name),subtitle:Text('${entry.value.qty} × ${entry.value.unit} · ${money.format(entry.value.price)}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[Text(money.format(entry.value.qty*entry.value.price)),IconButton(onPressed:()=>setD(()=>cart.removeAt(entry.key)),icon:const Icon(Icons.close))]))),
     const Divider(),
     ListTile(title:const Text('Sale total'),trailing:Text(money.format(total),style:const TextStyle(fontWeight:FontWeight.bold))),
    ],
    TextField(controller:discount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Discount amount')),
    TextField(controller:paid,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Amount paid now')),
    DropdownButtonFormField<String>(value:method,decoration:const InputDecoration(labelText:'Payment method'),items:const ['Cash','Transfer','POS','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setD(()=>method=v??'Cash')),
   ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{
    if(cart.isEmpty)throw Exception('Add at least one product.');
    final received=double.parse(paid.text);
    await StoreDb.instance.recordSale(customerId:customerId,lines:List<CartLine>.from(cart),paid:received,method:method,discount:double.parse(discount.text));
    if(ctx.mounted)Navigator.pop(ctx);
    if(c.mounted){setState((){});widget.onDone();}
   }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Complete sale'))]);
  }));
  qty.dispose();price.dispose();paid.dispose();discount.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Sales',action:FilledButton.icon(onPressed:()=>newSale(c),icon:const Icon(Icons.add),label:const Text('New sale')),child:DataList(future:StoreDb.instance.rows('sales'),emptyText:'No sales yet.',builder:(ctx,r)=>Card(child:ListTile(title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text('Paid '+money.format(r['paid'])+' · Balance '+money.format(r['balance'])+' · '+r['status'].toString()),trailing:PopupMenuButton<String>(onSelected:(v)async{try{if(v=='receipt'){await showSaleReceipt(r['id'] as int);}else if(v=='cancel'){final reason=TextEditingController();final ok=await showDialog<bool>(context:ctx,builder:(d)=>AlertDialog(title:const Text('Cancel sale and restore stock?'),content:TextField(controller:reason,decoration:const InputDecoration(labelText:'Reason')),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Keep sale')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Confirm cancellation'))]));if(ok==true)await StoreDb.instance.cancelSale(r['id'] as int,reason.text.trim().isEmpty?'Cancelled by user':reason.text.trim());}else if(v=='refund'){await showForm(ctx,'Record refund',[const FormFieldSpec('amount','Refund amount',number:true),const FormFieldSpec('reason','Reason')],(x)=>StoreDb.instance.recordRefund(r['id'] as int,double.parse(x['amount']!),x['reason']!));}if(mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},itemBuilder:(_)=>[const PopupMenuItem(value:'receipt',child:Text('Print / share PDF receipt')),if(r['status']!='reversed')const PopupMenuItem(value:'refund',child:Text('Record refund')),if(r['status']!='reversed')const PopupMenuItem(value:'cancel',child:Text('Cancel and restock'))])))));
}
Future<void> showSaleReceipt(int saleId) async {
 final db=StoreDb.instance.db;
 final rows=await db.rawQuery('SELECT s.*,c.name customer,c.phone phone,c.address customer_address FROM sales s LEFT JOIN customers c ON c.id=s.customer_id WHERE s.id=?',[saleId]);
 if(rows.isEmpty)throw Exception('Sale not found.');
 final sale=rows.first;final items=await db.rawQuery('SELECT i.*,p.name product FROM sale_items i JOIN products p ON p.id=i.product_id WHERE i.sale_id=?',[saleId]);
 final settings=await db.query('settings');
 final storeRow=settings.where((x)=>x['key']=='business_name');final store=storeRow.isEmpty?'CHESSE Drink Store':storeRow.first['value'];final phoneRow=settings.where((x)=>x['key']=='business_phone');final addressRow=settings.where((x)=>x['key']=='business_address');final storePhone=phoneRow.isEmpty?'':phoneRow.first['value'].toString();final storeAddress=addressRow.isEmpty?'':addressRow.first['value'].toString();
 final doc=pw.Document();
 doc.addPage(pw.Page(build:(ctx)=>pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
  pw.Text(store.toString(),style:pw.TextStyle(fontSize:22,fontWeight:pw.FontWeight.bold)),
  if(storeAddress.isNotEmpty)pw.Text(storeAddress.toString()),if(storePhone.isNotEmpty)pw.Text('Tel: $storePhone'),
  pw.Text('SALES RECEIPT',style:pw.TextStyle(fontSize:14,fontWeight:pw.FontWeight.bold)),
  pw.SizedBox(height:8),pw.Text('Receipt: ${sale['ref']}'),pw.Text('Date: ${sale['created_at']}'),pw.Text('Customer: ${sale['customer']??'Walk-in'}'),if((sale['phone']??'').toString().isNotEmpty)pw.Text('Customer phone: ${sale['phone']}'),if((sale['customer_address']??'').toString().isNotEmpty)pw.Text('Customer address: ${sale['customer_address']}'),pw.Divider(),
  pw.Table.fromTextArray(headers:['Item','Qty','Unit price','Amount'],data:items.map((i)=>[i['product'].toString(),'${i['qty']} ${i['unit']}',money.format(i['unit_price']),money.format(i['line_total'])]).toList()),
  pw.Divider(),pw.Align(alignment:pw.Alignment.centerRight,child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.end,children:[
   pw.Text('Subtotal: ${money.format(sale['subtotal']??sale['total'])}'),pw.Text('Discount: ${money.format(sale['discount']??0)}'),pw.Text('TOTAL: ${money.format(sale['total'])}',style:pw.TextStyle(fontWeight:pw.FontWeight.bold,fontSize:16)),pw.Text('Paid: ${money.format(sale['paid'])}'),pw.Text('Balance: ${money.format(sale['balance'])}')
  ])),pw.SizedBox(height:18),pw.Text('Thank you for your patronage.')
 ])));
 final bytes=await doc.save();
 await Printing.layoutPdf(onLayout:(format)async=>bytes);
 await Printing.sharePdf(bytes:bytes,filename:'receipt_${sale['ref']}.pdf');
}
class CratesPage extends StatefulWidget {const CratesPage({super.key});@override State<CratesPage> createState()=>_CratesPageState();}
class _CratesPageState extends State<CratesPage> {
 Future<void> returnOutstanding(BuildContext c,Map<String,Object?> row) async {
  final qty=TextEditingController(text:'1');
  await showDialog(context:c,builder:(ctx)=>AlertDialog(title:const Text('Return empty crates'),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text('${row['customer_name']} · ${row['crate_type']}'),
   Text('Outstanding: ${row['balance']} crates'),
   TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Empty crates returned now'))
  ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{
   final count=int.parse(qty.text);
   if(count<=0)throw Exception('Enter a positive crate quantity.');
   await StoreDb.instance.addCrate(customerId:row['customer_id'] as int,type:row['crate_type'].toString(),qty:count,kind:'returned',note:'Customer returned empty crates');
   if(ctx.mounted)Navigator.pop(ctx);
   if(mounted)setState((){});
  }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Record return'))]));
  qty.dispose();
 }
 Future<void> addMovement(BuildContext c) async {
  final customers=await StoreDb.instance.rows('customers');if(!c.mounted)return;if(customers.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add a customer first.')));return;}
  int customerId=customers.first['id'] as int;String kind='issued';final type=TextEditingController(),qty=TextEditingController(text:'1'),value=TextEditingController(text:'0'),note=TextEditingController();
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Crate movement'),content:SizedBox(width:400,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:customers.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){if(v!=null)setD(()=>customerId=v);}),
   TextField(controller:type,decoration:const InputDecoration(labelText:'Crate type')),
   DropdownButtonFormField<String>(value:kind,decoration:const InputDecoration(labelText:'Movement'),items:const ['issued','owed','returned','settled','charge','charge_payment'].map((x)=>DropdownMenuItem(value:x,child:Text(x=='charge'?'Monetary charge':x=='charge_payment'?'Pay monetary charge':x))).toList(),onChanged:(v){if(v!=null)setD(()=>kind=v);}),
   if(kind!='charge'&&kind!='charge_payment')TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Physical crate quantity')),
   if(kind=='charge'||kind=='charge_payment')TextField(controller:value,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:kind=='charge'?'Charge amount':'Charge payment amount')),
   TextField(controller:note,decoration:const InputDecoration(labelText:'Note'))
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{await StoreDb.instance.addCrate(customerId:customerId,type:type.text,qty:(kind=='charge'||kind=='charge_payment')?1:int.parse(qty.text),kind:kind,value:double.tryParse(value.text)??0,note:note.text);if(ctx.mounted)Navigator.pop(ctx);if(mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Save'))])));
  type.dispose();qty.dispose();value.dispose();note.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Crate management',action:IconButton.filled(onPressed:()=>addMovement(c),icon:const Icon(Icons.add)),child:ListView(children:[
  const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('Physical crate balances',style:TextStyle(fontWeight:FontWeight.bold))),
  SizedBox(height:180,child:FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.crateBalances(),builder:(ctx,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());final rows=s.data??[];if(rows.isEmpty)return empty('No outstanding crates.');return ListView(children:rows.map((r)=>Card(child:ListTile(title:Text(r['customer_name'].toString()),subtitle:Text(r['crate_type'].toString()),trailing:Row(mainAxisSize:MainAxisSize.min,children:[Text(r['balance'].toString()+' owed'),IconButton(tooltip:'Record empty-crate return',onPressed:()=>returnOutstanding(ctx,r),icon:const Icon(Icons.keyboard_return))])))).toList());})),
  const Divider(),const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('Monetary crate charges (separate from physical crates)',style:TextStyle(fontWeight:FontWeight.bold))),
  FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.crateCharges(),builder:(ctx,s){if(s.connectionState!=ConnectionState.done)return const LinearProgressIndicator();final rows=s.data??[];return Column(children:rows.map((r)=>ListTile(title:Text(r['customer_name'].toString()),subtitle:Text(r['crate_type'].toString()),trailing:Text(money.format(r['amount'])))).toList());})
 ]));
}
class BookingsPage extends StatefulWidget {const BookingsPage({super.key});@override State<BookingsPage> createState()=>_BookingsPageState();}
class _BookingsPageState extends State<BookingsPage> {
 Future<void> addBooking(BuildContext c) async {
  final customers=await StoreDb.instance.rows('customers');final products=await StoreDb.instance.rows('products',where:'archived=0');
  if(!c.mounted)return;if(customers.isEmpty||products.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add a customer and product first.')));return;}
  int customerId=customers.first['id'] as int,productId=products.first['id'] as int;String unit='crate',depositMethod='Cash';
  final qty=TextEditingController(text:'1'),price=TextEditingController(text:(products.first['crate_price'] as num).toString()),deposit=TextEditingController(text:'0'),date=TextEditingController(text:dayKey()),notes=TextEditingController();
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('New booking'),content:SizedBox(width:430,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   DropdownButtonFormField<int>(value:customerId,decoration:const InputDecoration(labelText:'Customer'),items:customers.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){if(v!=null)setD(()=>customerId=v);}),
   DropdownButtonFormField<int>(value:productId,decoration:const InputDecoration(labelText:'Product'),items:products.map((x)=>DropdownMenuItem(value:x['id'] as int,child:Text(x['name'].toString()))).toList(),onChanged:(v){if(v!=null)setD((){productId=v;price.text=unit=='crate'?products.firstWhere((x)=>x['id']==v)['crate_price'].toString():products.firstWhere((x)=>x['id']==v)['sell_price'].toString();});}),
   DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Unit'),items:const ['bottle','pack','crate'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){if(v!=null)setD((){unit=v;price.text=unit=='crate'?products.firstWhere((x)=>x['id']==productId)['crate_price'].toString():unit=='pack'?((products.firstWhere((x)=>x['id']==productId)['sell_price'] as num)*(products.firstWhere((x)=>x['id']==productId)['bottles_per_pack'] as num)).toString():products.firstWhere((x)=>x['id']==productId)['sell_price'].toString();});}),
   TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),
   TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Unit price')),
   TextField(controller:date,decoration:const InputDecoration(labelText:'Required date (YYYY-MM-DD)')),
   TextField(controller:deposit,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Initial deposit')),
   DropdownButtonFormField<String>(value:depositMethod,decoration:const InputDecoration(labelText:'Deposit payment method'),items:const ['Cash','Transfer','POS','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setD(()=>depositMethod=v??'Cash')),
   TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes'))
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{final q=double.parse(qty.text),p=double.parse(price.text),d=double.parse(deposit.text);final total=q*p;if(q<=0||p<0||d<0||d>total||DateTime.tryParse(date.text.trim())==null)throw Exception('Check quantity, price, deposit and required date.');await StoreDb.instance.db.transaction((txn)async{final ref='BKG-'+DateTime.now().microsecondsSinceEpoch.toString();final id=await txn.insert('bookings',{'customer_id':customerId,'ref':ref,'required_date':date.text.trim(),'status':'Pending','total':total,'deposit':d,'notes':notes.text,'created_at':stamp()});await txn.insert('booking_items',{'booking_id':id,'product_id':productId,'qty':q,'unit':unit,'unit_price':p});if(d>0)await txn.insert('booking_payments',{'booking_id':id,'amount':d,'method':depositMethod,'reference':'BDEP-'+DateTime.now().microsecondsSinceEpoch.toString(),'created_at':stamp()});await txn.insert('activity',{'action':'Booking created','details':'$ref · Deposit ${money.format(d)}','created_at':stamp()});});if(ctx.mounted)Navigator.pop(ctx);if(mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},child:const Text('Create booking'))])));
  qty.dispose();price.dispose();deposit.dispose();date.dispose();notes.dispose();
 }
 Future<void> collectDeposit(Map<String,Object?> booking,BuildContext ctx) async {await showForm(ctx,'Receive booking deposit',[const FormFieldSpec('amount','Amount received',number:true),const FormFieldSpec('method','Payment method',initial:'Cash')],(v)async{await StoreDb.instance.addBookingDeposit(booking['id'] as int,double.parse(v['amount']!),v['method']!);if(mounted)setState((){});});}
 @override Widget build(BuildContext c)=>PageShell(title:'Bookings',action:IconButton.filled(onPressed:()=>addBooking(c),icon:const Icon(Icons.add)),child:DataList(future:StoreDb.instance.db.rawQuery("SELECT b.*,c.name customer_name,COALESCE((SELECT s.paid FROM sales s WHERE s.notes='Fulfilled booking '||b.ref LIMIT 1),b.deposit) paid_amount FROM bookings b LEFT JOIN customers c ON c.id=b.customer_id ORDER BY b.id DESC"),emptyText:'No bookings yet.',builder:(ctx,r)=>Card(child:ListTile(title:Text(r['ref'].toString()+' · '+money.format(r['total'])),subtitle:Text('${r['customer_name']} · ${r['required_date']} · Paid ${money.format(r['paid_amount'])} / ${money.format(r['total'])} · ${(r['paid_amount'] as num)>=(r['total'] as num)-0.005?'PAID':'PAYMENT DUE'}'),trailing:PopupMenuButton<String>(onSelected:(v)async{try{if(v=='deposit'){await collectDeposit(r,ctx);}else if(v=='Collected'){await StoreDb.instance.fulfillBooking(r['id'] as int);}else if(v=='Cancelled'){await showForm(ctx,'Cancel booking and record deposit refund',[FormFieldSpec('refund','Refund amount (0 if none)',number:true,initial:(r['deposit']??0).toString()),const FormFieldSpec('reason','Refund reason',required:false,initial:'Booking cancellation')],(values)async{final amount=double.tryParse(values['refund']??'0')??0;if(amount<0)throw Exception('Refund cannot be negative.');await StoreDb.instance.cancelBooking(r['id'] as int,amount,values['reason']??'Booking cancellation');if(mounted)setState((){});});}else{await StoreDb.instance.changeBookingStatus(r['id'] as int,v);}if(mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},itemBuilder:(_){final status=r['status'].toString();final actions=status=='Pending'?['Confirmed','Cancelled']:status=='Confirmed'?['Ready','Cancelled']:status=='Ready'?['Collected','Cancelled']:<String>[];return [if(!['Collected','Cancelled'].contains(status))const PopupMenuItem(value:'deposit',child:Text('Receive deposit')),...actions.map((v)=>PopupMenuItem(value:v,child:Text(v)))];})))));
}
class RequestsPage extends StatefulWidget {const RequestsPage({super.key});@override State<RequestsPage> createState()=>_RequestsPageState();}
class _RequestsPageState extends State<RequestsPage> {
 Future<void> addRequest(BuildContext c) async {
  final customers=await StoreDb.instance.rows('customers');
  if(!c.mounted)return;
  if(customers.isEmpty){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Add a customer first.')));return;}
  await showForm(c,'Product request',[const FormFieldSpec('customer_id','Customer ID',number:true),const FormFieldSpec('product_name','Product requested'),const FormFieldSpec('qty','Quantity',number:true),const FormFieldSpec('unit','Unit',initial:'crate'),const FormFieldSpec('required_date','Required date',required:false),const FormFieldSpec('notes','Notes',required:false)],(v)async{
   final q=double.parse(v['qty']!);if(q<=0)throw Exception('Quantity must be positive.');
   final id=await StoreDb.instance.db.insert('requests',{'customer_id':int.parse(v['customer_id']!),'ref':'REQ-'+DateTime.now().millisecondsSinceEpoch.toString(),'required_date':v['required_date'],'status':'Pending','notes':v['notes'],'created_at':stamp()});
   await StoreDb.instance.db.insert('request_items',{'request_id':id,'product_name':v['product_name'],'qty':q,'unit':v['unit']});
   if(mounted)setState((){});
  });
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Customer requests',action:IconButton.filled(onPressed:()=>addRequest(c),icon:const Icon(Icons.add)),child:DataList(future:StoreDb.instance.rows('requests'),emptyText:'No requests.',builder:(ctx,r)=>Card(child:ListTile(title:Text(r['ref'].toString()+' · Customer #'+r['customer_id'].toString()),subtitle:Text((r['notes']??'').toString()),trailing:PopupMenuButton<String>(onSelected:(v)async{try{if(v=='Convert to booking'){await StoreDb.instance.convertRequestToBooking(r['id'] as int);}else{await StoreDb.instance.db.update('requests',{'status':v},where:'id=?',whereArgs:[r['id']]);}if(mounted)setState((){});}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(e.toString())));}},itemBuilder:(_)=>['Pending','Approved','Rejected','Convert to booking'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList())))));
}

class DebtsPage extends StatefulWidget {
 const DebtsPage({super.key});
 @override State<DebtsPage> createState()=>_DebtsPageState();
}
class _DebtsPageState extends State<DebtsPage> {
 @override Widget build(BuildContext c) {
  return PageShell(title:'Customer debts',child:DataList(
   future:StoreDb.instance.rows('sales',where:'balance>0 AND status!=?',args:['reversed']),
   emptyText:'No outstanding debts.',
   builder:(ctx,r)=>Card(child:ListTile(
    title:Text(r['ref'].toString()+' · '+money.format(r['balance'])),
    subtitle:Text('Customer #'+r['customer_id'].toString()),
    trailing:IconButton(icon:const Icon(Icons.add_card),onPressed:(){
     showForm(ctx,'Receive repayment',[
      const FormFieldSpec('amount','Amount received',number:true),
      const FormFieldSpec('method','Method',initial:'Cash')
     ],(v)async{
      await StoreDb.instance.addPayment(r['id'] as int,r['customer_id'] as int?,double.parse(v['amount']!),v['method']!);
      if(mounted)setState((){});
     });
    })
   ))
  ));
 }
}
class ExpensesPage extends StatefulWidget {
 const ExpensesPage({super.key});
 @override State<ExpensesPage> createState()=>_ExpensesPageState();
}
class _ExpensesPageState extends State<ExpensesPage> {
 @override Widget build(BuildContext c) {
  return PageShell(title:'Expenses',
   action:IconButton.filled(onPressed:(){
    showForm(c,'Record expense',[
     const FormFieldSpec('category','Category'),
     const FormFieldSpec('amount','Amount',number:true),
     const FormFieldSpec('note','Description',required:false)
    ],(v)async{
     await StoreDb.instance.addExpense(v['category']!,double.parse(v['amount']!),v['note']??'');
     if(mounted)setState((){});
    });
   },icon:const Icon(Icons.add)),
   child:DataList(future:StoreDb.instance.rows('expenses'),emptyText:'No expenses recorded.',builder:(ctx,r)=>Card(child:ListTile(
    title:Text(r['category'].toString()+' · '+money.format(r['amount'])),
    subtitle:Text((r['note']??'').toString())
   )))
  );
 }
}
class ReportsPage extends StatefulWidget {
 const ReportsPage({super.key});
 @override State<ReportsPage> createState()=>_ReportsPageState();
}
class _ReportsPageState extends State<ReportsPage> {
  DateTime? from;
  DateTime? to;
  Map<String,double> data={};
  bool loading=true;
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    setState(()=>loading=true);
    final value=await StoreDb.instance.financialReport(from:from,to:to);
    if(mounted)setState((){data=value;loading=false;});
  }
  Future<void> chooseFrom() async {
    final value=await showDatePicker(context:context,initialDate:from??DateTime.now(),firstDate:DateTime(2020),lastDate:DateTime(2100));
    if(value!=null){setState(()=>from=value);await load();}
  }
  Future<void> chooseTo() async {
    final value=await showDatePicker(context:context,initialDate:to??DateTime.now(),firstDate:DateTime(2020),lastDate:DateTime(2100));
    if(value!=null){setState(()=>to=value);await load();}
  }
  Future<void> export() async {
    try {final path=await StoreDb.instance.exportFinancialCsv(from:from,to:to);if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Summary CSV saved: $path')));}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
  }
  Future<void> exportTransactions() async {try{final path=await StoreDb.instance.exportTransactionsCsv(from:from,to:to);await Share.shareXFiles([XFile(path)],text:'CHESSE sales transaction export');}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
  Future<void> exportCashFlow() async {try{final path=await StoreDb.instance.exportCashFlowCsv(from:from,to:to);await Share.shareXFiles([XFile(path)],text:'CHESSE cash flow export');}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
  Future<void> backupAndShare() async {try{final path=await StoreDb.instance.backup();await Share.shareXFiles([XFile(path)],text:'CHESSE Drink Store Manager database backup');}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
  Widget metric(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(children:[Expanded(child:Text(label)),Text(value,style:const TextStyle(fontWeight:FontWeight.w700))]));
  @override Widget build(BuildContext c) {
    final range=from==null&&to==null?'All time':'${from==null?'Beginning':dayKey(from)} – ${to==null?'Today':dayKey(to)}';
    return PageShell(title:'Reports',action:IconButton(onPressed:load,icon:const Icon(Icons.refresh)),child:ListView(padding:const EdgeInsets.all(12),children:[
      Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Reporting period',style:TextStyle(fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        Wrap(spacing:8,runSpacing:8,children:[
          OutlinedButton(onPressed:(){final n=DateTime.now();setState((){from=DateTime(n.year,n.month,n.day);to=n;});load();},child:const Text('Today')),
          OutlinedButton(onPressed:(){final n=DateTime.now();setState((){from=n.subtract(const Duration(days:6));to=n;});load();},child:const Text('7 days')),
          OutlinedButton(onPressed:(){final n=DateTime.now();setState((){from=DateTime(n.year,n.month,1);to=n;});load();},child:const Text('This month')),
          OutlinedButton(onPressed:(){setState((){from=null;to=null;});load();},child:const Text('All time')),
        ]),
        Row(children:[Expanded(child:TextButton(onPressed:chooseFrom,child:Text('From: ${from==null?'Any date':dayKey(from)}'))),Expanded(child:TextButton(onPressed:chooseTo,child:Text('To: ${to==null?'Today':dayKey(to)}')))]),
        Text(range,style:const TextStyle(color:Colors.grey,fontSize:12))
      ]))),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:loading?const Center(child:CircularProgressIndicator()):Column(children:[
        metric('Net sales after refunds',money.format(data['sales']??0)),
        metric('Refunds',money.format(data['refunds']??0)),
        metric('Cash received',money.format(data['paid']??0)),
        metric('Outstanding debt',money.format(data['debt']??0)),
        metric('Cost of goods sold',money.format(data['cost']??0)),
        metric('Gross profit',money.format(data['grossProfit']??0)),
        metric('Expenses',money.format(data['expenses']??0)),
        const Divider(),
        metric('Net profit',money.format(data['netProfit']??0)),
        metric('Transactions',(data['count']??0).toInt().toString()),
      ]))),
      Card(child:ListTile(leading:const Icon(Icons.file_download),title:const Text('Export financial summary (CSV)'),subtitle:const Text('Share the report or save it to Files'),onTap:export)),
      Card(child:ListTile(leading:const Icon(Icons.table_view),title:const Text('Export sales transactions (CSV)'),onTap:exportTransactions)),
      Card(child:ListTile(leading:const Icon(Icons.swap_vert),title:const Text('Export cash-flow ledger (CSV)'),onTap:exportCashFlow)),
      Card(child:FutureBuilder<List<Map<String,Object?>>>(future:StoreDb.instance.cashFlow(from:from,to:to),builder:(ctx,s){final rows=s.data??[];final incoming=rows.where((x)=>x['direction']=='IN').fold<double>(0,(a,x)=>a+(x['amount'] as num).toDouble());final outgoing=rows.where((x)=>x['direction']=='OUT').fold<double>(0,(a,x)=>a+(x['amount'] as num).toDouble());return ExpansionTile(title:const Text('Cash-flow ledger'),subtitle:Text('In ${money.format(incoming)} · Out ${money.format(outgoing)} · Net ${money.format(incoming-outgoing)}'),children:rows.take(20).map((x)=>ListTile(dense:true,title:Text('${x['kind']} · ${x['reference']}'),subtitle:Text('${x['created_at']} · ${x['method']}'),trailing:Text('${x['direction']=='IN'?'+':'−'}${money.format(x['amount'])}'))).toList());})),
      Card(child:ListTile(leading:const Icon(Icons.backup),title:const Text('Create backup'),onTap:()async{await StoreDb.instance.backup();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Backup saved.')));})),
      Card(child:ListTile(leading:const Icon(Icons.history),title:const Text('Activity history'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const ActivityPage()))))
    ]));
  }
}
Widget reportRow(String a,String b) {
 return Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(children:[
  Expanded(child:Text(a)),Text(b,style:const TextStyle(fontWeight:FontWeight.bold))
 ]));
}

class ActivityPage extends StatelessWidget{const ActivityPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Activity history')),body:Padding(padding:const EdgeInsets.all(16),child:DataList(future:StoreDb.instance.rows('activity'),emptyText:'No activity yet.',builder:(c,r)=>Card(child:ListTile(title:Text('${r['action']}'),subtitle:Text('${r['details']} · ${r['created_at']}'))))));}
class SettingsPage extends StatelessWidget{
 const SettingsPage({super.key,required this.onTheme,required this.onAccent,required this.mode,required this.accent});
 final ValueChanged<ThemeMode>onTheme;final ValueChanged<Color>onAccent;final ThemeMode mode;final Color accent;
 Future<void> changePin(BuildContext c) async {
  final oldPin=TextEditingController(),newPin=TextEditingController(),confirm=TextEditingController();bool show=false;
  await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:const Text('Change administrator PIN'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   TextField(controller:oldPin,keyboardType:TextInputType.number,maxLength:6,obscureText:!show,decoration:const InputDecoration(labelText:'Current 6-digit PIN',counterText:'')),
   TextField(controller:newPin,keyboardType:TextInputType.number,maxLength:6,obscureText:!show,decoration:const InputDecoration(labelText:'New 6-digit PIN',counterText:'')),
   TextField(controller:confirm,keyboardType:TextInputType.number,maxLength:6,obscureText:!show,decoration:const InputDecoration(labelText:'Confirm new PIN',counterText:'')),
   Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>setD(()=>show=!show),icon:Icon(show?Icons.visibility_off:Icons.visibility),label:Text(show?'Hide PINs':'Show PINs')))
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{final old=oldPin.text.trim(),next=newPin.text.trim();if(old.length!=6||int.tryParse(old)==null||next.length!=6||int.tryParse(next)==null){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('All PINs must contain exactly six digits.')));return;}if(next!=confirm.text.trim()){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('New PIN confirmation does not match.')));return;}final prefs=await SharedPreferences.getInstance();final saved=prefs.getString('admin_pin_sha256');if(sha256.convert(utf8.encode(old)).toString()!=saved){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Current PIN is incorrect.')));return;}await prefs.setString('admin_pin_sha256',sha256.convert(utf8.encode(next)).toString());if(ctx.mounted)Navigator.pop(ctx);if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Administrator PIN changed.')));},child:const Text('Update PIN'))])));
  oldPin.dispose();newPin.dispose();confirm.dispose();
 }
 @override Widget build(BuildContext c)=>PageShell(title:'Settings',child:ListView(children:[
  Card(child:ListTile(leading:const Icon(Icons.store),title:const Text('Business profile'),subtitle:const Text('Store identity and receipt details'),onTap:()async{final rows=await StoreDb.instance.rows('settings',order:'key ASC');final saved={for(final x in rows)x['key'].toString():x['value'].toString()};await showForm(c,'Business profile',[FormFieldSpec('name','Store name',initial:saved['business_name']??'My Drink Store'),FormFieldSpec('phone','Phone',required:false,initial:saved['business_phone']??''),FormFieldSpec('address','Address',required:false,initial:saved['business_address']??'')],(v)async{for(final e in v.entries){await StoreDb.instance.db.insert('settings',{'key':'business_${e.key}','value':e.value},conflictAlgorithm:ConflictAlgorithm.replace);}});})),
  Card(child:ListTile(leading:const Icon(Icons.lock),title:const Text('Change administrator PIN'),subtitle:const Text('Update the six-digit app security PIN'),onTap:()=>changePin(c))),
  Card(child:SwitchListTile(value:mode==ThemeMode.dark,title:const Text('Dark appearance'),secondary:const Icon(Icons.dark_mode),onChanged:(v)=>onTheme(v?ThemeMode.dark:ThemeMode.light))),
  Card(child:ListTile(leading:const Icon(Icons.palette),title:const Text('Accent colour'),subtitle:const Text('Blue · Cyan · Purple · Green'),onTap:()=>showDialog(context:c,builder:(ctx)=>AlertDialog(title:const Text('Choose accent'),content:Wrap(spacing:12,children:[blue,cyan,Colors.deepPurple,Colors.teal,Colors.orange].map((x)=>InkWell(onTap:(){onAccent(x);Navigator.pop(ctx);},child:CircleAvatar(backgroundColor:x))).toList()))))),
  Card(child:ListTile(leading:const Icon(Icons.backup),title:const Text('Back up database now'),subtitle:const Text('Create a recovery copy and share it to a safe location'),onTap:()async{try{final path=await StoreDb.instance.backup();await Share.shareXFiles([XFile(path)],text:'CHESSE Drink Store Manager database backup');}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(e.toString())));}})),
  Card(child:ListTile(leading:const Icon(Icons.restore),title:const Text('Restore database backup'),onTap:()async{try{final result=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['db']);final path=result?.files.single.path;if(path==null)return;final confirmed=await showDialog<bool>(context:c,builder:(ctx)=>AlertDialog(title:const Text('Restore backup?'),content:const Text('This replaces current data. A safety copy of the current database will be kept.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Restore'))]));if(confirmed==true){await StoreDb.instance.restoreBackup(path);if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Backup restored.')));}}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(e.toString())));}})),
  const Padding(padding:EdgeInsets.all(16),child:Text('CHESSE Drink Store Manager v1.0.0\nPowered by CHESSE Digital Solutions',textAlign:TextAlign.center))
 ]));
}