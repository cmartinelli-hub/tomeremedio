class Medicamento {
  final int? id;
  final String nome;
  final String dosagem;
  final String frequencia; // ex: "1 vez ao dia", "8 em 8 horas"
  final int intervaloHoras; // intervalo de segurança em horas
  final String? fotoPath;
  final List<String> horarios; // HH:mm
  final DateTime? ultimaDoseTimestamp;
  final bool ativo;
  final String? instrucoesExtras;

  Medicamento({
    this.id,
    required this.nome,
    required this.dosagem,
    required this.frequencia,
    this.intervaloHoras = 12,
    this.fotoPath,
    this.horarios = const [],
    this.ultimaDoseTimestamp,
    this.ativo = true,
    this.instrucoesExtras,
  });

  Medicamento copyWith({
    int? id,
    String? nome,
    String? dosagem,
    String? frequencia,
    int? intervaloHoras,
    String? fotoPath,
    List<String>? horarios,
    DateTime? ultimaDoseTimestamp,
    bool? ativo,
    String? instrucoesExtras,
  }) {
    return Medicamento(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      dosagem: dosagem ?? this.dosagem,
      frequencia: frequencia ?? this.frequencia,
      intervaloHoras: intervaloHoras ?? this.intervaloHoras,
      fotoPath: fotoPath ?? this.fotoPath,
      horarios: horarios ?? this.horarios,
      ultimaDoseTimestamp: ultimaDoseTimestamp ?? this.ultimaDoseTimestamp,
      ativo: ativo ?? this.ativo,
      instrucoesExtras: instrucoesExtras ?? this.instrucoesExtras,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'dosagem': dosagem,
      'frequencia': frequencia,
      'intervaloHoras': intervaloHoras,
      'fotoPath': fotoPath,
      'horarios': horarios.join(','),
      'ultimaDoseTimestamp': ultimaDoseTimestamp?.millisecondsSinceEpoch,
      'ativo': ativo ? 1 : 0,
      'instrucoesExtras': instrucoesExtras,
    };
  }

  factory Medicamento.fromMap(Map<String, dynamic> map) {
    return Medicamento(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      dosagem: map['dosagem'] as String,
      frequencia: map['frequencia'] as String,
      intervaloHoras: map['intervaloHoras'] as int? ?? 12,
      fotoPath: map['fotoPath'] as String?,
      horarios: (map['horarios'] as String?)?.split(',').where((h) => h.isNotEmpty).toList() ?? [],
      ultimaDoseTimestamp: map['ultimaDoseTimestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['ultimaDoseTimestamp'] as int)
          : null,
      ativo: (map['ativo'] as int?) == 1,
      instrucoesExtras: map['instrucoesExtras'] as String?,
    );
  }

  bool get podeTomar {
    if (ultimaDoseTimestamp == null) return true;
    final diff = DateTime.now().difference(ultimaDoseTimestamp!);
    return diff.inHours >= intervaloHoras;
  }

  Duration get tempoRestanteParaProximaDose {
    if (ultimaDoseTimestamp == null) return Duration.zero;
    final proximaDose = ultimaDoseTimestamp!.add(Duration(hours: intervaloHoras));
    final diff = proximaDose.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'dosagem': dosagem,
      'frequencia': frequencia,
      'intervaloHoras': intervaloHoras,
    };
  }

  @override
  String toString() => 'Medicamento(id: $id, nome: $nome, dosagem: $dosagem, freq: $frequencia)';
}
