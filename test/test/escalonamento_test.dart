import 'package:flutter_test/flutter_test.dart';
import 'package:tomeremedio/models/medicamento.dart';
import 'package:tomeremedio/models/contato_emergencia.dart';
import 'package:tomeremedio/models/log_administracao.dart';

void main() {
  group('Medicamento', () {
    test('podeTomar retorna true quando ultimaDose é null', () {
      final med = Medicamento(
        nome: 'Losartana',
        dosagem: '50mg',
        frequencia: '1 vez ao dia',
        intervaloHoras: 24,
      );
      expect(med.podeTomar, isTrue);
    });

    test('podeTomar retorna false quando dentro do intervalo de segurança', () {
      final med = Medicamento(
        nome: 'Losartana',
        dosagem: '50mg',
        frequencia: '1 vez ao dia',
        intervaloHoras: 24,
        ultimaDoseTimestamp: DateTime.now().subtract(const Duration(hours: 6)),
      );
      expect(med.podeTomar, isFalse);
    });

    test('podeTomar retorna true quando fora do intervalo de segurança', () {
      final med = Medicamento(
        nome: 'Losartana',
        dosagem: '50mg',
        frequencia: '1 vez ao dia',
        intervaloHoras: 24,
        ultimaDoseTimestamp: DateTime.now().subtract(const Duration(hours: 25)),
      );
      expect(med.podeTomar, isTrue);
    });

    test('tempoRestanteParaProximaDose calcula corretamente', () {
      final med = Medicamento(
        nome: 'Losartana',
        dosagem: '50mg',
        frequencia: '1 vez ao dia',
        intervaloHoras: 24,
        ultimaDoseTimestamp: DateTime.now().subtract(const Duration(hours: 6)),
      );
      final restante = med.tempoRestanteParaProximaDose;
      expect(restante.inHours, greaterThan(0));
      expect(restante.inHours, lessThanOrEqualTo(18));
    });

    test('toMap e fromMap preservam dados', () {
      final med = Medicamento(
        id: 1,
        nome: 'Losartana',
        dosagem: '50mg',
        frequencia: '1 vez ao dia',
        intervaloHoras: 24,
        horarios: ['08:00'],
        ultimaDoseTimestamp: DateTime(2024, 1, 1, 10, 0),
        ativo: true,
        instrucoesExtras: 'Tomar em jejum',
      );
      final map = med.toMap();
      final restored = Medicamento.fromMap(map);
      expect(restored.id, med.id);
      expect(restored.nome, med.nome);
      expect(restored.dosagem, med.dosagem);
      expect(restored.frequencia, med.frequencia);
      expect(restored.horarios, med.horarios);
      expect(restored.ativo, med.ativo);
    });
  });

  group('ContatoEmergencia', () {
    test('toMap e fromMap preservam dados', () {
      final contato = ContatoEmergencia(
        id: 1,
        nome: 'Maria',
        telefone: '11999999999',
        parentesco: 'Filha',
        notificarTts: true,
        notificarLigacao: true,
      );
      final map = contato.toMap();
      final restored = ContatoEmergencia.fromMap(map);
      expect(restored.nome, contato.nome);
      expect(restored.telefone, contato.telefone);
      expect(restored.parentesco, contato.parentesco);
    });
  });

  group('LogAdministracao', () {
    test('status label retorna texto correto', () {
      expect(StatusAdministracao.pendente.label, 'Pendente');
      expect(StatusAdministracao.confirmado.label, 'Confirmado');
      expect(StatusAdministracao.escalonadoTts.label, 'Avisado por voz');
      expect(StatusAdministracao.escalonadoChamada.label, 'Contato de emergência acionado');
    });

    test('foiConfirmado retorna true para status confirmado', () {
      final log = LogAdministracao(
        medicamentoId: 1,
        medicamentoNome: 'Losartana',
        dosagem: '50mg',
        dataHoraProgramada: DateTime.now(),
        status: StatusAdministracao.confirmado,
      );
      expect(log.foiConfirmado, isTrue);
    });

    test('foiEscalonado retorna true para status escalonado', () {
      final log = LogAdministracao(
        medicamentoId: 1,
        medicamentoNome: 'Losartana',
        dosagem: '50mg',
        dataHoraProgramada: DateTime.now(),
        status: StatusAdministracao.escalonadoChamada,
      );
      expect(log.foiEscalonado, isTrue);
    });

    test('toMap e fromMap preservam dados', () {
      final log = LogAdministracao(
        id: 1,
        medicamentoId: 1,
        medicamentoNome: 'Losartana',
        dosagem: '50mg',
        dataHoraProgramada: DateTime(2024, 1, 1, 8, 0),
        dataHoraConfirmacao: DateTime(2024, 1, 1, 8, 5),
        status: StatusAdministracao.confirmado,
        minutosParaEscalonamento: 5,
        observacao: 'Teste',
      );
      final map = log.toMap();
      final restored = LogAdministracao.fromMap(map);
      expect(restored.medicamentoId, log.medicamentoId);
      expect(restored.status, log.status);
      expect(restored.minutosParaEscalonamento, log.minutosParaEscalonamento);
    });
  });

  group('Escalonamento', () {
    test('StatusAdministracao tem todos os valores', () {
      expect(StatusAdministracao.values.length, 5);
      expect(StatusAdministracao.values, contains(StatusAdministracao.pendente));
      expect(StatusAdministracao.values, contains(StatusAdministracao.confirmado));
      expect(StatusAdministracao.values, contains(StatusAdministracao.escalonadoTts));
      expect(StatusAdministracao.values, contains(StatusAdministracao.escalonadoChamada));
      expect(StatusAdministracao.values, contains(StatusAdministracao.ignorado));
    });
  });
}
