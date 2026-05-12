import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;

  Future<void> init() async {
    await _tts.setLanguage('pt-BR');
    await _tts.setSpeechRate(0.45); // Mais lento para idosos
    await _tts.setPitch(0.9);
    await _tts.setVolume(1.0);

    _tts.setCompletionHandler(() {
      _isSpeaking = false;
    });
  }

  Future<void> falar(String texto, {double taxa = 0.45, double volume = 1.0}) async {
    try {
      _isSpeaking = true;
      await _tts.setSpeechRate(taxa);
      await _tts.setVolume(volume);
      await _tts.speak(texto);
    } catch (e) {
      _isSpeaking = false;
    }
  }

  Future<void> falarMedicamento(String nomeMedicamento, String dosagem) async {
    await falar(
      'Atenção! Está na hora de tomar seu remédio: $nomeMedicamento, $dosagem. '
      'Por favor, confirme a ingestão no aplicativo.',
      taxa: 0.40,
      volume: 1.0,
    );
  }

  Future<void> falarAlerta5Minutos(String nomeMedicamento) async {
    await falar(
      'ALERTA! $nomeMedicamento! Por favor, tome seu remédio! '
      'Já se passaram 5 minutos desde o alarme.',
      taxa: 0.38,
      volume: 1.0,
    );
  }

  Future<void> falarAlerta10Minutos() async {
    await falar(
      'URGENTE! Vou ligar para seu contato de emergência agora!',
      taxa: 0.38,
      volume: 1.0,
    );
  }

  Future<void> parar() async {
    _isSpeaking = false;
    await _tts.stop();
  }

  bool get isSpeaking => _isSpeaking;

  Future<void> dispose() async {
    await parar();
  }
}
