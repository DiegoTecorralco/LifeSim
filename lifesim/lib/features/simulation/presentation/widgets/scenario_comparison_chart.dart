import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Datos de un escenario para la gráfica comparativa.
class ComparisonSeries {
  final String name;
  final double min;
  final double max;
  final double p10;
  final double p90;
  final double mean;
  final Color color;

  const ComparisonSeries({
    required this.name,
    required this.min,
    required this.max,
    required this.p10,
    required this.p90,
    required this.mean,
    required this.color,
  });
}

/// Compara varios escenarios sobre un mismo eje: cada fila muestra la zona
/// donde cayó el 80% de los casos y una línea en el promedio. Como todas
/// las filas comparten la escala, las diferencias se ven directamente.
class ScenarioComparisonChart extends StatelessWidget {
  final List<ComparisonSeries> series;

  /// Cómo mostrar un número (por ejemplo, con separador de miles).
  final String Function(double value) format;

  const ScenarioComparisonChart({
    super.key,
    required this.series,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) return const SizedBox.shrink();

    final lo = series.map((s) => s.min).reduce(math.min);
    final hi = series.map((s) => s.max).reduce(math.max);
    final span = hi - lo;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        double x(double value) {
          if (span <= 0) return width / 2;
          return ((value - lo) / span * width).clamp(0.0, width);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in series) ...[
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: s.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    'Promedio: ${format(s.mean)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: width,
                height: 28,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 12,
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Positioned(
                      left: x(s.p10),
                      top: 4,
                      child: Container(
                        width: (x(s.p90) - x(s.p10)).clamp(3.0, width),
                        height: 20,
                        decoration: BoxDecoration(
                          color: s.color.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    Positioned(
                      left: (x(s.mean) - 1.5).clamp(0.0, width - 3),
                      top: 0,
                      child: Container(
                        width: 3,
                        height: 28,
                        decoration: BoxDecoration(
                          color: s.color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  format(lo),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  format(hi),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'La zona sombreada contiene el 80% de los casos de cada '
              'escenario y la línea marca su promedio. Todos usan la misma '
              'escala.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        );
      },
    );
  }
}