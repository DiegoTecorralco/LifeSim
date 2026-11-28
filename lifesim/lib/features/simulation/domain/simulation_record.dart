import 'dart:convert';

import 'simulation_result.dart';

/// Una simulación guardada, con la decisión y el escenario a los que
/// pertenece. Es el elemento del historial.
class SimulationRecord {
  final String id;
  final String scenarioId;
  final String scenarioName;
  final String decisionId;
  final String decisionTitle;
  final int iterations;
  final DateTime createdAt;
  final SimulationResult result;

  /// Variables (con sus valores y si suman o restan) usadas en la
  /// simulación. Puede estar vacío en simulaciones guardadas antes.
  final List<Map<String, dynamic>> inputs;

  const SimulationRecord({
    required this.id,
    required this.scenarioId,
    required this.scenarioName,
    required this.decisionId,
    required this.decisionTitle,
    required this.iterations,
    required this.createdAt,
    required this.result,
    required this.inputs,
  });

  /// Arma el registro con las filas de las tablas `simulations`,
  /// `scenarios` y `decisions`.
  ///
  /// Lanza una excepción si el resultado guardado no tiene el formato
  /// esperado.
  factory SimulationRecord.fromRows({
    required Map<String, dynamic> simulation,
    Map<String, dynamic>? scenario,
    Map<String, dynamic>? decision,
  }) {
    Object? raw = simulation['result'];
    if (raw is String) raw = jsonDecode(raw);

    if (raw is! Map) {
      throw const FormatException(
        'El resultado guardado no tiene el formato esperado.',
      );
    }

    final resultMap = Map<String, dynamic>.from(raw);
    final result = SimulationResult.fromMap(resultMap);

    final rawInputs = resultMap['inputs'];

    return SimulationRecord(
      id: simulation['id'].toString(),
      scenarioId: simulation['scenario_id'].toString(),
      scenarioName: scenario?['name']?.toString() ?? 'Escenario eliminado',
      decisionId: scenario?['decision_id']?.toString() ?? '',
      decisionTitle: decision?['title']?.toString() ?? 'Decisión eliminada',
      iterations: simulation['iterations'] is num
          ? (simulation['iterations'] as num).toInt()
          : result.iterations,
      createdAt: DateTime.tryParse('${simulation['created_at']}')?.toLocal() ??
          DateTime.now(),
      result: result,
      inputs: [
        if (rawInputs is List)
          for (final item in rawInputs)
            if (item is Map) Map<String, dynamic>.from(item),
      ],
    );
  }
}