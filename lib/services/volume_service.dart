import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Serviço para gerenciar volume de alarme no Android.
/// No Android, usa o STREAM_ALARM que ignora o modo silencioso.
class VolumeService {
  static final VolumeService _instance = VolumeService._internal();
  factory VolumeService() => _instance;
  VolumeService._internal();

  /// Ativa o volume de alarme no nível máximo.
  /// No Android, alarmes tocam no STREAM_ALARM que ignora:
  /// - Modo silencioso / DND (Do Not Disturb)
  /// - Modo vibrar apenas
  /// - Volume de mídia baixo
  Future<bool> forcarVolumeAlarme() async {
    if (!Platform.isAndroid) {
      debugPrint('[VolumeService] Volume de alarme só suportado no Android');
      return false;
    }

    try {
      // Usa o canal de áudio ALARM do Android via platform channel
      // A implementação nativa força o áudio para STREAM_ALARM
      const platform = MethodChannel('com.tomeremedio.app/volume');
      final result = await platform.invokeMethod<bool>('setAlarmVolume') ?? false;

      debugPrint('[VolumeService] Volume de alarme ativado: $result');
      return result;
    } catch (e) {
      debugPrint('[VolumeService] Erro ao forçar volume de alarme: $e');

      // Fallback: log do erro mas não trava o app
      return false;
    }
  }

  /// Verifica se o volume de alarme está ativo
  Future<bool> verificarVolumeAlarme() async {
    if (!Platform.isAndroid) return false;

    try {
      const platform = MethodChannel('com.tomeremedio.app/volume');
      final result = await platform.invokeMethod<bool>('getAlarmVolumeStatus') ?? false;
      return result;
    } catch (e) {
      debugPrint('[VolumeService] Erro ao verificar volume: $e');
      return false;
    }
  }
}
