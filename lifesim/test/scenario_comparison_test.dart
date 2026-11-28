import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifesim/features/simulation/domain/scenario_comparison.dart';
import 'package:lifesim/features/simulation/domain/simulation_engine.dart';
import 'package:lifesim/features/simulation/domain/simulation_variable.dart';
import 'package:lifesim/features/simulation/presentation/widgets/scenario_comparison_chart.dart';

ScenarioInput _scenario(String id, String name, double ingreso, double gasto) {
  return ScenarioInput(
    id: id,
    name: name,
    variables: [
      SimulationVariable(
        id: 'i',
        name: 'Ingreso',
        minValue: 10000,
        maxValue: 15000,
        value: ingreso,
      ),
      SimulationVariable(
        id: 'g',
        name: 'Gastos',
        minValue: 6000,
        maxValue: 9000,
        value: gasto,
        sign: -1,
      ),
    ],
  );
}

void main() {
  const comparator = ScenarioComparator();

  final a = _scenario('A', 'Conservador', 12000, 7000); // base 5,000
  final b = _scenario('B', 'Optimista', 14000, 6500); // base 7,500

  group('ScenarioComparator', () {
    test('devuelve un resultado por cada escenario', () {
      final comparison = comparator.compare(scenarios: [a, b], seed: 1);

      expect(comparison.outcomes.length, 2);
      expect(comparison.outcomes.first.name, 'Conservador');
      expect(comparison.outcomes.last.name, 'Optimista');
    });

    test('calcula el valor base de cada escenario', () {
      final comparison = comparator.compare(scenarios: [a, b], seed: 1);

      expect(comparison.outcomes[0].result.baseValue, 5000);
      expect(comparison.outcomes[1].result.baseValue, 7500);
    });

    test('calcula las diferencias frente a la referencia', () {
      final comparison = comparator.compare(
        scenarios: [a, b],
        iterations: 10000,
        seed: 1,
      );

      final diffs = comparison.differencesFrom('A');

      expect(diffs.length, 1);
      expect(diffs.first.scenario.scenarioId, 'B');
      expect(diffs.first.baseDifference, 2500);
      // promedio teórico: B = 5,833.33 y A = 5,000 -> diferencia = 833.33
      expect(diffs.first.meanDifference, closeTo(833, 150));
      expect(diffs.first.meanPercent, closeTo(16.7, 3.5));
    });

    test('si la referencia cambia, la diferencia cambia de signo', () {
      final comparison = comparator.compare(
        scenarios: [a, b],
        iterations: 5000,
        seed: 1,
      );

      expect(comparison.differencesFrom('A').first.meanDifference, isPositive);
      expect(comparison.differencesFrom('B').first.meanDifference, isNegative);
    });

    test('con una referencia desconocida usa el primer escenario', () {
      final comparison = comparator.compare(scenarios: [a, b], seed: 1);
      final diffs = comparison.differencesFrom('zzz');

      expect(diffs.length, 1);
      expect(diffs.first.scenario.scenarioId, 'B');
    });

    test('identifica el escenario con mayor y menor promedio', () {
      final comparison = comparator.compare(
        scenarios: [a, b],
        iterations: 5000,
        seed: 1,
      );

      expect(comparison.highestMean.scenarioId, 'B');
      expect(comparison.lowestMean.scenarioId, 'A');
    });

    test('con la misma semilla produce el mismo resultado', () {
      final one = comparator.compare(scenarios: [a, b], seed: 42);
      final two = comparator.compare(scenarios: [a, b], seed: 42);

      expect(
        one.outcomes.map((o) => o.result.toMap()).toList(),
        two.outcomes.map((o) => o.result.toMap()).toList(),
      );
    });

    test('rechaza comparar menos de dos escenarios', () {
      expect(
        () => comparator.compare(scenarios: [a]),
        throwsA(isA<SimulationException>()),
      );
    });
  });

  group('ScenarioComparisonChart', () {
    testWidgets('muestra cada escenario y el rango común', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: ScenarioComparisonChart(
                format: (v) => v.toStringAsFixed(0),
                series: const [
                  ComparisonSeries(
                    name: 'Conservador',
                    min: 100,
                    max: 400,
                    p10: 150,
                    p90: 350,
                    mean: 250,
                    color: Colors.indigo,
                  ),
                  ComparisonSeries(
                    name: 'Optimista',
                    min: 200,
                    max: 900,
                    p10: 300,
                    p90: 800,
                    mean: 550,
                    color: Colors.teal,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Conservador'), findsOneWidget);
      expect(find.text('Optimista'), findsOneWidget);
      expect(find.text('Promedio: 250'), findsOneWidget);
      expect(find.text('Promedio: 550'), findsOneWidget);
      // eje común: mínimo de todos y máximo de todos
      expect(find.text('100'), findsOneWidget);
      expect(find.text('900'), findsOneWidget);
    });
  });
}