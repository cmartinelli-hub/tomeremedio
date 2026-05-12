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
                    │  (speech_to_text)    │
                    └──────────┬──────────┘
                               │ fala → texto
                               ▼
                    ┌─────────────────────┐
                    │  Banco Local de      │
                    │  Medicamentos (JSON) │ ← 93 medicamentos brasileiros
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
│   └── medicamentos_brasil.json       # 93 medicamentos brasileiros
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
│   └── escalonamento_test.dart        # 11 testes unitários
├── pubspec.yaml
├── LICENSE (GPLv3)
├── CONTEXTO.md
└── .gitignore
```

---

## Funcionalidades Implementadas

### 1. Cadastro de Medicamentos (V1 Offline)
- **Banco local** com 93 medicamentos brasileiros comuns, organizados por categoria
- **Autocomplete** enquanto digita — mostra nome, dosagem sugerida, frequência e categoria
- **Entrada por voz** (`speech_to_text`) — o idoso fala o nome do remédio e o app preenche automaticamente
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

O arquivo `assets/medicamentos/medicamentos_brasil.json` contém 93 entradas cobrindo:

| Categoria | Exemplos |
|-----------|----------|
| Anti-hipertensivo | Losartana, Enalapril, Captopril, Anlodipino |
| Diurético | Hidroclorotiazida, Furosemida, Espironolactona |
| Antidiabético | Metformina, Glibenclamida, Insulina, Dapagliflozina |
| Antiplaquetário | AAS, Clopidogrel |
| Estatina | Sinvastatina, Atorvastatina, Ezetimiba |
| Protetor Gástrico | Omeprazol, Pantoprazol |
| Betabloqueador | Carvedilol, Propranolol, Atenolol |
| Antidepressivo | Escitalopram, Sertralina, Amitriptilina, Mirtazapina |
| Ansiolítico | Clonazepam, Diazepam, Bromazepam |
| Anticonvulsivante | Carbamazepina, Fenitoína, Levetiracetam |
| Antipsicótico | Haloperidol, Risperidona, Quetiapina |
| Antiparkinsoniano | Levodopa, Pramipexol, Biperideno |
| Antidemencial | Donezepila, Rivastigmina |
| Suplemento | Sulfato Ferroso, Vitamina D, Cálcio, Potássio |
| Analgésico | Dipirona, Paracetamol, Tramadol |
| Hormônio Tireoidiano | Levotiroxina Sódica |
| E mais... | |

O peso total do JSON é ~7KB. Zero dependência externa.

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
- O speech-to-text do Android é nativo, offline e não adiciona peso ao APK
- O banco local de 93 medicamentos cobre a grande maioria dos casos de uso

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

## Melhorias Futuras (V2 em diante)

- [ ] OCR local (ML Kit ou Tesseract) para leitura de receitas escaneadas
- [ ] Código de barras da caixa do remédio (barcode_scan2)
- [ ] Histórico de administração com gráficos
- [ ] Suporte a múltiplos contatos de emergência
- [ ] Opção de mensagem SMS antes da ligação
- [ ] Tema de alto contraste preto-e-branco
- [ ] Testes em dispositivo físico Android 5+

---

## Licença

GNU General Public License v3.0 — veja o arquivo [LICENSE](LICENSE) para detalhes.

---

> **Nota pessoal:** Este app foi motivado por uma perda real. Sete dias sem conseguir avisar. O escalonamento de cuidado é a funcionalidade que transforma o app de um mero lembrete em um **vigia**. A V1 é 100% offline, não pede API key, não envia dados para ninguém. Funciona em qualquer Android 5+ com ou sem internet. O idoso fala o nome do remédio e o app encontra no banco local. Simples, seguro, privado.
