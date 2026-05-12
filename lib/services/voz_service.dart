import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

class VozService {
  static final VozService _instance = VozService._internal();
  factory VozService() => _instance;
  VozService._internal();

  final SpeechToText _speech = SpeechToText();
  bool _disponivel = false;
  bool _ouvindo = false;
  String _ultimoReconhecimento = '';

  bool get disponivel => _disponivel;
  bool get ouvindo => _ouvindo;
  String get ultimoReconhecimento => _ultimoReconhecimento;

  Future<bool> init() async {
    if (_disponivel) return true;

    try {
      _disponivel = await _speech.initialize(
        onError: (error) {
          debugPrint('[Voz] Erro: $error');
          _ouvindo = false;
        },
        onStatus: (status) {
          debugPrint('[Voz] Status: $status');
          if (status == 'done' || status == 'notListening') {
            _ouvindo = false;
          }
        },
      );

      if (_disponivel) {
        debugPrint('[Voz] Reconhecimento de voz disponível');
      } else {
        debugPrint('[Voz] Reconhecimento de voz NÃO disponível');
      }

      return _disponivel;
    } catch (e) {
      debugPrint('[Voz] Erro ao inicializar: $e');
      _disponivel = false;
      return false;
    }
  }

  Future<String> escutar({Duration timeout = const Duration(seconds: 15)}) async {
    if (!_disponivel) {
      await init();
      if (!_disponivel) return '';
    }

    _ouvindo = true;
    _ultimoReconhecimento = '';

    final completer = Completer<String>();

    final listenOptions = SpeechListenOptions(
      cancelOnError: true,
      partialResults: true,
    );

    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        final texto = result.recognizedWords;
        if (texto.isNotEmpty) {
          _ultimoReconhecimento = texto;
        }
        if (result.finalResult) {
          _ouvindo = false;
          completer.complete(texto);
        }
      },
      localeId: 'pt_BR',
      listenFor: timeout,
      listenOptions: listenOptions,
    );

    // Se o timeout passar sem resultado final, retorna o parcial
    try {
      return await completer.future.timeout(timeout);
    } catch (_) {
      await parar();
      return _ultimoReconhecimento;
    }
  }

  Future<void> parar() async {
    _ouvindo = false;
    await _speech.stop();
  }

  Future<void> dispose() async {
    await parar();
  }
}
