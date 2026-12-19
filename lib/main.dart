import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (key.isEmpty) { runApp(const MaterialApp(home: Scaffold(body: Center(child: Text('Configuração Supabase ausente'))))); return; }
  await Supabase.initialize(url: 'https://ibnpqyvvpqzeqowzscpa.supabase.co', anonKey: key);
  runApp(const LifeCore());
}
class LifeCore extends StatelessWidget {
  const LifeCore({super.key});
  @override Widget build(BuildContext context) => MaterialApp(title:'LifeCore',theme:ThemeData(colorSchemeSeed:Colors.teal,useMaterial3:true),home:StreamBuilder<AuthState>(stream:Supabase.instance.client.auth.onAuthStateChange,builder:(context,snapshot){
    final user=Supabase.instance.client.auth.currentUser;
    return user==null?const LoginPage():Dashboard(key:ValueKey(user.id));
  }));
}
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState()=>_LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email=TextEditingController(), password=TextEditingController();
  bool busy=false; String message='';
  Future<void> submit(bool register) async {
    if(busy)return;
    setState((){busy=true;message='';});
    try {
      final auth=Supabase.instance.client.auth;
      if(register){await auth.signUp(email:email.text.trim(),password:password.text);if(mounted)setState(()=>message='Confira seu e-mail para confirmar a conta.');}
      else {await auth.signInWithPassword(email:email.text.trim(),password:password.text);}
    } catch (_) {if(mounted)setState(()=>message='Não foi possível autenticar. Confira os dados e tente novamente.');}
    finally {if(mounted)setState(()=>busy=false);}
  }
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('LifeCore')),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
    TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'E-mail')),
    TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Senha')),
    FilledButton(onPressed:busy?null:()=>submit(false),child:const Text('Entrar')),
    TextButton(onPressed:busy?null:()=>submit(true),child:const Text('Criar conta')),Text(message)
  ]))));
}
class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('LifeCore'),actions:[IconButton(onPressed:() async {await Supabase.instance.client.auth.signOut();},icon:const Icon(Icons.logout))]),body:ListView(children:[
    for(final module in {'Finanças':'ledger_entries','Tarefas':'tasks','Hábitos':'habits','Metas':'goals'}.entries)
      ListTile(title:Text(module.key),onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>RecordsPage(title:module.key,table:module.value))))
  ]));
}
class RecordsPage extends StatefulWidget {
  final String title,table;
  const RecordsPage({super.key,required this.title,required this.table});
  @override State<RecordsPage> createState()=>_RecordsPageState();
}
class _RecordsPageState extends State<RecordsPage>{
  final name=TextEditingController(), amount=TextEditingController();
  bool expense=true,busy=false;
  Object? editingId;
  String money(int cents) => 'R\$ '+(cents/100).toStringAsFixed(2).replaceAll('.', ',');
  int total(String kind) => rows.where((r)=>r['kind']==kind).fold<int>(0,(sum,r)=>sum+(r['cents'] as num).toInt());
  void edit(Map<String,dynamic> row){
    setState((){editingId=row['id'];name.text=(row[finance?'description':'title']??'').toString();if(finance){amount.text=(row['cents']/100).toStringAsFixed(2);expense=row['kind']=='expense';}});
  }
  void resetForm(){editingId=null;name.clear();amount.clear();}
  Future<void> updateProgress(Map<String,dynamic> row, Map<String,dynamic> values) async {
    if(busy)return;
    setState(()=>busy=true);
    try{
      await db.from(widget.table).update(values).eq('id',row['id']).eq('user_id',db.auth.currentUser!.id).select('id').single();
      await load();
    }catch(_){if(mounted)setState(()=>error='Não foi possível atualizar o progresso.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> chooseProgress(Map<String,dynamic> row) async {
    double progress=(row['progress'] as num).toDouble();
    final value=await showDialog<int>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,change)=>AlertDialog(title:const Text('Progresso da meta'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text('${progress.round()}%'),Slider(value:progress,min:0,max:100,divisions:20,onChanged:(v)=>change(()=>progress=v))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(ctx,progress.round()),child:const Text('Salvar'))])));
    if(mounted&&value!=null)await updateProgress(row,{'progress':value});
  }
  Future<void> remove(Map<String,dynamic> row) async {
    if(busy)return;
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Excluir registro?'),content:const Text('Esta ação não pode ser desfeita.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Excluir'))]));
    if(!mounted||confirmed!=true||busy)return;
    setState(()=>busy=true);
    try{await db.from(widget.table).delete().eq('id',row['id']).eq('user_id',db.auth.currentUser!.id);if(mounted){if(editingId==row['id'])resetForm();await load();}}
    catch(_){if(mounted)setState(()=>error='Não foi possível excluir.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String error='';
  List<Map<String,dynamic>> rows=[];
  SupabaseClient get db=>Supabase.instance.client;
  bool get finance=>widget.table=='ledger_entries';
  @override void initState(){super.initState();load();}
  @override void dispose(){name.dispose();amount.dispose();super.dispose();}
  Future<void> load() async{
    try{final data=await db.from(widget.table).select().eq('user_id',db.auth.currentUser!.id).order('created_at',ascending:false);if(mounted)setState((){rows=data;error='';});}
    catch(_){if(mounted)setState(()=>error='Falha ao consultar dados.');}
  }
  Future<void> add() async{
    if(busy||name.text.trim().isEmpty)return;
    setState(()=>busy=true);
    try{
      final data=<String,dynamic>{'user_id':db.auth.currentUser!.id,finance?'description':'title':name.text.trim()};
      if(finance){
        final match=RegExp(r'^([0-9]+)(?:[,.]([0-9]{1,2}))?$').firstMatch(amount.text.trim());
        if(match==null)throw FormatException();
        final cents=int.parse(match.group(1)!)*100+int.parse((match.group(2)??'').padRight(2,'0'));
        if(cents<=0)throw FormatException();
        data.addAll({'cents':cents,'kind':expense?'expense':'income'});
      }
      if(widget.table=='goals'&&editingId==null){final now=DateTime.now();data['start_date']=now.toIso8601String().split('T').first;data['end_date']=now.add(const Duration(days:83)).toIso8601String().split('T').first;}
      if(editingId==null){await db.from(widget.table).insert(data);}else{await db.from(widget.table).update(data).eq('id',editingId!).eq('user_id',db.auth.currentUser!.id);}
      if(mounted){resetForm();await load();}
    }catch(_){if(mounted)setState(()=>error='Não foi possível salvar. Verifique os campos.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:ListView(padding:const EdgeInsets.all(16),children:[
    if(finance)...[Text('Receitas: '+money(total('income'))),Text('Despesas: '+money(total('expense'))),Text('Saldo: '+money(total('income')-total('expense')),style:Theme.of(context).textTheme.headlineSmall)],
    TextField(controller:name,decoration:const InputDecoration(labelText:'Descrição')),
    if(finance)...[TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Valor em R\$')),SwitchListTile(title:Text(expense?'Despesa':'Receita'),value:expense,onChanged:(v)=>setState(()=>expense=v))],
    FilledButton(onPressed:busy?null:add,child:Text(editingId==null?'Salvar':'Atualizar')),if(editingId!=null)TextButton(onPressed:busy?null:()=>setState(resetForm),child:const Text('Cancelar edição')),Text(error),
    for(final row in rows) ListTile(leading:widget.table=='tasks'?Checkbox(value:row['completed']==true,onChanged:busy?null:(v)=>updateProgress(row,{'completed':v==true})):null,title:Text((row[finance?'description':'title']??'').toString()),subtitle:finance?Text(''+row['kind'].toString()+' • '+(row['cents']/100).toStringAsFixed(2)):widget.table=='goals'?Text('Progresso: '+row['progress'].toString()+'%'):null,trailing:Row(mainAxisSize:MainAxisSize.min,children:[if(widget.table=='goals')IconButton(tooltip:'Progresso',onPressed:busy?null:()=>chooseProgress(row),icon:const Icon(Icons.track_changes)),IconButton(tooltip:'Editar',onPressed:busy?null:()=>edit(row),icon:const Icon(Icons.edit)),IconButton(tooltip:'Excluir',onPressed:busy?null:()=>remove(row),icon:const Icon(Icons.delete_outline))]))
  ]));
}
