import 'package:flutter/material.dart';

class DialogoAlarme extends StatelessWidget {
  final String medicamentoNome;
  final String dosagem;
  final VoidCallback? onConfirmar;
  final VoidCallback? onIgnorar;

  const DialogoAlarme({
    super.key,
    required this.medicamentoNome,
    required this.dosagem,
    this.onConfirmar,
    this.onIgnorar,
  });

  static Future<void> mostrar(
    BuildContext context, {
    required String medicamentoNome,
    required String dosagem,
    required VoidCallback onConfirmar,
    required VoidCallback onIgnorar,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DialogoAlarme(
        medicamentoNome: medicamentoNome,
        dosagem: dosagem,
        onConfirmar: () {
          Navigator.of(ctx).pop();
          onConfirmar();
        },
        onIgnorar: () {
          Navigator.of(ctx).pop();
          onIgnorar();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.red.shade50,
        contentPadding: const EdgeInsets.all(32),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 80,
              color: Colors.red.shade600,
            ),
            const SizedBox(height: 20),
            const Text(
              'HORA DO REMÉDIO!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              medicamentoNome,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              dosagem,
              style: const TextStyle(
                fontSize: 24,
                color: Colors.blueGrey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '⚠️ Confirme que tomou o remédio para evitar alertas!',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.brown,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 64,
              child: ElevatedButton.icon(
                onPressed: onConfirmar,
                icon: const Icon(Icons.check_circle, size: 32),
                label: const Text(
                  'SIM, TOMEI!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: TextButton.icon(
                onPressed: onIgnorar,
                icon: const Icon(Icons.close, size: 24),
                label: const Text(
                  'Ignorar',
                  style: TextStyle(fontSize: 20),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
