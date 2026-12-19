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
class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override State<Dashboard> createState()=>_DashboardState();
}
class _DashboardState extends State<Dashboard> {
  late Future<Map<String,int>> summary;
  @override void initState(){super.initState();summary=loadSummary();}
  Future<Map<String,int>> loadSummary() async {
    final db=Supabase.instance.client;
    final uid=db.auth.currentUser!.id;
    final today=DateTime.now().toIso8601String().split('T').first;
    final results=await Future.wait([
      db.from('ledger_entries').select('kind,cents').eq('user_id',uid),
      db.from('debts').select('cents,paid_cents').eq('user_id',uid),
      db.from('tasks').select('completed').eq('user_id',uid),
      db.from('habits').select('id').eq('user_id',uid).eq('active',true),
      db.from('habit_logs').select('habit_id').eq('user_id',uid).eq('log_date',today),
      db.from('goals').select('progress').eq('user_id',uid),
    ]);
    int sum(List<Map<String,dynamic>> rows,String field)=>rows.fold<int>(0,(a,r)=>a+(r[field] as num).toInt());
    final activeIds=results[3].map((r)=>r['id']).toSet();
    return {
      'balance':sum(results[0].where((r)=>r['kind']=='income').toList(),'cents')-sum(results[0].where((r)=>r['kind']=='expense').toList(),'cents'),
      'debt':sum(results[1],'cents')-sum(results[1],'paid_cents'),
      'tasks':results[2].where((r)=>r['completed']!=true).length,
      'habits':activeIds.length,
      'done':results[4].where((r)=>activeIds.contains(r['habit_id'])).length,
      'goals':results[5].isEmpty?0:(sum(results[5],'progress')/results[5].length).round(),
    };
  }
  String money(int cents)=>'R\$ '+(cents/100).toStringAsFixed(2).replaceAll('.',',');
  Future<void> refresh() async {if(!mounted)return;setState(()=>summary=loadSummary());try{await summary;}catch(_){}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('LifeCore'),actions:[IconButton(tooltip:'Atualizar',onPressed:refresh,icon:const Icon(Icons.refresh)),IconButton(onPressed:() async {await Supabase.instance.client.auth.signOut();},icon:const Icon(Icons.logout))]),body:RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
    Text('Minha vida hoje',style:Theme.of(context).textTheme.headlineSmall),
    FutureBuilder<Map<String,int>>(future:summary,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
      if(snapshot.hasError||!snapshot.hasData)return TextButton(onPressed:refresh,child:const Text('Falha ao carregar resumo. Tentar novamente'));
      final d=snapshot.data!;
      return Column(children:[
        ListTile(title:const Text('Saldo financeiro acumulado'),subtitle:Text(money(d['balance']!))),
        ListTile(title:const Text('Dívidas restantes'),subtitle:Text(money(d['debt']!))),
        ListTile(title:const Text('Tarefas pendentes'),subtitle:Text(d['tasks'].toString())),
        ListTile(title:const Text('Hábitos de hoje'),subtitle:Text('${d['done']} / ${d['habits']}')),
        ListTile(title:const Text('Progresso médio das metas'),subtitle:LinearProgressIndicator(value:d['goals']!/100),trailing:Text('${d['goals']}%')),
      ]);
    }),
    const Divider(),
    for(final module in {'Finanças':'ledger_entries','Dívidas':'debts','Tarefas':'tasks','Hábitos':'habits','Metas':'goals'}.entries)
      ListTile(title:Text(module.key),trailing:const Icon(Icons.chevron_right),onTap:() async {await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>RecordsPage(title:module.key,table:module.value)));if(mounted)await refresh();})
  ])));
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
  DateTime goalStart=DateTime.now();
  String dateKey(DateTime date)=>date.toIso8601String().split('T').first;
  Future<void> chooseStart() async {final date=await showDatePicker(context:context,initialDate:goalStart,firstDate:DateTime(2000),lastDate:DateTime(2100));if(mounted&&date!=null)setState(()=>goalStart=date);}
  int goalWeek(Map<String,dynamic> row){final start=DateTime.parse(row['start_date'].toString());final now=DateTime.now();return (DateTime.utc(now.year,now.month,now.day).difference(DateTime.utc(start.year,start.month,start.day)).inDays~/7+1).clamp(1,12).toInt();}
  Future<void> showHabitHistory(Map<String,dynamic> row) async {await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(row['title'].toString()),content:SizedBox(width:320,child:Wrap(spacing:6,runSpacing:6,children:[for(int i=27;i>=0;i--) Builder(builder:(_){final day=DateTime.now().subtract(Duration(days:i));final checked=logs.any((l)=>l['habit_id']==row['id']&&l['log_date']==dateKey(day));return Chip(avatar:Icon(checked?Icons.check_circle:Icons.radio_button_unchecked,size:16),label:Text('${day.day}/${day.month}'));})])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Fechar'))]));}
  final category=TextEditingController(text:'Outros');
  bool get debt=>widget.table=='debts';
  bool get habit=>widget.table=='habits';
  List<Map<String,dynamic>> logs=[];
  String get today=>DateTime.now().toIso8601String().split('T').first;
  bool doneToday(Map<String,dynamic> row)=>logs.any((l)=>l['habit_id']==row['id']&&l['log_date']==today);
  Future<void> toggleHabit(Map<String,dynamic> row) async {
    if(busy)return;setState(()=>busy=true);
    try{if(doneToday(row)){await db.from('habit_logs').delete().eq('habit_id',row['id']).eq('log_date',today).eq('user_id',db.auth.currentUser!.id);}else{await db.from('habit_logs').insert({'habit_id':row['id'],'log_date':today,'user_id':db.auth.currentUser!.id});}await load();}catch(_){if(mounted)setState(()=>error='Falha ao registrar hábito.');}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> payDebt(Map<String,dynamic> row) async {
    final remaining=(row['cents'] as num).toInt()-(row['paid_cents'] as num).toInt();
    final controller=TextEditingController(text:(remaining/100).toStringAsFixed(2));
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Registrar pagamento'),content:TextField(controller:controller,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Valor pago')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(ctx,controller.text),child:const Text('Registrar'))]));
    controller.dispose();
    if(!mounted||value==null||busy)return;
    final match=RegExp(r'^([0-9]+)(?:[,.]([0-9]{1,2}))?$').firstMatch(value.trim());
    final cents=match==null?0:(int.tryParse(match.group(1)!)??0)*100+int.parse((match.group(2)??'').padRight(2,'0'));
    if(cents<=0||cents>remaining){setState(()=>error='Informe um valor positivo até o saldo devedor.');return;}
    setState(()=>busy=true);
    try{await db.rpc('record_debt_payment',params:{'p_debt_id':row['id'],'p_cents':cents});await load();}
    catch(_){if(mounted)setState(()=>error='Pagamento não confirmado. Atualize os dados antes de tentar novamente.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String money(int cents) => 'R\$ '+(cents/100).toStringAsFixed(2).replaceAll('.', ',');
  int total(String kind) => rows.where((r)=>r['kind']==kind).fold<int>(0,(sum,r)=>sum+(r['cents'] as num).toInt());
  void edit(Map<String,dynamic> row){
    setState((){editingId=row['id'];if(widget.table=='goals')goalStart=DateTime.parse(row['start_date'].toString());name.text=(row[finance?'description':'title']??'').toString();if(finance||debt){category.text=(row['category']??'Outros').toString();amount.text=(row['cents']/100).toStringAsFixed(2);if(finance)expense=row['kind']=='expense';}});
  }
  void resetForm(){editingId=null;goalStart=DateTime.now();name.clear();amount.clear();category.text='Outros';}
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
  @override void dispose(){name.dispose();amount.dispose();category.dispose();super.dispose();}
  Future<void> load() async{
    try{final data=await db.from(widget.table).select().eq('user_id',db.auth.currentUser!.id).order('created_at',ascending:false);final history=habit?await db.from('habit_logs').select().eq('user_id',db.auth.currentUser!.id):<Map<String,dynamic>>[];if(mounted)setState((){rows=data;logs=history;error='';});}
    catch(_){if(mounted)setState(()=>error='Falha ao consultar dados.');}
  }
  Future<void> add() async{
    if(busy||name.text.trim().isEmpty)return;
    setState(()=>busy=true);
    try{
      final data=<String,dynamic>{'user_id':db.auth.currentUser!.id,finance?'description':'title':name.text.trim()};
      if(finance||debt){
        final match=RegExp(r'^([0-9]+)(?:[,.]([0-9]{1,2}))?$').firstMatch(amount.text.trim());
        if(match==null)throw FormatException();
        final cents=int.parse(match.group(1)!)*100+int.parse((match.group(2)??'').padRight(2,'0'));
        if(cents<=0)throw FormatException();
        data['cents']=cents;if(finance){data['kind']=expense?'expense':'income';data['category']=category.text.trim();}
      }
      if(widget.table=='goals'){data['start_date']=dateKey(goalStart);data['end_date']=dateKey(DateTime(goalStart.year,goalStart.month,goalStart.day+83));}
      if(editingId==null){await db.from(widget.table).insert(data);}else{await db.from(widget.table).update(data).eq('id',editingId!).eq('user_id',db.auth.currentUser!.id);}
      if(mounted){resetForm();await load();}
    }catch(_){if(mounted)setState(()=>error='Não foi possível salvar. Verifique os campos.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:ListView(padding:const EdgeInsets.all(16),children:[
    if(finance)...[Text('Receitas: '+money(total('income'))),Text('Despesas: '+money(total('expense'))),Text('Saldo: '+money(total('income')-total('expense')),style:Theme.of(context).textTheme.headlineSmall)],
    TextField(controller:name,decoration:const InputDecoration(labelText:'Descrição')),
    if(widget.table=='goals')ListTile(title:const Text('Início do ciclo de 12 semanas'),subtitle:Text(dateKey(goalStart)+' a '+dateKey(DateTime(goalStart.year,goalStart.month,goalStart.day+83))),onTap:busy?null:chooseStart,trailing:const Icon(Icons.calendar_month)),
    if(debt)Text('Saldo devedor: '+money(rows.fold<int>(0,(sum,r)=>sum+(r['cents'] as num).toInt()-(r['paid_cents'] as num).toInt()))),
    if(debt)TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Valor da dívida')),
    if(finance)TextField(controller:category,decoration:const InputDecoration(labelText:'Categoria')),
    if(finance)...[TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Valor em R\$')),SwitchListTile(title:Text(expense?'Despesa':'Receita'),value:expense,onChanged:(v)=>setState(()=>expense=v))],
    FilledButton(onPressed:busy?null:add,child:Text(editingId==null?'Salvar':'Atualizar')),if(editingId!=null)TextButton(onPressed:busy?null:()=>setState(resetForm),child:const Text('Cancelar edição')),Text(error),
    for(final row in rows) ListTile(leading:habit?Checkbox(value:doneToday(row),onChanged:busy?null:(_)=>toggleHabit(row)):widget.table=='tasks'?Checkbox(value:row['completed']==true,onChanged:busy?null:(v)=>updateProgress(row,{'completed':v==true})):null,title:Text((row[finance?'description':'title']??'').toString()),subtitle:habit?Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Dias registrados: '+logs.where((l)=>l['habit_id']==row['id']).length.toString()),Wrap(spacing:4,children:[for(int i=6;i>=0;i--) Icon(logs.any((l)=>l['habit_id']==row['id']&&l['log_date']==DateTime.now().subtract(Duration(days:i)).toIso8601String().split('T').first)?Icons.check_circle:Icons.radio_button_unchecked,size:16)])]):debt?Text('Restante: '+money((row['cents'] as num).toInt()-(row['paid_cents'] as num).toInt())):finance?Text((row['category']??'Outros').toString()+' • '+''+row['kind'].toString()+' • '+(row['cents']/100).toStringAsFixed(2)):widget.table=='goals'?Text('Semana '+goalWeek(row).toString()+'/12 • Progresso: '+row['progress'].toString()+'%'):null,trailing:Row(mainAxisSize:MainAxisSize.min,children:[if(habit)IconButton(tooltip:'Histórico de 28 dias',onPressed:()=>showHabitHistory(row),icon:const Icon(Icons.calendar_month)),if(debt)IconButton(tooltip:'Registrar pagamento',onPressed:busy||row['paid_cents']==row['cents']?null:()=>payDebt(row),icon:const Icon(Icons.check_circle_outline)),if(widget.table=='goals')IconButton(tooltip:'Progresso',onPressed:busy?null:()=>chooseProgress(row),icon:const Icon(Icons.track_changes)),IconButton(tooltip:'Editar',onPressed:busy?null:()=>edit(row),icon:const Icon(Icons.edit)),IconButton(tooltip:'Excluir',onPressed:busy?null:()=>remove(row),icon:const Icon(Icons.delete_outline))]))
  ]));
}
