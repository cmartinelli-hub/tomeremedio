import 'dart:io';
import 'package:flutter/material.dart';
import '../models/medicamento.dart';

class CardMedicamento extends StatelessWidget {
  final Medicamento medicamento;
  final VoidCallback? onConfirmar;
  final VoidCallback? onEditar;
  final VoidCallback? onDetalhes;

  const CardMedicamento({
    super.key,
    required this.medicamento,
    this.onConfirmar,
    this.onEditar,
    this.onDetalhes,
  });

  @override
  Widget build(BuildContext context) {
    final podeTomar = medicamento.podeTomar;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: podeTomar ? Colors.green.shade300 : Colors.orange.shade300,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onDetalhes,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      medicamento.nome,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: medicamento.ativo ? Colors.green : Colors.grey,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      medicamento.ativo ? 'Ativo' : 'Inativo',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.medication, size: 28, color: Colors.blueGrey),
                  const SizedBox(width: 8),
                  Text(
                    medicamento.dosagem,
                    style: const TextStyle(
                      fontSize: 20,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 28, color: Colors.blueGrey),
                  const SizedBox(width: 8),
                  Text(
                    medicamento.frequencia,
                    style: const TextStyle(
                      fontSize: 20,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
              if (medicamento.horarios.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: medicamento.horarios.map((h) {
                    return Chip(
                      label: Text(
                        h,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      backgroundColor: Colors.blue.shade100,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    );
                  }).toList(),
                ),
              ],
              if (medicamento.fotoPath != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(medicamento.fotoPath!),
                    height: 100,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              if (!podeTomar) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_off, color: Colors.orange, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Próxima dose em ${medicamento.tempoRestanteParaProximaDose.inHours}h ${medicamento.tempoRestanteParaProximaDose.inMinutes.remainder(60)}min',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onEditar != null)
                    TextButton.icon(
                      onPressed: onEditar,
                      icon: const Icon(Icons.edit, size: 24),
                      label: const Text('Editar', style: TextStyle(fontSize: 18)),
                    ),
                  const SizedBox(width: 8),
                  if (onConfirmar != null && podeTomar)
                    SizedBox(
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: onConfirmar,
                        icon: const Icon(Icons.check_circle, size: 28),
                        label: const Text('Tomar Agora', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
