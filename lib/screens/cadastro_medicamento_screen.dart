import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../models/medicamento.dart';
import '../services/database_service.dart';
import '../services/alarme_service.dart';
import '../services/voz_service.dart';
import '../services/medicamento_database_local.dart';
import '../widgets/botao_gigante.dart';

class CadastroMedicamentoScreen extends StatefulWidget {
  final Medicamento? medicamento;

  const CadastroMedicamentoScreen({super.key, this.medicamento});

  @override
  State<CadastroMedicamentoScreen> createState() => _CadastroMedicamentoScreenState();
}

class _CadastroMedicamentoScreenState extends State<CadastroMedicamentoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _dosagemController = TextEditingController();
  final _frequenciaController = TextEditingController();
  final _instrucoesController = TextEditingController();

  final _db = DatabaseService();
  final _alarmeService = AlarmeService();
  late final VozService _voz;
  late final MedicamentoDatabaseLocal _medDb;

  String? _fotoPath;
  bool _carregando = false;
  bool _ouvindo = false;
  int _intervaloHoras = 12;
  List<String> _horarios = [];
  bool _isEditing = false;

  // Autocomplete
  List<MedicamentoEntry> _sugestoes = [];
  bool _mostrarSugestoes = false;

  final List<String> _opcoesFrequencia = [
    '1 vez ao dia',
    '2 vezes ao dia',
    '3 vezes ao dia',
    '4 vezes ao dia',
    '6 em 6 horas',
    '8 em 8 horas',
    '12 em 12 horas',
    'Em jejum',
    'Se necessário',
  ];

  @override
  void initState() {
    super.initState();
    _voz = Provider.of<VozService>(context, listen: false);
    _medDb = Provider.of<MedicamentoDatabaseLocal>(context, listen: false);

    if (widget.medicamento != null) {
      _isEditing = true;
      _nomeController.text = widget.medicamento!.nome;
      _dosagemController.text = widget.medicamento!.dosagem;
      _frequenciaController.text = widget.medicamento!.frequencia;
      _instrucoesController.text = widget.medicamento!.instrucoesExtras ?? '';
      _intervaloHoras = widget.medicamento!.intervaloHoras;
      _horarios = List.from(widget.medicamento!.horarios);
      _fotoPath = widget.medicamento!.fotoPath;
    }

    _nomeController.addListener(_onNomeChanged);
  }

  @override
  void dispose() {
    _nomeController.removeListener(_onNomeChanged);
    _nomeController.dispose();
    _dosagemController.dispose();
    _frequenciaController.dispose();
    _instrucoesController.dispose();
    super.dispose();
  }

  void _onNomeChanged() {
    final texto = _nomeController.text;
    if (!_isEditing && texto.isNotEmpty) {
      final resultados = _medDb.buscar(texto, limite: 6);
      setState(() {
        _sugestoes = resultados;
        _mostrarSugestoes = resultados.isNotEmpty;
      });
    } else {
      setState(() {
        _sugestoes = [];
        _mostrarSugestoes = false;
      });
    }
  }

  void _selecionarSugestao(MedicamentoEntry entry) {
    _nomeController.text = entry.nome;
    // Move cursor to end
    _nomeController.selection = TextSelection.fromPosition(
      TextPosition(offset: _nomeController.text.length),
    );
    _dosagemController.text = entry.dosagemSugerida;
    _frequenciaController.text = entry.frequencia;
    setState(() {
      _intervaloHoras = entry.intervaloHoras;
      _mostrarSugestoes = false;
      _sugestoes = [];
      _gerarHorariosPorFrequencia();
    });
  }

  Future<void> _ouvirVoz() async {
    if (_ouvindo) {
      await _voz.parar();
      setState(() => _ouvindo = false);
      return;
    }

    if (!_voz.disponivel) {
      final ok = await _voz.init();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Voz indisponivel neste aparelho. Digite o nome manualmente.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
    }

    setState(() => _ouvindo = true);

    try {
      final texto = await _voz.escutar(timeout: const Duration(seconds: 20));

      if (texto.isNotEmpty && mounted) {
        _nomeController.text = _capitalizar(texto);

        // Tenta buscar automaticamente no banco local
        final resultados = _medDb.buscar(texto, limite: 3);
        if (resultados.isNotEmpty) {
          _selecionarSugestao(resultados.first);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Reconhecido: ${resultados.first.nome}'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao reconhecer voz: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (mounted) setState(() => _ouvindo = false);
  }

  String _capitalizar(String texto) {
    if (texto.isEmpty) return texto;
    return texto.split(' ').map((palavra) {
      if (palavra.isEmpty) return palavra;
      return palavra[0].toUpperCase() + palavra.substring(1).toLowerCase();
    }).join(' ');
  }

  Future<void> _anexarFoto() async {
    final picker = ImagePicker();
    final imagem = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 2048,
      maxHeight: 2048,
    );

    if (imagem != null) {
      setState(() => _fotoPath = imagem.path);
    }
  }

  void _removerFoto() {
    setState(() => _fotoPath = null);
  }

  void _adicionarHorario(String horario) {
    if (!_horarios.contains(horario)) {
      setState(() => _horarios.add(horario));
    }
  }

  void _removerHorario(String horario) {
    setState(() => _horarios.remove(horario));
  }

  Future<void> _escolherHorario() async {
    final horario = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Escolher Horário',
    );

    if (horario != null) {
      final horarioStr = '${horario.hour.toString().padLeft(2, '0')}:${horario.minute.toString().padLeft(2, '0')}';
      _adicionarHorario(horarioStr);
    }
  }

  void _gerarHorariosPorFrequencia() {
    _horarios.clear();

    switch (_intervaloHoras) {
      case 24:
        _horarios = ['08:00'];
        break;
      case 12:
        _horarios = ['08:00', '20:00'];
        break;
      case 8:
        _horarios = ['08:00', '14:00', '20:00'];
        break;
      case 6:
        _horarios = ['06:00', '12:00', '18:00', '22:00'];
        break;
      case 4:
        _horarios = ['08:00', '12:00', '16:00', '20:00'];
        break;
    }
  }

  void _onFrequenciaChanged(String? value) {
    if (value != null) {
      _frequenciaController.text = value;

      if (value.contains('1 vez')) {
        _intervaloHoras = 24;
      } else if (value.contains('2 vezes')) {
        _intervaloHoras = 12;
      } else if (value.contains('3 vezes')) {
        _intervaloHoras = 8;
      } else if (value.contains('4 vezes')) {
        _intervaloHoras = 6;
      } else if (value.contains('6 em 6')) {
        _intervaloHoras = 6;
      } else if (value.contains('8 em 8')) {
        _intervaloHoras = 8;
      } else if (value.contains('12 em 12')) {
        _intervaloHoras = 12;
      }

      _gerarHorariosPorFrequencia();
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    if (_horarios.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Adicione pelo menos um horário!'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    setState(() => _carregando = true);

    try {
      var medicamento = Medicamento(
        id: _isEditing ? widget.medicamento!.id : null,
        nome: _nomeController.text.trim(),
        dosagem: _dosagemController.text.trim(),
        frequencia: _frequenciaController.text.trim(),
        intervaloHoras: _intervaloHoras,
        fotoPath: _fotoPath,
        horarios: _horarios,
        ativo: true,
        instrucoesExtras: _instrucoesController.text.trim().isEmpty
            ? null
            : _instrucoesController.text.trim(),
      );

      if (_isEditing) {
        await _db.atualizarMedicamento(medicamento);
        await _alarmeService.cancelarAlarmesMedicamento(medicamento.id!);
      } else {
        final id = await _db.inserirMedicamento(medicamento);
        medicamento = medicamento.copyWith(id: id);
      }

      await _alarmeService.agendarAlarmesMedicamento(medicamento);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? '✓ Medicamento atualizado!' : '✓ Medicamento cadastrado!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    setState(() => _carregando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Editar Medicamento' : 'Cadastrar Medicamento',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        toolbarHeight: 72,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Secao: Entrada por Voz
              if (!_isEditing) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.mic, size: 28, color: Colors.green),
                          SizedBox(width: 12),
                          Text(
                            'Fale o nome do remedio',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Toque no microfone e diga o nome. O app busca automaticamente no banco de medicamentos.',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      BotaoGigante(
                        texto: _ouvindo ? 'Escutando... Toque para parar' : 'Ditar Nome do Remedio',
                        icone: _ouvindo ? Icons.stop : Icons.mic,
                        onPressed: _carregando ? null : _ouvirVoz,
                        cor: _ouvindo ? Colors.red.shade600 : Colors.green.shade700,
                      ),
                      if (!_voz.disponivel)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Voz indisponivel neste aparelho. Use a digitação.',
                            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Indicador da base de dados (sempre visível)
              if (!_isEditing) ...[
                Center(
                  child: Text(
                    '${_medDb.total} medicamentos disponiveis na consulta',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  ),
                ),
                const Divider(height: 32),
              ],

              // Nome do medicamento com autocomplete
              const Text('Nome do Medicamento', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Stack(
                children: [
                  TextFormField(
                    controller: _nomeController,
                    style: const TextStyle(fontSize: 22),
                    decoration: InputDecoration(
                      hintText: 'Ex: Losartana Potássica',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.medication, size: 28),
                      suffixIcon: !_isEditing
                          ? IconButton(
                              icon: const Icon(Icons.mic, size: 28),
                              onPressed: _carregando ? null : _ouvirVoz,
                              tooltip: 'Ditar por voz',
                              color: _ouvindo ? Colors.red : Colors.green,
                            )
                          : null,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
                  ),
                  // Autocomplete dropdown
                  if (_mostrarSugestoes && _sugestoes.isNotEmpty)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 60,
                      child: Material(
                        elevation: 6,
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: _sugestoes.length * 68.0,
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: _sugestoes.length,
                            itemBuilder: (ctx, i) {
                              final entry = _sugestoes[i];
                              return InkWell(
                                onTap: () => _selecionarSugestao(entry),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: Colors.grey.shade200),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.medication, size: 24, color: Colors.blue),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              entry.nome,
                                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                            ),
                                            Text(
                                              '${entry.dosagemSugerida} — ${entry.frequencia}',
                                              style: const TextStyle(fontSize: 15, color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          entry.categoria,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        padding: EdgeInsets.zero,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        backgroundColor: Colors.blue.shade100,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),

              // Dosagem
              const Text('Dosagem', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _dosagemController,
                style: const TextStyle(fontSize: 22),
                decoration: const InputDecoration(
                  hintText: 'Ex: 50mg, 1 comprimido',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.science, size: 28),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 24),

              // Frequência
              const Text('Frequência', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _opcoesFrequencia.contains(_frequenciaController.text)
                    ? _frequenciaController.text
                    : null,
                items: _opcoesFrequencia.map((f) {
                  return DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(fontSize: 20)));
                }).toList(),
                onChanged: _onFrequenciaChanged,
                decoration: const InputDecoration(
                  hintText: 'Selecione a frequência',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.repeat, size: 28),
                ),
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 24),

              // Intervalo de Segurança
              const Text('Intervalo de Segurança', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$_intervaloHoras horas entre doses',
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: Slider(
                        value: _intervaloHoras.toDouble(),
                        min: 4,
                        max: 24,
                        divisions: 5,
                        label: '$_intervaloHoras h',
                        onChanged: (v) {
                          setState(() {
                            _intervaloHoras = v.round();
                            _gerarHorariosPorFrequencia();
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Horários
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Horários', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: _escolherHorario,
                    icon: const Icon(Icons.add, size: 24),
                    label: const Text('Adicionar', style: TextStyle(fontSize: 18)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_horarios.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info, color: Colors.amber),
                      SizedBox(width: 12),
                      Text('Nenhum horário definido', style: TextStyle(fontSize: 18)),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _horarios.map((h) {
                    return Chip(
                      label: Text(h, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      backgroundColor: Colors.blue.shade100,
                      onDeleted: () => _removerHorario(h),
                      deleteIcon: const Icon(Icons.close, size: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 24),

              // Foto do medicamento (opcional — apenas anexo visual)
              const Text('Foto do Medicamento (opcional)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Tire uma foto da caixa do remedio para reconhecer visualmente.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              if (_fotoPath != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(_fotoPath!),
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 8),
                BotaoGigante(
                  texto: 'Remover Foto',
                  icone: Icons.delete,
                  onPressed: _removerFoto,
                  cor: Colors.grey.shade600,
                  altura: 48,
                ),
              ] else ...[
                BotaoGigante(
                  texto: 'Tirar Foto do Medicamento',
                  icone: Icons.camera_alt,
                  onPressed: _anexarFoto,
                  cor: Colors.grey.shade600,
                  altura: 56,
                ),
              ],
              const SizedBox(height: 24),

              // Instruções Extras
              const Text('Instruções Extras (opcional)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _instrucoesController,
                style: const TextStyle(fontSize: 20),
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Ex: Tomar antes do café, com água...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes, size: 28),
                ),
              ),
              const SizedBox(height: 32),

              // Botão Salvar
              BotaoGigante(
                texto: _isEditing ? 'ATUALIZAR MEDICAMENTO' : 'CADASTRAR MEDICAMENTO',
                icone: Icons.save,
                onPressed: _carregando ? null : _salvar,
                cor: Colors.green.shade700,
                carregando: _carregando,
              ),
              const SizedBox(height: 16),

              if (_isEditing)
                BotaoGigante(
                  texto: 'EXCLUIR MEDICAMENTO',
                  icone: Icons.delete_forever,
                  onPressed: () => _confirmarExclusao(),
                  cor: Colors.red.shade700,
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmarExclusao() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Medicamento', style: TextStyle(fontSize: 22)),
        content: const Text('Tem certeza que deseja excluir este medicamento?', style: TextStyle(fontSize: 18)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar', style: TextStyle(fontSize: 18)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _db.deletarMedicamento(widget.medicamento!.id!);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Medicamento excluído'),
                    backgroundColor: Colors.green,
                  ),
                );
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Excluir', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
