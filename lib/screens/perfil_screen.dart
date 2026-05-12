import 'package:flutter/material.dart';
import '../models/contato_emergencia.dart';
import '../services/database_service.dart';
import '../services/volume_service.dart';
import '../widgets/botao_gigante.dart';
import 'contato_emergencia_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final DatabaseService _db = DatabaseService();
  final VolumeService _volumeService = VolumeService();
  ContatoEmergencia? _contato;
  bool _carregando = true;
  bool _volumeAlarmeAtivo = false;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    setState(() => _carregando = true);
    try {
      final contatos = await _db.listarContatos();
      final volumeStatus = await _volumeService.verificarVolumeAlarme();
      setState(() {
        _contato = contatos.isNotEmpty ? contatos.first : null;
        _volumeAlarmeAtivo = volumeStatus;
        _carregando = false;
      });
    } catch (e) {
      setState(() => _carregando = false);
    }
  }

  Future<void> _ativarVolumeAlarme() async {
    final ativo = await _volumeService.forcarVolumeAlarme();
    setState(() => _volumeAlarmeAtivo = ativo);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ativo
              ? '✓ Volume de alarme ativado! Alarmes ignorarão o modo silencioso.'
              : 'Não foi possível ativar o volume de alarme.'),
          backgroundColor: ativo ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Perfil', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        toolbarHeight: 72,
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Seção: Contato de Emergência
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.contact_emergency, size: 32, color: Colors.red),
                              SizedBox(width: 12),
                              Text(
                                'Contato de Emergência',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_contato != null) ...[
                            _buildContatoInfo(),
                            const SizedBox(height: 16),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.orange.shade200),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.warning, color: Colors.orange, size: 28),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Nenhum contato de emergência cadastrado. '
                                      'É essencial cadastrar para o sistema de escalonamento!',
                                      style: TextStyle(fontSize: 16, color: Colors.orange),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          BotaoGigante(
                            texto: _contato != null ? 'Editar Contato de Emergência' : 'Cadastrar Contato de Emergência',
                            icone: Icons.contact_emergency,
                            onPressed: () => _abrirContatoEmergencia(),
                            cor: Colors.red.shade700,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Seção: Volume de Alarme
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.volume_up, size: 32, color: Colors.blue),
                              SizedBox(width: 12),
                              Text(
                                'Volume de Alarme',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'No Android, o volume de alarme ignora o modo silencioso '
                            'e o "Não Perturbe". Ideal para idosos que mantêm o celular '
                            'no silencioso.',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Icon(
                                _volumeAlarmeAtivo ? Icons.check_circle : Icons.cancel,
                                color: _volumeAlarmeAtivo ? Colors.green : Colors.grey,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _volumeAlarmeAtivo ? 'Volume de alarme ATIVO' : 'Volume de alarme INATIVO',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _volumeAlarmeAtivo ? Colors.green : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          BotaoGigante(
                            texto: 'Ativar Volume de Alarme',
                            icone: Icons.volume_up,
                            onPressed: _volumeAlarmeAtivo ? null : _ativarVolumeAlarme,
                            cor: Colors.blue.shade700,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Seção: Informações do App
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.info, size: 32, color: Colors.blueGrey),
                              SizedBox(width: 12),
                              Text(
                                'Sobre',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildInfoRow('Versão', '1.0.0'),
                          _buildInfoRow('Licença', 'GPLv3'),
                          _buildInfoRow('Propósito', 'Segurança na administração de medicamentos para idosos'),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Como funciona o Escalonamento de Cuidado:',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
                                ),
                                SizedBox(height: 8),
                                Text('• Alarme toca na hora do remédio', style: TextStyle(fontSize: 16)),
                                Text('• 5 min sem confirmação → Alerta por voz', style: TextStyle(fontSize: 16)),
                                Text('• 10 min sem confirmação → Chamada para emergência', style: TextStyle(fontSize: 16)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildContatoInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _contato!.nome,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.phone, size: 24),
              const SizedBox(width: 8),
              Text(
                _contato!.telefone,
                style: const TextStyle(fontSize: 20),
              ),
            ],
          ),
          if (_contato!.parentesco.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.people, size: 24),
                const SizedBox(width: 8),
                Text(
                  _contato!.parentesco,
                  style: const TextStyle(fontSize: 20),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  void _abrirContatoEmergencia() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContatoEmergenciaScreen(contato: _contato),
      ),
    );
    _carregarDados();
  }
}
