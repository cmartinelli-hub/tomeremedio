enum StatusAdministracao {
  pendente,
  confirmado,
  escalonadoTts,
  escalonadoChamada,
  ignorado;

  String get label {
    switch (this) {
      case StatusAdministracao.pendente:
        return 'Pendente';
      case StatusAdministracao.confirmado:
        return 'Confirmado';
      case StatusAdministracao.escalonadoTts:
        return 'Avisado por voz';
      case StatusAdministracao.escalonadoChamada:
        return 'Contato de emergência acionado';
      case StatusAdministracao.ignorado:
        return 'Ignorado';
    }
  }
}

class LogAdministracao {
  final int? id;
  final int medicamentoId;
  final String medicamentoNome;
  final String dosagem;
  final DateTime dataHoraProgramada;
  final DateTime? dataHoraConfirmacao;
  final StatusAdministracao status;
  final int? minutosParaEscalonamento;
  final String? observacao;

  LogAdministracao({
    this.id,
    required this.medicamentoId,
    required this.medicamentoNome,
    required this.dosagem,
    required this.dataHoraProgramada,
    this.dataHoraConfirmacao,
    this.status = StatusAdministracao.pendente,
    this.minutosParaEscalonamento,
    this.observacao,
  });

  LogAdministracao copyWith({
    int? id,
    int? medicamentoId,
    String? medicamentoNome,
    String? dosagem,
    DateTime? dataHoraProgramada,
    DateTime? dataHoraConfirmacao,
    StatusAdministracao? status,
    int? minutosParaEscalonamento,
    String? observacao,
  }) {
    return LogAdministracao(
      id: id ?? this.id,
      medicamentoId: medicamentoId ?? this.medicamentoId,
      medicamentoNome: medicamentoNome ?? this.medicamentoNome,
      dosagem: dosagem ?? this.dosagem,
      dataHoraProgramada: dataHoraProgramada ?? this.dataHoraProgramada,
      dataHoraConfirmacao: dataHoraConfirmacao ?? this.dataHoraConfirmacao,
      status: status ?? this.status,
      minutosParaEscalonamento: minutosParaEscalonamento ?? this.minutosParaEscalonamento,
      observacao: observacao ?? this.observacao,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'medicamentoId': medicamentoId,
      'medicamentoNome': medicamentoNome,
      'dosagem': dosagem,
      'dataHoraProgramada': dataHoraProgramada.millisecondsSinceEpoch,
      'dataHoraConfirmacao': dataHoraConfirmacao?.millisecondsSinceEpoch,
      'status': status.index,
      'minutosParaEscalonamento': minutosParaEscalonamento,
      'observacao': observacao,
    };
  }

  factory LogAdministracao.fromMap(Map<String, dynamic> map) {
    return LogAdministracao(
      id: map['id'] as int?,
      medicamentoId: map['medicamentoId'] as int,
      medicamentoNome: map['medicamentoNome'] as String,
      dosagem: map['dosagem'] as String,
      dataHoraProgramada:
          DateTime.fromMillisecondsSinceEpoch(map['dataHoraProgramada'] as int),
      dataHoraConfirmacao: map['dataHoraConfirmacao'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dataHoraConfirmacao'] as int)
          : null,
      status: StatusAdministracao.values[map['status'] as int? ?? 0],
      minutosParaEscalonamento: map['minutosParaEscalonamento'] as int?,
      observacao: map['observacao'] as String?,
    );
  }

  Duration get tempoAposAlarme {
    final referencia = dataHoraConfirmacao ?? DateTime.now();
    return referencia.difference(dataHoraProgramada);
  }

  bool get foiConfirmado =>
      status == StatusAdministracao.confirmado;

  bool get foiEscalonado =>
      status == StatusAdministracao.escalonadoTts ||
      status == StatusAdministracao.escalonadoChamada;

  @override
  String toString() =>
      'Log($medicamentoNome, ${status.label}, prog: $dataHoraProgramada)';
}
