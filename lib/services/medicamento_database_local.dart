import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/medicamento.dart';

class MedicamentoEntry {
  final String nome;
  final String dosagemSugerida;
  final String frequencia;
  final int intervaloHoras;
  final String categoria;
  final bool generico;

  MedicamentoEntry({
    required this.nome,
    required this.dosagemSugerida,
    required this.frequencia,
    required this.intervaloHoras,
    required this.categoria,
    required this.generico,
  });

  factory MedicamentoEntry.fromJson(Map<String, dynamic> json) {
    return MedicamentoEntry(
      nome: json['nome'] as String,
      dosagemSugerida: json['dosagemSugerida'] as String,
      frequencia: json['frequencia'] as String,
      intervaloHoras: json['intervaloHoras'] as int,
      categoria: json['categoria'] as String,
      generico: (json['comerciais'] as List?)?.isEmpty ?? true,
    );
  }

  Medicamento toMedicamento({List<String> horarios = const []}) {
    return Medicamento(
      nome: nome,
      dosagem: dosagemSugerida,
      frequencia: frequencia,
      intervaloHoras: intervaloHoras,
      horarios: horarios,
    );
  }
}

class MedicamentoDatabaseLocal {
  static final MedicamentoDatabaseLocal _instance = MedicamentoDatabaseLocal._internal();
  factory MedicamentoDatabaseLocal() => _instance;
  MedicamentoDatabaseLocal._internal();

  List<MedicamentoEntry>? _todos;
  bool _carregado = false;

  bool get carregado => _carregado;

  Future<void> carregar() async {
    if (_carregado) return;

    try {
      final jsonStr = await rootBundle.loadString(
        'assets/medicamentos/medicamentos_brasil.json',
      );
      final lista = jsonDecode(jsonStr) as List;
      _todos = lista.map((item) => MedicamentoEntry.fromJson(item)).toList();
      _carregado = true;
      debugPrint('[MedDB] ${_todos!.length} medicamentos carregados');
    } catch (e) {
      debugPrint('[MedDB] Erro ao carregar: $e');
      _todos = [];
      _carregado = true;
    }
  }

  int get total => _todos?.length ?? 0;

  /// Busca medicamentos pelo nome (autocomplete)
  List<MedicamentoEntry> buscar(String query, {int limite = 10}) {
    if (_todos == null || query.trim().isEmpty) return [];

    final q = query.toLowerCase().trim();
    final resultados = <MedicamentoEntry>[];
    final visto = <String>{};

    for (final med in _todos!) {
      if (resultados.length >= limite) break;
      if (visto.contains(med.nome)) continue;

      final nome = med.nome.toLowerCase();
      // Busca por início do nome ou palavra-chave
      if (nome.startsWith(q) || nome.contains(' ($q') || nome.contains(' $q')) {
        resultados.add(med);
        visto.add(med.nome);
      }
    }

    // Segunda passada: qualquer match parcial se não encheu
    if (resultados.length < limite) {
      for (final med in _todos!) {
        if (resultados.length >= limite) break;
        if (visto.contains(med.nome)) continue;

        final nome = med.nome.toLowerCase();
        if (nome.contains(q)) {
          resultados.add(med);
          visto.add(med.nome);
        }
      }
    }

    return resultados;
  }

  /// Busca exata pelo nome (ignorando dosagem)
  MedicamentoEntry? buscarExato(String nome) {
    if (_todos == null) return null;

    final q = nome.toLowerCase().trim();
    for (final med in _todos!) {
      if (med.nome.toLowerCase() == q) {
        return med;
      }
    }
    return null;
  }

  /// Retorna todas as categorias disponíveis
  List<String> get categorias {
    if (_todos == null) return [];
    return _todos!.map((m) => m.categoria).toSet().toList()..sort();
  }

  /// Retorna medicamentos de uma categoria
  List<MedicamentoEntry> porCategoria(String categoria) {
    if (_todos == null) return [];
    return _todos!.where((m) => m.categoria == categoria).toList();
  }
}
