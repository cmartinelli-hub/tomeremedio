import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/contato_emergencia.dart';
import '../services/database_service.dart';
import '../widgets/botao_gigante.dart';

class ContatoEmergenciaScreen extends StatefulWidget {
  final ContatoEmergencia? contato;

  const ContatoEmergenciaScreen({super.key, this.contato});

  @override
  State<ContatoEmergenciaScreen> createState() => _ContatoEmergenciaScreenState();
}

class _ContatoEmergenciaScreenState extends State<ContatoEmergenciaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _parentescoController = TextEditingController();
  final _db = DatabaseService();
  bool _carregando = false;
  bool _notificarTts = true;
  bool _notificarLigacao = true;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.contato != null) {
      _isEditing = true;
      _nomeController.text = widget.contato!.nome;
      _telefoneController.text = widget.contato!.telefone;
      _parentescoController.text = widget.contato!.parentesco;
      _notificarTts = widget.contato!.notificarTts;
      _notificarLigacao = widget.contato!.notificarLigacao;
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _parentescoController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _carregando = true);

    try {
      final contato = ContatoEmergencia(
        id: _isEditing ? widget.contato!.id : null,
        nome: _nomeController.text.trim(),
        telefone: _telefoneController.text.trim(),
        parentesco: _parentescoController.text.trim(),
        notificarTts: _notificarTts,
        notificarLigacao: _notificarLigacao,
      );

      if (_isEditing) {
        await _db.atualizarContato(contato);
      } else {
        await _db.inserirContato(contato);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? '✓ Contato atualizado!' : '✓ Contato cadastrado!'),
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

  Future<void> _ligarParaContato(ContatoEmergencia contato) async {
    final tel = 'tel:${contato.telefone}';
    final uri = Uri.parse(tel);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível iniciar a chamada'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _testarEscalonamento() async {
    if (widget.contato == null) return;

    await _ligarParaContato(widget.contato!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Editar Contato' : 'Cadastrar Contato de Emergência',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.red.shade700,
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
              // Aviso de segurança
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber, color: Colors.red, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Este contato será acionado automaticamente se você não confirmar '
                        'a ingestão do medicamento em até 10 minutos.',
                        style: TextStyle(fontSize: 16, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Nome
              const Text('Nome Completo', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nomeController,
                style: const TextStyle(fontSize: 22),
                decoration: const InputDecoration(
                  hintText: 'Ex: Maria da Silva',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person, size: 28),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 24),

              // Telefone
              const Text('Telefone', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _telefoneController,
                style: const TextStyle(fontSize: 22),
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: '(XX) XXXXX-XXXX',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone, size: 28),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Campo obrigatório';
                  final digits = v.replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 10) return 'Telefone inválido';
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Parentesco
              const Text('Parentesco (opcional)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _parentescoController,
                style: const TextStyle(fontSize: 22),
                decoration: const InputDecoration(
                  hintText: 'Ex: Filho, Cuidador, Cônjuge',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.people, size: 28),
                ),
              ),
              const SizedBox(height: 24),

              // Opções de notificação
              const Text('Notificações', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Alerta por Voz (TTS)', style: TextStyle(fontSize: 18)),
                      subtitle: const Text('Recebe alerta falado após 5 min', style: TextStyle(fontSize: 14)),
                      value: _notificarTts,
                      onChanged: (v) => setState(() => _notificarTts = v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Ligação de Emergência', style: TextStyle(fontSize: 18)),
                      subtitle: const Text('Recebe chamada após 10 min', style: TextStyle(fontSize: 14)),
                      value: _notificarLigacao,
                      onChanged: (v) => setState(() => _notificarLigacao = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Botão Salvar
              BotaoGigante(
                texto: 'SALVAR CONTATO',
                icone: Icons.save,
                onPressed: _carregando ? null : _salvar,
                cor: Colors.green.shade700,
                carregando: _carregando,
              ),

              if (_isEditing) ...[
                const SizedBox(height: 16),
                BotaoGigante(
                  texto: 'Testar Ligação de Emergência',
                  icone: Icons.phone,
                  onPressed: _testarEscalonamento,
                  cor: Colors.red.shade600,
                ),
                const SizedBox(height: 16),
                BotaoGigante(
                  texto: 'EXCLUIR CONTATO',
                  icone: Icons.delete_forever,
                  onPressed: () => _confirmarExclusao(),
                  cor: Colors.grey.shade700,
                ),
              ],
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
        title: const Text('Excluir Contato', style: TextStyle(fontSize: 22)),
        content: const Text(
          'Tem certeza? Sem um contato de emergência, '
          'o escalonamento de cuidado não funcionará.',
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar', style: TextStyle(fontSize: 18)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _db.deletarContato(widget.contato!.id!);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Contato excluído'),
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
