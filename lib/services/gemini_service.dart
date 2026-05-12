/// Gemini Service — DESATIVADO na V1.
///
/// Esta funcionalidade foi desativada porque depende de API Key externa,
/// conexão com internet e envia dados para servidor de terceiros,
/// o que vai contra a filosofia de privacidade total e offline-first do projeto.
///
/// Para V2, podemos implementar OCR local (ML Kit ou Tesseract)
/// para ler receitas médicas sem depender de API externa.
///
/// Enquanto isso, o cadastro de medicamentos usa:
/// - Banco local com 93 medicamentos brasileiros comuns
/// - Entrada por voz (speech-to-text nativo do Android)
/// - Autocomplete com busca no banco local
/// - Câmera apenas como anexo visual (sem processamento)
class GeminiService {
  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal();

  bool get disponivel => false;

  void configurarApiKey(String key) {
    // Não operacional na V1
  }

  bool get temApiKey => false;
}
