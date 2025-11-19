import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late Database database;
  List<Map> tarefas = [];

  TextEditingController tarefaController = TextEditingController();
  TextEditingController dataController = TextEditingController();

  @override
  void initState() {
    super.initState();
    initDB();
  }

  void initDB() async {
    WidgetsFlutterBinding.ensureInitialized();
    database = await openDatabase(
      join(await getDatabasesPath(), 'tarefas.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tarefas(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            titulo TEXT,
            feita INTEGER,
            data TEXT
          )
        ''');
      },
    );
    fetchTarefas();
  }

  void fetchTarefas() async {
    final lista = await database.query('tarefas', orderBy: 'data ASC');
    setState(() {
      tarefas = lista;
    });
  }

  void adicionarTarefa(String titulo, String data) async {
    await database.insert('tarefas', {
      'titulo': titulo,
      'feita': 0,
      'data': data,
    });
    fetchTarefas();
  }

  void atualizarTarefa(int id, String titulo, String data) async {
    await database.update(
      'tarefas',
      {'titulo': titulo, 'data': data},
      where: 'id = ?',
      whereArgs: [id],
    );
    fetchTarefas();
  }

  void marcarComoFeita(int id, int feita) async {
    await database.update(
      'tarefas',
      {'feita': feita},
      where: 'id = ?',
      whereArgs: [id],
    );
    fetchTarefas();
  }

  void visualizarPorData(String data) async {
    final lista = await database.query(
      'tarefas',
      where: 'data = ?',
      whereArgs: [data],
      orderBy: 'id ASC',
    );
    setState(() {
      tarefas = lista;
    });
  }

  void mostrarTodas() {
    fetchTarefas();
  }

  void mostrarDialogo({int? id, String? titulo, String? data}) {
    if (titulo != null) tarefaController.text = titulo;
    if (data != null) dataController.text = data;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(id == null ? 'Nova Tarefa' : 'Editar Tarefa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: tarefaController,
                decoration: const InputDecoration(labelText: 'Título')),
            TextField(
                controller: dataController,
                decoration:
                    const InputDecoration(labelText: 'Data (YYYY-MM-DD)')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              if (id == null) {
                adicionarTarefa(tarefaController.text, dataController.text);
              } else {
                atualizarTarefa(id, tarefaController.text, dataController.text);
              }
              tarefaController.clear();
              dataController.clear();
              Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Lista de Tarefas'),
          actions: [
            IconButton(
              icon: const Icon(Icons.list),
              onPressed: mostrarTodas,
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: dataController,
                      decoration: const InputDecoration(
                          labelText: 'Buscar por data (YYYY-MM-DD)'),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () {
                      visualizarPorData(dataController.text);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: tarefas.length,
                itemBuilder: (context, index) {
                  final t = tarefas[index];
                  return ListTile(
                    title: Text(
                      t['titulo'],
                      style: TextStyle(
                        decoration:
                            t['feita'] == 1 ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text('Data: ${t['data']}'),
                    leading: Checkbox(
                      value: t['feita'] == 1,
                      onChanged: (val) {
                        marcarComoFeita(t['id'], val! ? 1 : 0);
                      },
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () {
                        mostrarDialogo(
                            id: t['id'], titulo: t['titulo'], data: t['data']);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            mostrarDialogo();
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
