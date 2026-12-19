import 'package:flutter/material.dart';

void main() => runApp(const LifeCore());

class LifeCore extends StatelessWidget {
  const LifeCore({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LifeCore',
    theme: ThemeData(colorSchemeSeed: Colors.teal, brightness: Brightness.dark, useMaterial3: true),
    home: const Dashboard(),
  );
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  static const modules = ['Finanças', 'Saúde', 'Hábitos', 'Carreira', 'Estudos', 'Projetos', 'Imagem pessoal', 'Relacionamentos', 'Família', 'Casa', 'Agenda', 'Metas'];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('LifeCore')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Painel pessoal', style: TextStyle(fontSize: 28)),
      const Text('Nenhuma fonte de dados conectada.'),
      for (final module in modules)
        Card(child: ListTile(title: Text(module), subtitle: const Text('Módulo planejado'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(module)), body: const Center(child: Text('Implementação pendente'))))))),
    ]),
  );
}
