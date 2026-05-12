import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/medicamento.dart';
import '../models/log_administracao.dart';
import '../services/database_service.dart';
import '../services/escalonamento_service.dart';
import '../services/tts_service.dart';
import '../widgets/card_medicamento.dart';
import '../widgets/botao_gigante.dart';
import 'cadastro_medicamento_screen.dart';
import 'perfil_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _db = DatabaseService();
  final TtsService _tts = TtsService();
  List<Medicamento> _medicamentos = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarMedicamentos();
  }

  Future<void> _carregarMedicamentos() async {
    setState(() => _carregando = true);
    try {
      final medicamentos = await _db.listarMedicamentos(apenasAtivos: false);
      setState(() {
        _medicamentos = medicamentos;
        _carregando = false;
      });
    } catch (e) {
      setState(() => _carregando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao carregar medicamentos: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _confirmarDose(Medicamento medicamento) async {
    final escalonamento = Provider.of<EscalonamentoService>(context, listen: false);

    // Verifica trava de dose dupla
    final travado = await escalonamento.verificarTravaDose(medicamento);
    if (travado) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            backgroundColor: Colors.red.shade50,
            contentPadding: const EdgeInsets.all(32),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.dangerous, size: 80, color: Colors.red.shade600),
                const SizedBox(height: 16),
                const Text(
                  'ALERTA DE SEGURANÇA!',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.red),
                ),
                const SizedBox(height: 12),
                Text(
                  'Você já tomou ${medicamento.nome} há menos de ${medicamento.intervaloHoras}h!',
                  style: const TextStyle(fontSize: 20),
                  textAlign: TextAlign.center,
                ),
                if (medicamento.tempoRestanteParaProximaDose.inHours > 0 ||
                    medicamento.tempoRestanteParaProximaDose.inMinutes > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Próxima dose liberada em ${medicamento.tempoRestanteParaProximaDose.inHours}h ${medicamento.tempoRestanteParaProximaDose.inMinutes.remainder(60)}min',
                      style: const TextStyle(fontSize: 18, color: Colors.orange, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('ENTENDI', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    // Confirma a dose
    await _tts.falar('Confirmado! Tome ${medicamento.dosagem} de ${medicamento.nome}.');

    // Cria log e registra no banco
    await _db.inserirLog(LogAdministracao(
      medicamentoId: medicamento.id!,
      medicamentoNome: medicamento.nome,
      dosagem: medicamento.dosagem,
      dataHoraProgramada: DateTime.now(),
      dataHoraConfirmacao: DateTime.now(),
      status: StatusAdministracao.confirmado,
    ));
    await _db.registrarDoseTomada(medicamento.id!);

    // Se tem escalonamento em andamento para este medicamento, cancela
    escalonamento.cancelarMonitoramento();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ ${medicamento.nome} confirmado!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
      _carregarMedicamentos();
    }
  }

  int get _medicamentosPendentesHoje {
    return _medicamentos.where((m) => m.ativo && m.podeTomar).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text(
          'Tome Remédio',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 4,
        toolbarHeight: 72,
        actions: [
          IconButton(
            icon: const Icon(Icons.person, size: 32),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PerfilScreen()),
            ),
            tooltip: 'Perfil e Contato de Emergência',
          ),
        ],
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : _medicamentos.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _carregarMedicamentos,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 16, bottom: 100),
                    itemCount: _medicamentos.length,
                    itemBuilder: (context, index) {
                      final med = _medicamentos[index];
                      return CardMedicamento(
                        medicamento: med,
                        onConfirmar: () => _confirmarDose(med),
                        onEditar: () => _abrirCadastro(med),
                        onDetalhes: () => _abrirCadastro(med),
                      );
                    },
                  ),
                ),
      floatingActionButton: SizedBox(
        width: 72,
        height: 72,
        child: FloatingActionButton(
          onPressed: () => _abrirCadastro(null),
          backgroundColor: Colors.blue.shade800,
          foregroundColor: Colors.white,
          tooltip: 'Cadastrar Medicamento',
          child: const Icon(Icons.add, size: 40),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_medicamentos.length}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue),
                  ),
                  const Text('Medicamentos', style: TextStyle(fontSize: 16)),
                ],
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_medicamentosPendentesHoje',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                  const Text('Pendentes hoje', style: TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medication, size: 100, color: Colors.grey.shade300),
            const SizedBox(height: 24),
            const Text(
              'Nenhum medicamento cadastrado',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            const Text(
              'Cadastre seus medicamentos usando a receita ou manualmente',
              style: TextStyle(fontSize: 18, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            BotaoGigante(
              texto: 'Cadastrar Medicamento',
              icone: Icons.add_circle,
              onPressed: () => _abrirCadastro(null),
              cor: Colors.blue.shade700,
            ),
            const SizedBox(height: 16),
            BotaoGigante(
              texto: 'Cadastrar Contato de Emergência',
              icone: Icons.contact_emergency,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PerfilScreen()),
              ),
              cor: Colors.orange.shade700,
            ),
          ],
        ),
      ),
    );
  }

  void _abrirCadastro(Medicamento? medicamento) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CadastroMedicamentoScreen(medicamento: medicamento),
      ),
    );
    _carregarMedicamentos();
  }
}
