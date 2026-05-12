import 'package:flutter/material.dart';
import 'services/database_service.dart';
import 'services/alarme_service.dart';
import 'screens/home_screen.dart';

class TomeremedioApp extends StatefulWidget {
  const TomeremedioApp({super.key});

  @override
  State<TomeremedioApp> createState() => _TomeremedioAppState();
}

class _TomeremedioAppState extends State<TomeremedioApp> {
  @override
  void initState() {
    super.initState();
    // Captura erros não tratados da árvore de widgets
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      debugPrint('[APP] Erro não tratado: ${details.exception}\n${details.stack}');
    };
    _agendarAlarmesIniciais();
  }

  Future<void> _agendarAlarmesIniciais() async {
    try {
      final db = DatabaseService();
      final alarme = AlarmeService();
      final medicamentos = await db.listarMedicamentos(apenasAtivos: true);
      await alarme.agendarTodosAlarmes(medicamentos);
    } catch (e) {
      debugPrint('[App] Erro ao agendar alarmes iniciais: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tome Remédio',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const HomeScreen(),
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue.shade800,
        brightness: Brightness.light,
      ),

      // Fonte global grande para acessibilidade
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontSize: 22),
        titleMedium: TextStyle(fontSize: 20),
        titleSmall: TextStyle(fontSize: 18),
        bodyLarge: TextStyle(fontSize: 18),
        bodyMedium: TextStyle(fontSize: 16),
        labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),

      // Botões grandes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      // Inputs grandes
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(fontSize: 18),
        hintStyle: const TextStyle(fontSize: 18),
      ),

      // Cards
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Alto contraste
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 4,
      ),
    );
  }
}
