import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/database_service.dart';
import 'services/alarme_service.dart';
import 'services/tts_service.dart';
import 'services/voz_service.dart';
import 'services/escalonamento_service.dart';
import 'services/medicamento_database_local.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa serviços com proteção contra falha
  // Cada serviço falha graciosamente e o app funciona mesmo se algum não iniciar
  final database = await _initSafe(() async {
    final db = DatabaseService();
    await db.database;
    return db;
  }, DatabaseService());

  final tts = await _initSafe(() async {
    final t = TtsService();
    await t.init();
    return t;
  }, TtsService());

  final alarme = await _initSafe(() async {
    final a = AlarmeService();
    await a.init();
    return a;
  }, AlarmeService());

  final escalonamento = EscalonamentoService();

  final voz = await _initSafe(() async {
    final v = VozService();
    await v.init();
    return v;
  }, VozService());

  final medDb = await _initSafe(() async {
    final m = MedicamentoDatabaseLocal();
    await m.carregar();
    return m;
  }, MedicamentoDatabaseLocal());

  runApp(
    MultiProvider(
      providers: [
        Provider<DatabaseService>.value(value: database),
        Provider<TtsService>.value(value: tts),
        ChangeNotifierProvider<AlarmeService>.value(value: alarme),
        ChangeNotifierProvider<EscalonamentoService>.value(value: escalonamento),
        Provider<VozService>.value(value: voz),
        Provider<MedicamentoDatabaseLocal>.value(value: medDb),
      ],
      child: const TomeremedioApp(),
    ),
  );
}

/// Tenta inicializar um serviço. Se falhar, loga o erro e retorna [fallback].
Future<T> _initSafe<T>(Future<T> Function() fn, T fallback) async {
  try {
    return await fn();
  } catch (e, stack) {
    debugPrint('[FATAL] Erro ao inicializar serviço: $e\n$stack');
    return fallback;
  }
}
