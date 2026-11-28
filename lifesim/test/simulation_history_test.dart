import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifesim/features/simulation/domain/simulation_engine.dart';
import 'package:lifesim/features/simulation/domain/simulation_record.dart';
import 'package:lifesim/features/simulation/domain/simulation_result.dart';
import 'package:lifesim/features/simulation/domain/simulation_variable.dart';

void main() {
  const variables = [
    SimulationVariable(
      id: 'i',
      name: 'Ingreso',
      unit: 'MXN',
      minValue: 10000,
      maxValue: 15000,
      value: 12000,
    ),
    SimulationVariable(
      id: 'g',
      name: 'Gastos',
      unit: 'MXN',
      minValue: 6000,
      maxValue: 9000,
      value: 7000,
      sign: -1,
    ),
  ];

  final original = const SimulationEngine().run(
    variables: variables,
    iterations: 1000,
    seed: 7,
  );

  /// Lo que se guarda en la columna `result`.
  Map<String, dynamic> savedPayload() => {
        ...original.toMap(),
        'inputs': [for (final v in variables) v.toMap()],
      };

  Map<String, dynamic> simulationRow({Object? result}) => {
        'id': 'sim-1',
        'scenario_id': 'sc-1',
        'iterations': 1000,
        'result': result ?? savedPayload(),
        'created_at': '2026-11-25T21:30:00+00:00',
      };

  group('SimulationResult.fromMap', () {
    test('reconstruye el resultado que se guardó', () {
      final restored = SimulationResult.fromMap(original.toMap());

      expect(restored.toMap(), original.toMap());
    });

    test('funciona después de pasar por JSON, como en la base de datos', () {
      final json = jsonDecode(jsonEncode(original.toMap()));
      final restored = SimulationResult.fromMap(
        Map<String, dynamic>.from(json as Map),
      );

      expect(restored.total.mean, original.total.mean);
      expect(restored.baseValue, 5000);
      expect(restored.histogram.length, original.histogram.length);
      expect(restored.variables.first.name, 'Ingreso');
    });
  });

  group('SimulationRecord.fromRows', () {
    test('identifica la decisión, el escenario y la fecha', () {
      final record = SimulationRecord.fromRows(
        simulation: simulationRow(),
        scenario: {'id': 'sc-1', 'name': 'Esperado', 'decision_id': 'd-1'},
        decision: {'id': 'd-1', 'title': 'Terminar la carrera'},
      );

      expect(record.decisionTitle, 'Terminar la carrera');
      expect(record.scenarioName, 'Esperado');
      expect(record.iterations, 1000);
      expect(record.createdAt.toUtc().year, 2026);
      expect(record.createdAt.toUtc().month, 11);
      expect(record.createdAt.toUtc().day, 25);
    });

    test('permite consultar el resultado guardado', () {
      final record = SimulationRecord.fromRows(
        simulation: simulationRow(),
        scenario: {'id': 'sc-1', 'name': 'Esperado', 'decision_id': 'd-1'},
        decision: {'id': 'd-1', 'title': 'Terminar la carrera'},
      );

      expect(record.result.baseValue, 5000);
      expect(record.result.total.mean, original.total.mean);
      expect(record.inputs.length, 2);
      expect(record.inputs.last['sign'], -1);
    });

    test('acepta el resultado guardado como texto JSON', () {
      final record = SimulationRecord.fromRows(
        simulation: simulationRow(result: jsonEncode(savedPayload())),
        scenario: {'id': 'sc-1', 'name': 'Esperado', 'decision_id': 'd-1'},
        decision: {'id': 'd-1', 'title': 'Terminar la carrera'},
      );

      expect(record.result.total.mean, original.total.mean);
    });

    test('si se eliminó el escenario o la decisión, lo indica', () {
      final record = SimulationRecord.fromRows(simulation: simulationRow());

      expect(record.scenarioName, 'Escenario eliminado');
      expect(record.decisionTitle, 'Decisión eliminada');
    });

    test('rechaza un resultado con formato antiguo (un solo número)', () {
      expect(
        () => SimulationRecord.fromRows(simulation: simulationRow(result: 5000)),
        throwsA(anything),
      );
    });

    test('una simulación sin variables guardadas no falla', () {
      final record = SimulationRecord.fromRows(
        simulation: simulationRow(result: original.toMap()),
      );

      expect(record.inputs, isEmpty);
    });
  });
}