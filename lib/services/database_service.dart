import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/medicamento.dart';
import '../models/contato_emergencia.dart';
import '../models/log_administracao.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'tomeremedio.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE medicamentos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        dosagem TEXT NOT NULL,
        frequencia TEXT NOT NULL,
        intervaloHoras INTEGER NOT NULL DEFAULT 12,
        fotoPath TEXT,
        horarios TEXT NOT NULL DEFAULT '',
        ultimaDoseTimestamp INTEGER,
        ativo INTEGER NOT NULL DEFAULT 1,
        instrucoesExtras TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE contatos_emergencia (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        telefone TEXT NOT NULL,
        parentesco TEXT DEFAULT '',
        notificarTts INTEGER NOT NULL DEFAULT 1,
        notificarLigacao INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE logs_administracao (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicamentoId INTEGER NOT NULL,
        medicamentoNome TEXT NOT NULL,
        dosagem TEXT NOT NULL,
        dataHoraProgramada INTEGER NOT NULL,
        dataHoraConfirmacao INTEGER,
        status INTEGER NOT NULL DEFAULT 0,
        minutosParaEscalonamento INTEGER,
        observacao TEXT,
        FOREIGN KEY (medicamentoId) REFERENCES medicamentos(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_logs_medicamento ON logs_administracao(medicamentoId);
    ''');

    await db.execute('''
      CREATE INDEX idx_logs_data ON logs_administracao(dataHoraProgramada);
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS logs_administracao (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          medicamentoId INTEGER NOT NULL,
          medicamentoNome TEXT NOT NULL,
          dosagem TEXT NOT NULL,
          dataHoraProgramada INTEGER NOT NULL,
          dataHoraConfirmacao INTEGER,
          status INTEGER NOT NULL DEFAULT 0,
          minutosParaEscalonamento INTEGER,
          observacao TEXT,
          FOREIGN KEY (medicamentoId) REFERENCES medicamentos(id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_logs_medicamento ON logs_administracao(medicamentoId);
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_logs_data ON logs_administracao(dataHoraProgramada);
      ''');
    }
  }

  // ============ MEDICAMENTOS ============

  Future<int> inserirMedicamento(Medicamento m) async {
    final db = await database;
    return await db.insert('medicamentos', m.toMap());
  }

  Future<int> atualizarMedicamento(Medicamento m) async {
    final db = await database;
    return await db.update(
      'medicamentos',
      m.toMap(),
      where: 'id = ?',
      whereArgs: [m.id],
    );
  }

  Future<int> deletarMedicamento(int id) async {
    final db = await database;
    return await db.delete('medicamentos', where: 'id = ?', whereArgs: [id]);
  }

  Future<Medicamento?> getMedicamento(int id) async {
    final db = await database;
    final maps = await db.query('medicamentos', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Medicamento.fromMap(maps.first);
  }

  Future<List<Medicamento>> listarMedicamentos({bool apenasAtivos = false}) async {
    final db = await database;
    final where = apenasAtivos ? 'ativo = 1' : null;
    final maps = await db.query('medicamentos', where: where, orderBy: 'nome ASC');
    return maps.map((m) => Medicamento.fromMap(m)).toList();
  }

  Future<void> registrarDoseTomada(int medicamentoId) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'medicamentos',
      {'ultimaDoseTimestamp': now},
      where: 'id = ?',
      whereArgs: [medicamentoId],
    );
  }

  // ============ CONTATOS EMERGÊNCIA ============

  Future<int> inserirContato(ContatoEmergencia c) async {
    final db = await database;
    return await db.insert('contatos_emergencia', c.toMap());
  }

  Future<int> atualizarContato(ContatoEmergencia c) async {
    final db = await database;
    return await db.update(
      'contatos_emergencia',
      c.toMap(),
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  Future<int> deletarContato(int id) async {
    final db = await database;
    return await db.delete('contatos_emergencia', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ContatoEmergencia>> listarContatos() async {
    final db = await database;
    final maps = await db.query('contatos_emergencia', orderBy: 'nome ASC');
    return maps.map((c) => ContatoEmergencia.fromMap(c)).toList();
  }

  Future<ContatoEmergencia?> getContato(int id) async {
    final db = await database;
    final maps = await db.query('contatos_emergencia', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return ContatoEmergencia.fromMap(maps.first);
  }

  Future<ContatoEmergencia?> getPrimeiroContato() async {
    final db = await database;
    final maps = await db.query('contatos_emergencia', limit: 1);
    if (maps.isEmpty) return null;
    return ContatoEmergencia.fromMap(maps.first);
  }

  Future<bool> temContatoEmergencia() async {
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM contatos_emergencia'));
    return (count ?? 0) > 0;
  }

  // ============ LOGS ADMINISTRAÇÃO ============

  Future<int> inserirLog(LogAdministracao log) async {
    final db = await database;
    return await db.insert('logs_administracao', log.toMap());
  }

  Future<int> atualizarLog(LogAdministracao log) async {
    final db = await database;
    return await db.update(
      'logs_administracao',
      log.toMap(),
      where: 'id = ?',
      whereArgs: [log.id],
    );
  }

  Future<LogAdministracao?> getLogPendente(int medicamentoId, DateTime dataProgramada) async {
    final db = await database;
    final maps = await db.query(
      'logs_administracao',
      where: 'medicamentoId = ? AND dataHoraProgramada = ?',
      whereArgs: [medicamentoId, dataProgramada.millisecondsSinceEpoch],
    );
    if (maps.isEmpty) return null;
    return LogAdministracao.fromMap(maps.first);
  }

  Future<void> confirmarDose(int logId) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'logs_administracao',
      {
        'status': StatusAdministracao.confirmado.index,
        'dataHoraConfirmacao': now,
      },
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  Future<void> atualizarStatusLog(int logId, StatusAdministracao status, {int? minutos}) async {
    final db = await database;
    await db.update(
      'logs_administracao',
      {
        'status': status.index,
        if (minutos != null) 'minutosParaEscalonamento': minutos,
      },
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  Future<List<LogAdministracao>> listarLogs({
    int? medicamentoId,
    int limite = 50,
  }) async {
    final db = await database;
    String? where;
    List<dynamic>? whereArgs;
    if (medicamentoId != null) {
      where = 'medicamentoId = ?';
      whereArgs = [medicamentoId];
    }
    final maps = await db.query(
      'logs_administracao',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'dataHoraProgramada DESC',
      limit: limite,
    );
    return maps.map((l) => LogAdministracao.fromMap(l)).toList();
  }

  Future<List<LogAdministracao>> listarLogsHoje() async {
    final db = await database;
    final inicioHoje = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)
        .millisecondsSinceEpoch;
    final maps = await db.query(
      'logs_administracao',
      where: 'dataHoraProgramada >= ?',
      whereArgs: [inicioHoje],
      orderBy: 'dataHoraProgramada ASC',
    );
    return maps.map((l) => LogAdministracao.fromMap(l)).toList();
  }

  Future<LogAdministracao?> getUltimoLog(int medicamentoId) async {
    final db = await database;
    final maps = await db.query(
      'logs_administracao',
      where: 'medicamentoId = ?',
      whereArgs: [medicamentoId],
      orderBy: 'dataHoraProgramada DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return LogAdministracao.fromMap(maps.first);
  }

  Future<void> fechar() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
