import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/medicamento.dart';
import '../models/log_administracao.dart';
import 'tts_service.dart';
import 'database_service.dart';

enum EstadoEscalonamento {
  aguardando,
  tts5Minutos,
  chamada10Minutos,
  concluido,
  cancelado,
}

class EscalonamentoService extends ChangeNotifier {
  static final EscalonamentoService _instance = EscalonamentoService._internal();
  factory EscalonamentoService() => _instance;
  EscalonamentoService._internal();

  final TtsService _tts = TtsService();
  final DatabaseService _db = DatabaseService();

  Timer? _timer5min;
  Timer? _timer10min;
  EstadoEscalonamento _estado = EstadoEscalonamento.aguardando;
  int? _logIdAtual;
  int? _medicamentoIdAtual;
  String _medicamentoNomeAtual = '';
  bool _canceladoPorUsuario = false;

  EstadoEscalonamento get estado => _estado;
  bool get estaMonitorando => _estado == EstadoEscalonamento.aguardando;
  bool get estaEmAlerta =>
      _estado == EstadoEscalonamento.tts5Minutos ||
      _estado == EstadoEscalonamento.chamada10Minutos;

  // Inicia o monitoramento após um alarme disparar
  Future<void> iniciarMonitoramento({
    required int medicamentoId,
    required String medicamentoNome,
    required String dosagem,
    required DateTime dataHoraProgramada,
  }) async {
    cancelarMonitoramento();

    _estado = EstadoEscalonamento.aguardando;
    _canceladoPorUsuario = false;
    _medicamentoIdAtual = medicamentoId;
    _medicamentoNomeAtual = medicamentoNome;

    // Cria log pendente
    final logId = await _db.inserirLog(LogAdministracao(
      medicamentoId: medicamentoId,
      medicamentoNome: medicamentoNome,
      dosagem: dosagem,
      dataHoraProgramada: dataHoraProgramada,
    ));
    _logIdAtual = logId;

    // Timer de 5 minutos: TTS de alerta
    _timer5min = Timer(const Duration(minutes: 5), () {
      if (_canceladoPorUsuario) return;
      _executarAlerta5Minutos();
    });

    // Timer de 10 minutos: chamada de emergência
    _timer10min = Timer(const Duration(minutes: 10), () {
      if (_canceladoPorUsuario) return;
      _executarAlerta10Minutos();
    });

    debugPrint('[Escalonamento] Monitoramento iniciado para $medicamentoNome (log #$logId)');
    notifyListeners();
  }

  Future<void> _executarAlerta5Minutos() async {
    if (_canceladoPorUsuario || _logIdAtual == null) return;

    _estado = EstadoEscalonamento.tts5Minutos;

    // Atualiza status no log
    await _db.atualizarStatusLog(
      _logIdAtual!,
      StatusAdministracao.escalonadoTts,
      minutos: 5,
    );

    // TTS alerta
    await _tts.falarAlerta5Minutos(_medicamentoNomeAtual);

    debugPrint('[Escalonamento] Alerta TTS de 5 min disparado para $_medicamentoNomeAtual');
    notifyListeners();
  }

  Future<void> _executarAlerta10Minutos() async {
    if (_canceladoPorUsuario || _logIdAtual == null) return;

    _estado = EstadoEscalonamento.chamada10Minutos;

    // TTS de urgência
    await _tts.falarAlerta10Minutos();

    // Verifica se tem contato de emergência cadastrado
    final contato = await _db.getPrimeiroContato();

    if (contato != null) {
      // Atualiza status no log
      await _db.atualizarStatusLog(
        _logIdAtual!,
        StatusAdministracao.escalonadoChamada,
        minutos: 10,
      );

      debugPrint('[Escalonamento] Chamada de emergência para ${contato.nome} ($_medicamentoNomeAtual)');
      // Retorna info para a UI abrir a ligação
    } else {
      debugPrint('[Escalonamento] Nenhum contato de emergência cadastrado!');
    }

    notifyListeners();
  }

  // Confirma que o usuário tomou o remédio
  Future<void> confirmarDose() async {
    if (_logIdAtual == null) return;

    await _db.confirmarDose(_logIdAtual!);
    await _db.registrarDoseTomada(_medicamentoIdAtual!);

    final minutosDecorridos = _calcularMinutosDecorridos();
    await _db.atualizarStatusLog(
      _logIdAtual!,
      StatusAdministracao.confirmado,
      minutos: minutosDecorridos,
    );

    _canceladoPorUsuario = true;
    _estado = EstadoEscalonamento.concluido;

    await _tts.falar('Remédio confirmado com sucesso!');

    debugPrint('[Escalonamento] Dose confirmada após $minutosDecorridos min');
    notifyListeners();
  }

  // Verifica se o remédio já foi tomado (trava de dose dupla)
  Future<bool> verificarTravaDose(Medicamento medicamento) async {
    if (!medicamento.podeTomar) {
      final tempoRestante = medicamento.tempoRestanteParaProximaDose;
      await _tts.falar(
        'ATENÇÃO! Você já tomou ${medicamento.nome}. '
        'A próxima dose é em ${tempoRestante.inHours} horas e ${tempoRestante.inMinutes.remainder(60)} minutos.',
        taxa: 0.35,
        volume: 1.0,
      );
      return true; // TRAVADO
    }
    return false; // PODE TOMAR
  }

  // Cancela o monitoramento (usuário interagiu)
  void cancelarMonitoramento() {
    _canceladoPorUsuario = true;
    _estado = EstadoEscalonamento.cancelado;
    _timer5min?.cancel();
    _timer10min?.cancel();
    _timer5min = null;
    _timer10min = null;
    notifyListeners();
  }

  int? _calcularMinutosDecorridos() {
    if (_logIdAtual == null) return null;
    // Retorna valor aproximado baseado nos timers
    if (_estado == EstadoEscalonamento.tts5Minutos) return 5;
    if (_estado == EstadoEscalonamento.chamada10Minutos) return 10;
    return 0;
  }

  @override
  void dispose() {
    cancelarMonitoramento();
    super.dispose();
  }
}
