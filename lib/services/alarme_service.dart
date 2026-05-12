import 'package:flutter/foundation.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/medicamento.dart';
import 'escalonamento_service.dart';
import 'tts_service.dart';

const String isolateChannelId = 'alarmes_medicamentos';
const String isolateChannelName = 'Alarmes de Medicamentos';
const String isolateChannelDesc = 'Notificações para horário de medicamentos';

class AlarmeService extends ChangeNotifier {
  static final AlarmeService _instance = AlarmeService._internal();
  factory AlarmeService() => _instance;
  AlarmeService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  bool _inicializado = false;

  Future<void> init() async {
    if (_inicializado) return;

    // Inicializa notificações locais
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Inicializa AlarmManager
    await AndroidAlarmManager.initialize();

    _inicializado = true;
    debugPrint('[AlarmeService] Inicializado com sucesso');
  }

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('[AlarmeService] Notificação tocada: ${response.payload}');
  }

  // Agenda alarme para um medicamento em horário específico
  Future<bool> agendarAlarme({
    required int medicamentoId,
    required String medicamentoNome,
    required String dosagem,
    required DateTime dataHora,
  }) async {
    try {
      final alarmeId = _gerarAlarmeId(medicamentoId, dataHora);

      void callback() => _alarmeCallback(
        medicamentoId: medicamentoId,
        medicamentoNome: medicamentoNome,
        dosagem: dosagem,
      );

      final ok = await AndroidAlarmManager.oneShotAt(
        dataHora,
        alarmeId,
        callback,
        exact: true,
        wakeup: true,
        allowWhileIdle: true,
        rescheduleOnReboot: true,
      );

      if (ok) {
        debugPrint('[AlarmeService] Alarme agendado: $medicamentoNome às $dataHora (id: $alarmeId)');
      }
      return ok;
    } catch (e) {
      debugPrint('[AlarmeService] Erro ao agendar alarme: $e');
      return false;
    }
  }

  // Agenda todos os alarmes do dia para um medicamento
  Future<void> agendarAlarmesMedicamento(Medicamento medicamento) async {
    if (!medicamento.ativo) return;

    final hoje = DateTime.now();
    final amanha = hoje.add(const Duration(days: 1));

    for (final horario in medicamento.horarios) {
      final parts = horario.split(':');
      if (parts.length != 2) continue;

      final hora = int.tryParse(parts[0]) ?? 0;
      final minuto = int.tryParse(parts[1]) ?? 0;

      var dataHora = DateTime(hoje.year, hoje.month, hoje.day, hora, minuto);

      // Se já passou, agenda para amanhã
      if (dataHora.isBefore(hoje)) {
        dataHora = DateTime(amanha.year, amanha.month, amanha.day, hora, minuto);
      }

      await agendarAlarme(
        medicamentoId: medicamento.id!,
        medicamentoNome: medicamento.nome,
        dosagem: medicamento.dosagem,
        dataHora: dataHora,
      );
    }
  }

  // Agenda alarmes para todos os medicamentos ativos
  Future<void> agendarTodosAlarmes(List<Medicamento> medicamentos) async {
    for (final med in medicamentos) {
      await agendarAlarmesMedicamento(med);
    }
  }

  // Cancela alarme específico
  Future<void> cancelarAlarme(int medicamentoId, DateTime dataHora) async {
    final alarmeId = _gerarAlarmeId(medicamentoId, dataHora);
    await AndroidAlarmManager.cancel(alarmeId);
    debugPrint('[AlarmeService] Alarme cancelado: id $alarmeId');
  }

  // Cancela todos os alarmes de um medicamento
  Future<void> cancelarAlarmesMedicamento(int medicamentoId) async {
    // Cancela alarmes futuros (próximas 24h)
    final agora = DateTime.now();
    for (var i = 0; i < 24; i++) {
      final hora = agora.add(Duration(hours: i));
      final alarmeId = _gerarAlarmeId(medicamentoId, hora);
      await AndroidAlarmManager.cancel(alarmeId);
    }
  }

  // Callback executado no isolate do alarme
  static Future<void> _alarmeCallback({
    required int medicamentoId,
    required String medicamentoNome,
    required String dosagem,
  }) async {
    debugPrint('[Alarme] Disparado: $medicamentoNome ($dosagem)');

    // Inicializa serviços no isolate
    final tts = TtsService();
    await tts.init();

    // Toca o alarme: TTS com nome do medicamento
    await tts.falarMedicamento(medicamentoNome, dosagem);

    // Mostra notificação
    final notifications = FlutterLocalNotificationsPlugin();
    const androidDetails = AndroidNotificationDetails(
      isolateChannelId,
      isolateChannelName,
      channelDescription: isolateChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      autoCancel: true,
      playSound: true,
      enableVibration: true,
      ongoing: false,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await notifications.show(
      medicamentoId,
      'Hora do Remédio!',
      '$medicamentoNome - $dosagem',
      details,
    );

    // Inicia escalonamento
    final escalonamento = EscalonamentoService();
    await escalonamento.iniciarMonitoramento(
      medicamentoId: medicamentoId,
      medicamentoNome: medicamentoNome,
      dosagem: dosagem,
      dataHoraProgramada: DateTime.now(),
    );
  }

  // Notificação local imediata (para testes)
  Future<void> mostrarNotificacaoImediata({
    required int id,
    required String titulo,
    required String corpo,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      isolateChannelId,
      isolateChannelName,
      channelDescription: isolateChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      playSound: true,
      enableVibration: true,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _notifications.show(id, titulo, corpo, details);
  }

  int _gerarAlarmeId(int medicamentoId, DateTime dataHora) {
    // ID único baseado no medicamento + horário
    return medicamentoId * 10000 +
        dataHora.hour * 100 +
        dataHora.minute;
  }

}
