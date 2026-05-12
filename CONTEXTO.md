# CONTEXTO.md — Tome Remédio

> Aplicativo Flutter de segurança na administração de medicamentos para idosos (público pós-AVC).
> Licença: GPLv3 | Distribuição: Play Store | Sem anúncios | Privacidade total | Offline-first

---

## Filosofia do Projeto

O Tome Remédio nasceu de uma necessidade real: evitar que idosos esqueçam de tomar medicamentos ou sofram sobredoses por esquecimento. O projeto prioriza:

- **Privacidade total** — Dados armazenados localmente (SQLite). Nada vai pra nuvem.
- **Acessibilidade radical** — Botões gigantes, fontes 20sp+, alto contraste, TTS nativo.
- **Segurança por design** — Trava de dose dupla, escalonamento de cuidado, alarmes que ignoram modo silencioso.
- **Código aberto (GPLv3)** — Sem lock-in, sem servidor central, sem anúncios.
- **Offline-first** — Ideal para idosos que nem sempre têm internet estável. Zero dependência de API externa.
- **Leve** — Funciona em hardware modesto (Android 5+). Sem processamento pesado.

---

## Arquitetura V1 — Offline-first

```
                    ┌─────────────────────┐
                    │   Cadastro por Voz   │
                    │  (speech_to_text)    │  ← funciona em Samsung, Motorola, Xiaomi etc.
                    └──────────┬──────────┘
                               │ fala → texto
                               ▼
                    ┌─────────────────────┐
                    │  Banco Local de      │
                    │  Medicamentos (JSON) │ ← 684 medicamentos, 47 cat., 1037 marcas
                    │  + Autocomplete      │
                    └──────────┬──────────┘
                               │ seleção → preenche nome/dosagem/frequência
                               ▼
                    ┌─────────────────────┐
                    │   SQLite (sqflite)   │ ← dados do usuário
                    │   Med + Contatos     │
                    └──────────┬──────────┘
                               │
          ┌────────────────────┼────────────────────┐
          ▼                    ▼                    ▼
   Alarme Service      Escalonamento          TTS Service
   (AlarmManager)      (5min → TTS,           (flutter_tts)
                       10min → ligação)
```

---

## Estrutura do Projeto

```
/nc/projetos/tomeremedio/
├── assets/medicamentos/
│   └── medicamentos_brasil.json       # 684 medicamentos brasileiros
├── lib/
│   ├── main.dart                      # Entry point, injeção de dependências
│   ├── app.dart                       # Configuração do MaterialApp e tema
│   ├── models/
│   │   ├── medicamento.dart           # Medicamento + trava de dose
│   │   ├── contato_emergencia.dart    # Contato para escalonamento
│   │   └── log_administracao.dart     # Log com status de administração
│   ├── services/
│   │   ├── database_service.dart      # SQLite (sqflite) singleton
│   │   ├── alarme_service.dart        # Android Alarm Manager + notificações
│   │   ├── tts_service.dart           # Text-to-Speech (flutter_tts)
│   │   ├── escalonamento_service.dart # Núcleo do escalonamento de cuidado
│   │   ├── gemini_service.dart        # [DESATIVADO] Substituído por voz + banco local
│   │   ├── volume_service.dart        # Volume de alarme (STREAM_ALARM)
│   │   ├── voz_service.dart           # Speech-to-Text (entrada por fala)
│   │   └── medicamento_database_local.dart  # Busca no JSON de medicamentos
│   ├── screens/
│   │   ├── home_screen.dart           # Lista de medicamentos + status
│   │   ├── cadastro_medicamento_screen.dart  # Cadastro com voz + busca
│   │   ├── perfil_screen.dart         # Perfil + contato emergência
│   │   └── contato_emergencia_screen.dart    # CRUD de contato
│   └── widgets/
│       ├── botao_gigante.dart         # Botão 80px com fonte 22sp
│       ├── card_medicamento.dart      # Card expansivo de medicamento
│       └── alarme_dialog.dart         # Diálogo de confirmação
├── android/app/src/main/
│   ├── AndroidManifest.xml            # Permissões essenciais
│   └── kotlin/.../MainActivity.kt     # Platform channel do volume
├── test/
│   ├── escalonamento_test.dart        # 11 testes unitários
│   └── widget_test.dart               # Smoke test
├── gerar_medicamentos.py              # Script para gerar o JSON de medicamentos
├── pubspec.yaml
├── LICENSE (GPLv3)
├── CONTEXTO.md
└── .gitignore
```

---

## Funcionalidades Implementadas

### 1. Cadastro de Medicamentos (V1 Offline)
- **Banco local** com **684 medicamentos brasileiros** em 47 categorias, incluindo mais de 1000 marcas comerciais
- **Autocomplete** enquanto digita — mostra nome, dosagem sugerida, frequência e categoria
- **Entrada por voz** (`speech_to_text`) — funciona em aparelhos com Google Play Services
- Em aparelhos sem suporte de voz (Honor, Huawei), a seção de voz aparece com aviso, e o autocomplete funciona como entrada principal
- Ao selecionar um medicamento do banco, preenche: nome, dosagem, frequência e intervalo de segurança
- Câmera opcional apenas como anexo visual (sem processamento)
- Dropdown de frequência com geração automática de horários
- Slider de intervalo de segurança (4h a 24h)

### 2. Trava de Dose Dupla
- Impede confirmação do mesmo medicamento dentro do intervalo de segurança
- Exibe alerta visual + sonoro com tempo restante para próxima dose
- Validado pelo método `Medicamento.podeTomar`

### 3. Sistema de Alarmes
- Usa `android_alarm_manager_plus` para alarmes com app fechado
- `wakeup: true` + `rescheduleOnReboot: true` + `allowWhileIdle: true`
- Notificações locais com `flutter_local_notifications` (fullScreenIntent)
- Volume de alarme via `STREAM_ALARM` (ignora modo silencioso e DND)

### 4. Text-to-Speech (TTS)
- Voz em português brasileiro com taxa lenta (0.40)
- Lê nome do medicamento + dosagem no momento do alarme
- Três níveis de alerta: normal, 5 minutos, 10 minutos

### 5. Escalonamento de Cuidado (Círculo de Confiança)

```
Alarme dispara → TTS + Notificação
    │
    ├── Confirmação do usuário → Log "confirmado", ciclo encerrado
    │
    ├── 5 MINUTOS sem resposta → TTS de ALERTA
    │     "ALERTA! Tome seu remédio!"
    │     Log → "escalonadoTts"
    │
    └── 10 MINUTOS sem resposta → TTS URGÊNCIA + Ligação
          "URGENTE! Vou ligar para emergência!"
          url_launcher → chamada para contato cadastrado
          Log → "escalonadoChamada"
```

### 6. Volume de Alarme (Android)
- Platform channel em Kotlin para forçar `AudioManager.STREAM_ALARM` ao máximo
- Ignora modo silencioso, "Não Perturbe" e vibrar apenas
- Ideal para idosos que mantêm celular no silencioso

### 7. Interface Acessível
- Botões com 80px de altura e fontes 22sp
- Cards expansivos com status visual (verde/vermelho)
- Navegação linear sem menus complexos
- Diálogos de confirmação com botões gigantes

---

## Banco Local de Medicamentos

O arquivo `assets/medicamentos/medicamentos_brasil.json` contém **684 entradas** em **47 categorias**, gerado pelo script `gerar_medicamentos.py`. Peso total ~151KB.

### Categorias e quantidade de entradas

| Categoria | Entradas | Categoria | Entradas |
|-----------|----------|-----------|----------|
| Anti-hipertensivo | 35 | Diurético | 14 |
| Antidiabético | 25 | Estatina | 16 |
| Betabloqueador | 17 | Antiplaquetário | 6 |
| Protetor Gástrico | 20 | Antidepressivo | 31 |
| Ansiolítico | 15 | Anticonvulsivante | 29 |
| Antipsicótico | 22 | Antiparkinsoniano | 16 |
| Antidemencial | 12 | Suplemento | 45 |
| Analgésico | 22 | Analgésico Opioide | 15 |
| Corticosteroide | 15 | Anticoagulante | 13 |
| Cardiotônico | 12 | Vasodilatador | 7 |
| Hormônio Tireoidiano | 10 | Fitoterápico | 35 |
| Antibiótico | 24 | Antiviral | 12 |
| Antifúngico | 10 | Antialérgico | 10 |
| Broncodilatador | 14 | Antigotoso | 6 |
| Hipnótico | 10 | Labirintopatia | 9 |
| Antiemético | 8 | Antiespasmódico | 6 |
| Anti-inflamatório | 16 | Anticoncepcional | 9 |
| Estabilizador de Humor | 5 | Antiparasitário | 10 |
| Colírio/Otológico | 9 | Dermatológico | 20 |
| Glaucoma | 9 | Hiperplasia Prostática | 9 |
| Incontinência Urinária | 9 | Osteoporose | 8 |
| Disfunção Erétil | 7 | Neuromuscular | 10 |
| Venoso | 7 | Dependência Química | 6 |
| Cuidados Paliativos | 9 | | |

O script `gerar_medicamentos.py` pode ser expandido para adicionar mais entradas facilmente.
Baseado em RENAME, ANVISA e Bulário Eletrônico.

---

## Decisões Técnicas

### Por que remover o Gemini?
- API Key viola a privacidade (dados enviados ao servidor Google)
- Exige conexão com internet
- Adiciona latência e ponto de falha externo
- Incompatível com a filosofia offline-first e GPLv3

### Por que banco local + voz em vez de OCR?
- OCR (ML Kit) adiciona ~5MB ao APK — pesado para hardware modesto
- Tesseract é ainda mais pesado e impreciso em receitas manuscritas
- Idosos com AVC e problemas de visão têm mais facilidade para **falar** do que para digitar
- O speech-to-text do Android é nativo, não adiciona peso ao APK
- O banco local de 684 medicamentos cobre a grande maioria dos casos de uso

---

## Problemas Conhecidos e Soluções

### Tela branca no primeiro build
- **Causa**: `AlarmeService extends ChangeNotifier` mas estava registrado como `Provider` genérico. O Provider bloqueia porque não consegue notificar mudanças.
- **Solução**: Trocar `Provider<AlarmeService>` para `ChangeNotifierProvider<AlarmeService>` em `main.dart`.
- **Fixa estrutural**: Adicionado `_initSafe<T>()` que isola falhas de inicialização por serviço.

### Reconhecimento de voz em aparelhos Honor/Huawei
- **Causa**: Aparelhos sem Google Play Services não têm o motor de reconhecimento de voz.
- **Comportamento**: App detecta automaticamente e oculta o microfone. Mensagem "Voz indisponível neste aparelho. Use a digitação." é exibida.
- **Autocomplete**: Funciona em 100% dos aparelhos como alternativa.

### Permissão USB/adb para desenvolvimento
- **Necessário**: `udev` rule para o dispositivo + usuário no grupo `plugdev`.
- No Debian, `sudo` não está disponível por padrão.

---

## Dependências Atuais

```yaml
sqflite: ^2.3.0                      # Persistência local
android_alarm_manager_plus: ^3.0.4   # Alarmes com app fechado
flutter_tts: ^3.8.5                  # Text-to-Speech
speech_to_text: ^6.5.0              # Entrada por voz
url_launcher: ^6.2.2                # Ligação de emergência
image_picker: ^1.0.7                # Câmera (anexo visual)
flutter_local_notifications: ^17.0.0 # Notificações locais
provider: ^6.1.1                    # Gerenciamento de estado
permission_handler: ^11.3.0        # Permissões runtime
flutter_lints: ^3.0.1              # Análise estática
```

---

## Build e Testes

```bash
# Build APK debug
flutter build apk --debug
# Saída: build/app/outputs/flutter-apk/app-debug.apk

# Build APK release (exige assinatura configurada)
flutter build apk --release

# Instalar direto no dispositivo conectado
flutter install --debug

# Testes
flutter test                          # 12 testes (11 escalonamento + 1 smoke)
flutter analyze                       # 0 issues

# Logs do dispositivo
flutter run --debug
# Alternativa via adb:
adb logcat | grep flutter
```

---

## Repositório

```bash
git clone https://github.com/cmartinelli-hub/tomeremedio.git
cd tomeremedio
flutter pub get
flutter build apk --debug
```

---

## Melhorias Futuras (V2 em diante)

- [ ] **OCR local** — ML Kit para ler receitas escaneadas (peso no APK)
- [ ] **Código de barras** — Leitor de código de barras da caixa do remédio
- [ ] **Histórico visual** — Gráficos de administração, adesão por período
- [ ] **Múltiplos contatos** — Vários contatos de emergência com prioridade
- [ ] **SMS automático** — Mensagem de texto antes da ligação no escalonamento
- [ ] **Tema preto-e-branco** — Alto contraste máximo para baixa visão
- [ ] **Exportar dados** — CSV dos logs de administração
- [ ] **Widget de alarme** — Atalho na tela inicial do Android
- [ ] **Perfil de cuidador** — Modo cuidador com visão geral de múltiplos idosos
- [ ] **Integração SUS** — Lista de postos, UBS próximas (opcional, requer GPS)
- [ ] **TTS offline puro** — Alternativa para aparelhos sem Google Services

---

## Licença

GNU General Public License v3.0 — veja o arquivo [LICENSE](LICENSE) para detalhes.

---

> **Nota pessoal:** Este app foi motivado por uma perda real. Sete dias sem conseguir avisar. O escalonamento de cuidado é a funcionalidade que transforma o app de um mero lembrete em um **vigia**. A V1 é 100% offline, não pede API key, não envia dados para ninguém. Funciona em qualquer Android 5+ com ou sem internet. O idoso fala o nome do remédio e o app encontra no banco local. Simples, seguro, privado.
