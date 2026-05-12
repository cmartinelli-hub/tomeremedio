class ContatoEmergencia {
  final int? id;
  final String nome;
  final String telefone;
  final String parentesco;
  final bool notificarTts;
  final bool notificarLigacao;

  ContatoEmergencia({
    this.id,
    required this.nome,
    required this.telefone,
    this.parentesco = '',
    this.notificarTts = true,
    this.notificarLigacao = true,
  });

  ContatoEmergencia copyWith({
    int? id,
    String? nome,
    String? telefone,
    String? parentesco,
    bool? notificarTts,
    bool? notificarLigacao,
  }) {
    return ContatoEmergencia(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      telefone: telefone ?? this.telefone,
      parentesco: parentesco ?? this.parentesco,
      notificarTts: notificarTts ?? this.notificarTts,
      notificarLigacao: notificarLigacao ?? this.notificarLigacao,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'telefone': telefone,
      'parentesco': parentesco,
      'notificarTts': notificarTts ? 1 : 0,
      'notificarLigacao': notificarLigacao ? 1 : 0,
    };
  }

  factory ContatoEmergencia.fromMap(Map<String, dynamic> map) {
    return ContatoEmergencia(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      telefone: map['telefone'] as String,
      parentesco: map['parentesco'] as String? ?? '',
      notificarTts: (map['notificarTts'] as int?) == 1,
      notificarLigacao: (map['notificarLigacao'] as int?) == 1,
    );
  }

  @override
  String toString() => 'ContatoEmergencia(id: $id, nome: $nome, tel: $telefone)';
}
