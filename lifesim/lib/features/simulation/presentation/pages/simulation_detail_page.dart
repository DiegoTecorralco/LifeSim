import 'package:flutter/material.dart';

import '../../domain/simulation_record.dart';
import '../utils/date_format.dart';
import '../utils/number_format.dart';
import '../widgets/distribution_chart.dart';
import '../widgets/result_range_chart.dart';

/// Resultado de una simulación guardada.
class SimulationDetailPage extends StatelessWidget {
  final SimulationRecord record;

  const SimulationDetailPage({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final result = record.result;
    final stats = result.total;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Resultado guardado')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // IDENTIFICACIÓN
              Text(
                record.decisionTitle,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('Escenario: ${record.scenarioName}'),
              Text('Fecha: ${formatDateTime(record.createdAt)}'),
              Text('Simulaciones: ${record.iterations}'),
              const SizedBox(height: 24),

              // RESULTADO PRINCIPAL
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Resultado estimado',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatNumber(stats.mean),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Es el promedio de ${record.iterations} simulaciones. '
                        'En 8 de cada 10 casos el resultado quedó entre '
                        '${formatNumber(stats.p10)} y ${formatNumber(stats.p90)}. '
                        'Los valores extremos simulados fueron de '
                        '${formatNumber(stats.min)} a ${formatNumber(stats.max)}.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _StatCard('Promedio', stats.mean),
                  _StatCard('Mínimo', stats.min),
                  _StatCard('Máximo', stats.max),
                  _StatCard('Mediana', stats.median),
                  _StatCard('Valor base', result.baseValue),
                  _StatCard('Percentil 10', stats.p10),
                  _StatCard('Percentil 90', stats.p90),
                  _StatCard('Desviación', stats.stdDev),
                ],
              ),

              // GRÁFICAS
              if (result.histogram.isNotEmpty) ...[
                const SizedBox(height: 28),
                const Text(
                  'Distribución de resultados',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                DistributionChart(
                  bins: result.histogram,
                  mean: stats.mean,
                  format: formatNumber,
                ),
              ],
              const SizedBox(height: 28),
              const Text(
                'Rango de resultados',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ResultRangeChart(
                min: stats.min,
                max: stats.max,
                p10: stats.p10,
                p90: stats.p90,
                median: stats.median,
                mean: stats.mean,
                baseValue: result.baseValue,
                format: formatNumber,
              ),

              // VARIABLES USADAS
              if (record.inputs.isNotEmpty) ...[
                const SizedBox(height: 28),
                const Text(
                  'Variables usadas',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                for (final input in record.inputs) _inputTile(input),
              ],
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputTile(Map<String, dynamic> input) {
    final sign = input['sign'];
    final subtracts = sign is num && sign < 0;
    final unit = input['unit']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        title: Text(
          input['name']?.toString() ?? 'Variable',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Valor: ${input['value']} $unit\n'
          'Rango: ${input['min_value']} - ${input['max_value']}',
        ),
        isThreeLine: true,
        trailing: Text(
          subtracts ? 'Resta' : 'Suma',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: subtracts ? Colors.red : Colors.green,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final double value;

  const _StatCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 6),
              Text(
                formatNumber(value),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}