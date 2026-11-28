import 'package:flutter/material.dart';

import '../../data/simulation_repository.dart';
import '../../domain/scenario_comparison.dart';
import '../../domain/simulation_engine.dart';
import '../../domain/simulation_result.dart';
import '../../domain/simulation_variable.dart';
import '../utils/number_format.dart';
import '../widgets/scenario_comparison_chart.dart';

class _Metric {
  final String label;
  final double Function(SimulationResult result) value;

  const _Metric(this.label, this.value);
}

class ScenarioComparisonPage extends StatefulWidget {
  final Map<String, dynamic> decision;

  const ScenarioComparisonPage({super.key, required this.decision});

  @override
  State<ScenarioComparisonPage> createState() => _ScenarioComparisonPageState();
}

class _ScenarioComparisonPageState extends State<ScenarioComparisonPage> {
  static const _palette = [
    Colors.indigo,
    Colors.teal,
    Colors.orange,
    Colors.purple,
    Colors.pink,
    Colors.brown,
  ];

  final _repository = SimulationRepository();
  final _comparator = const ScenarioComparator();

  List<Map<String, dynamic>> _scenarios = [];
  final Map<String, ScenarioData> _data = {};
  final Set<String> _selectedIds = {};

  /// variable_id -> 1 (suma) o -1 (resta)
  final Map<String, double> _signs = {};
  int _iterations = 1000;

  bool _loading = true;
  bool _running = false;
  String? _error;
  ScenarioComparison? _comparison;
  String? _referenceId;
  DateTime? _finishedAt;

  @override
  void initState() {
    super.initState();
    _init();
  }

  String _id(Map<String, dynamic> scenario) => scenario['id'].toString();

  /// Las variables son de la decisión, así que son las mismas en todos
  /// los escenarios.
  List<Map<String, dynamic>> get _variables {
    for (final data in _data.values) {
      return data.variables;
    }
    return [];
  }

  // CARGAR ESCENARIOS Y SUS VALORES
  Future<void> _init() async {
    try {
      final decisionId = widget.decision['id'];
      final scenarios = await _repository.loadScenarios(decisionId);

      final loaded = await Future.wait([
        for (final scenario in scenarios)
          _repository.loadScenarioData(
            decisionId: decisionId,
            scenarioId: scenario['id'],
          ),
      ]);

      if (!mounted) return;

      setState(() {
        _scenarios = scenarios;
        for (var i = 0; i < scenarios.length; i++) {
          final id = _id(scenarios[i]);
          _data[id] = loaded[i];
          if (loaded[i].isReady) _selectedIds.add(id);
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los escenarios: $error';
        _loading = false;
      });
    }
  }

  // COMPARAR
  Future<void> _compare() async {
    if (_selectedIds.length < 2 || _running) return;

    setState(() {
      _running = true;
      _comparison = null;
      _error = null;
    });

    // Pequeña pausa para que se vea el indicador de progreso.
    await Future<void>.delayed(const Duration(milliseconds: 300));

    try {
      final inputs = <ScenarioInput>[];

      for (final scenario in _scenarios) {
        final id = _id(scenario);
        if (!_selectedIds.contains(id)) continue;

        final data = _data[id]!;

        inputs.add(
          ScenarioInput(
            id: id,
            name: scenario['name']?.toString() ?? 'Sin nombre',
            variables: [
              for (final variable in data.variables)
                SimulationVariable.fromMap(
                  variable,
                  value: data.values[variable['id'].toString()],
                  sign: _signs[variable['id'].toString()] ?? 1,
                ),
            ],
          ),
        );
      }

      final comparison = _comparator.compare(
        scenarios: inputs,
        iterations: _iterations,
      );

      if (!mounted) return;

      setState(() {
        _comparison = comparison;
        _referenceId = comparison.outcomes.first.scenarioId;
        _finishedAt = DateTime.now();
        _running = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comparación completada.'),
          backgroundColor: Colors.green,
        ),
      );
    } on SimulationException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _running = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo comparar: $error';
        _running = false;
      });
    }
  }

  String _signed(double value) =>
      '${value > 0 ? '+' : ''}${formatNumber(value)}';

  String _formatTime(DateTime time) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final decisionTitle = widget.decision['title']?.toString() ?? 'Decisión';

    return Scaffold(
      appBar: AppBar(title: const Text('Comparar escenarios')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                decisionTitle,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Selecciona dos o más escenarios para ver en qué se '
                'diferencian sus resultados.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ..._buildContent(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent() {
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (_scenarios.length < 2) {
      return [
        if (_error != null) _banner(_error!, Icons.error_outline, Colors.red),
        const Padding(
          padding: EdgeInsets.all(30),
          child: Column(
            children: [
              Icon(Icons.compare_arrows, size: 55, color: Colors.grey),
              SizedBox(height: 12),
              Text(
                'Necesitas al menos dos escenarios',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                'Crea más escenarios en esta decisión para poder compararlos.',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ];
    }

    return [
      // 1. ESCENARIOS
      const Text(
        '1. Escenarios a comparar',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      const Text(
        'Solo se pueden comparar los escenarios que ya tienen valores '
        'configurados.',
        style: TextStyle(color: Colors.grey),
      ),
      for (final scenario in _scenarios) _scenarioTile(scenario),

      // 2. VARIABLES
      if (_variables.isNotEmpty) ...[
        const SizedBox(height: 24),
        const Text(
          '2. Variables',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Indica si cada variable suma o resta al resultado. Se aplica '
          'igual a todos los escenarios.',
          style: TextStyle(color: Colors.grey),
        ),
        for (final variable in _variables) _variableTile(variable),
      ],

      // 3. COMPARAR
      const SizedBox(height: 24),
      const Text(
        '3. Comparar',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Número de simulaciones:'),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1000, label: Text('1,000')),
              ButtonSegment(value: 5000, label: Text('5,000')),
              ButtonSegment(value: 10000, label: Text('10,000')),
            ],
            selected: {_iterations},
            onSelectionChanged: _running
                ? null
                : (selection) => setState(() => _iterations = selection.first),
          ),
        ],
      ),
      const SizedBox(height: 16),
      SizedBox(
        height: 48,
        child: FilledButton.icon(
          onPressed:
              (_running || _selectedIds.length < 2) ? null : _compare,
          icon: _running
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.compare_arrows),
          label: Text(_running ? 'Comparando...' : 'Comparar escenarios'),
        ),
      ),
      if (_selectedIds.length < 2) ...[
        const SizedBox(height: 8),
        const Text(
          'Selecciona al menos dos escenarios para comparar.',
          style: TextStyle(color: Colors.orange),
        ),
      ],

      if (_error != null) ...[
        const SizedBox(height: 12),
        _banner(_error!, Icons.error_outline, Colors.red),
      ],

      if (_comparison != null) ..._buildResults(_comparison!),
      const SizedBox(height: 30),
    ];
  }

  Widget _scenarioTile(Map<String, dynamic> scenario) {
    final id = _id(scenario);
    final data = _data[id];
    final ready = data?.isReady ?? false;

    String subtitle;
    if (ready) {
      subtitle = 'Listo para comparar';
    } else if (data == null || data.variables.isEmpty) {
      subtitle = 'Esta decisión no tiene variables';
    } else {
      subtitle =
          'Faltan valores: ${data.missing.map((v) => v['name']).join(', ')}';
    }

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: CheckboxListTile(
        value: _selectedIds.contains(id),
        onChanged: (!ready || _running)
            ? null
            : (checked) {
                setState(() {
                  if (checked == true) {
                    _selectedIds.add(id);
                  } else {
                    _selectedIds.remove(id);
                  }
                  _comparison = null;
                });
              },
        title: Text(
          scenario['name']?.toString() ?? 'Sin nombre',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: ready ? Colors.grey : Colors.orange),
        ),
      ),
    );
  }

  Widget _variableTile(Map<String, dynamic> variable) {
    final id = variable['id'].toString();
    final unit = variable['unit']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  variable['name']?.toString() ?? 'Sin nombre',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rango: ${variable['min_value']} - ${variable['max_value']} $unit',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
            SegmentedButton<double>(
              segments: const [
                ButtonSegment(value: 1.0, label: Text('Suma')),
                ButtonSegment(value: -1.0, label: Text('Resta')),
              ],
              selected: {_signs[id] ?? 1.0},
              onSelectionChanged: _running
                  ? null
                  : (selection) {
                      setState(() {
                        _signs[id] = selection.first;
                        _comparison = null;
                      });
                    },
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildResults(ScenarioComparison comparison) {
    final outcomes = comparison.outcomes;

    final refId = outcomes.any((o) => o.scenarioId == _referenceId)
        ? _referenceId!
        : outcomes.first.scenarioId;
    final reference = comparison.reference(refId);
    final differences = comparison.differencesFrom(refId);
    final highest = comparison.highestMean;

    final metrics = <_Metric>[
      _Metric('Promedio', (r) => r.total.mean),
      _Metric('Mínimo', (r) => r.total.min),
      _Metric('Máximo', (r) => r.total.max),
      _Metric('Mediana', (r) => r.total.median),
      _Metric('Valor base', (r) => r.baseValue),
      _Metric('Percentil 10', (r) => r.total.p10),
      _Metric('Percentil 90', (r) => r.total.p90),
    ];

    return [
      const SizedBox(height: 28),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Comparación completada: ${outcomes.length} escenarios, '
                '${_iterations} simulaciones cada uno'
                '${_finishedAt == null ? '' : ' a las ${_formatTime(_finishedAt!)}'}.',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'El escenario con mayor promedio es "${highest.name}" '
        '(${formatNumber(highest.result.total.mean)}).',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),

      // RESULTADOS
      const SizedBox(height: 24),
      const Text(
        'Resultados por escenario',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: [
            const DataColumn(label: Text('')),
            for (final o in outcomes)
              DataColumn(
                numeric: true,
                label: Text(
                  o.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
          rows: [
            for (final metric in metrics)
              DataRow(
                cells: [
                  DataCell(Text(metric.label)),
                  for (final o in outcomes)
                    DataCell(Text(formatNumber(metric.value(o.result)))),
                ],
              ),
          ],
        ),
      ),

      // DIFERENCIAS
      const SizedBox(height: 28),
      const Text(
        'Diferencias',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      const Text(
        'Compara el promedio de cada escenario contra uno de referencia.',
        style: TextStyle(color: Colors.grey),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        key: ValueKey(refId),
        initialValue: refId,
        decoration: const InputDecoration(labelText: 'Escenario de referencia'),
        items: [
          for (final o in outcomes)
            DropdownMenuItem<String>(value: o.scenarioId, child: Text(o.name)),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() => _referenceId = value);
        },
      ),
      for (final d in differences) _differenceTile(d, reference),

      // GRÁFICA
      const SizedBox(height: 28),
      const Text(
        'Gráfica comparativa',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      ScenarioComparisonChart(
        format: formatNumber,
        series: [
          for (var i = 0; i < outcomes.length; i++)
            ComparisonSeries(
              name: outcomes[i].name,
              min: outcomes[i].result.total.min,
              max: outcomes[i].result.total.max,
              p10: outcomes[i].result.total.p10,
              p90: outcomes[i].result.total.p90,
              mean: outcomes[i].result.total.mean,
              color: _palette[i % _palette.length],
            ),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'Estos valores son estimaciones basadas en las variables y rangos '
        'que definiste. No son una predicción garantizada.',
        style: TextStyle(color: Colors.grey, fontSize: 12),
      ),
    ];
  }

  Widget _differenceTile(ScenarioDifference d, ScenarioOutcome reference) {
    final diff = d.meanDifference;
    final color = diff > 0
        ? Colors.green
        : diff < 0
            ? Colors.red
            : Colors.grey;
    final icon = diff > 0
        ? Icons.arrow_upward
        : diff < 0
            ? Icons.arrow_downward
            : Icons.remove;

    final percent = d.meanPercent == null
        ? ''
        : ' (${d.meanPercent! > 0 ? '+' : ''}'
            '${d.meanPercent!.toStringAsFixed(1)}%)';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text('${d.scenario.name} frente a ${reference.name}'),
        subtitle: Text('Diferencia del valor base: ${_signed(d.baseDifference)}'),
        trailing: Text(
          '${_signed(diff)}$percent',
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
  }

  Widget _banner(String message, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}