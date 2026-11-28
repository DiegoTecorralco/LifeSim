import 'simulation_engine.dart';
import 'simulation_result.dart';
import 'simulation_variable.dart';

/// Escenario listo para simular: sus variables con los valores asignados.
class ScenarioInput {
  final String id;
  final String name;
  final List<SimulationVariable> variables;

  const ScenarioInput({
    required this.id,
    required this.name,
    required this.variables,
  });
}

/// Resultado de simular un escenario.
class ScenarioOutcome {
  final String scenarioId;
  final String name;
  final SimulationResult result;

  const ScenarioOutcome({
    required this.scenarioId,
    required this.name,
    required this.result,
  });
}

/// Diferencia de un escenario frente al escenario de referencia.
class ScenarioDifference {
  final ScenarioOutcome scenario;

  /// promedio del escenario - promedio de la referencia
  final double meanDifference;

  /// Diferencia en porcentaje respecto a la referencia
  /// (null si el promedio de la referencia es 0).
  final double? meanPercent;

  /// valor base del escenario - valor base de la referencia
  final double baseDifference;

  const ScenarioDifference({
    required this.scenario,
    required this.meanDifference,
    required this.meanPercent,
    required this.baseDifference,
  });
}

/// Resultados de varios escenarios, listos para compararse.
class ScenarioComparison {
  final List<ScenarioOutcome> outcomes;

  const ScenarioComparison(this.outcomes);

  /// Escenario con el promedio más alto.
  ScenarioOutcome get highestMean => outcomes.reduce(
        (a, b) => b.result.total.mean > a.result.total.mean ? b : a,
      );

  /// Escenario con el promedio más bajo.
  ScenarioOutcome get lowestMean => outcomes.reduce(
        (a, b) => b.result.total.mean < a.result.total.mean ? b : a,
      );

  /// Escenario de referencia; si el id no existe, el primero.
  ScenarioOutcome reference(String referenceId) {
    return outcomes.firstWhere(
      (o) => o.scenarioId == referenceId,
      orElse: () => outcomes.first,
    );
  }

  /// Diferencias de todos los demás escenarios frente a la referencia.
  List<ScenarioDifference> differencesFrom(String referenceId) {
    final ref = reference(referenceId);
    final refMean = ref.result.total.mean;

    return [
      for (final o in outcomes)
        if (o.scenarioId != ref.scenarioId)
          ScenarioDifference(
            scenario: o,
            meanDifference: o.result.total.mean - refMean,
            meanPercent: refMean == 0
                ? null
                : (o.result.total.mean - refMean) / refMean.abs() * 100,
            baseDifference: o.result.baseValue - ref.result.baseValue,
          ),
    ];
  }
}

/// Simula varios escenarios con las mismas condiciones y los compara.
///
/// Todos los escenarios usan la misma semilla aleatoria, así las
/// diferencias vienen de los valores del escenario y no del azar.
class ScenarioComparator {
  final SimulationEngine engine;

  const ScenarioComparator([this.engine = const SimulationEngine()]);

  ScenarioComparison compare({
    required List<ScenarioInput> scenarios,
    int iterations = 1000,
    int? seed,
  }) {
    if (scenarios.length < 2) {
      throw const SimulationException(
        'Selecciona al menos dos escenarios para compararlos.',
      );
    }

    final usedSeed = seed ?? DateTime.now().microsecondsSinceEpoch % 1000000;

    return ScenarioComparison([
      for (final scenario in scenarios)
        ScenarioOutcome(
          scenarioId: scenario.id,
          name: scenario.name,
          result: engine.run(
            variables: scenario.variables,
            iterations: iterations,
            seed: usedSeed,
          ),
        ),
    ]);
  }
}