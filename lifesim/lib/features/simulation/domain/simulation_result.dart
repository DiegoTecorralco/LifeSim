/// Convierte un valor leído de la base de datos (int, double o texto)
/// en double.
double _num(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

Map<String, dynamic> _map(Object? value) =>
    Map<String, dynamic>.from(value as Map);

/// Estadísticas de una serie de valores simulados.
class DistributionStats {
  final double min;
  final double max;
  final double mean;
  final double median;
  final double stdDev;
  final double p10;
  final double p25;
  final double p75;
  final double p90;

  const DistributionStats({
    required this.min,
    required this.max,
    required this.mean,
    required this.median,
    required this.stdDev,
    required this.p10,
    required this.p25,
    required this.p75,
    required this.p90,
  });

  factory DistributionStats.fromMap(Map<String, dynamic> map) {
    return DistributionStats(
      min: _num(map['min']),
      max: _num(map['max']),
      mean: _num(map['mean']),
      median: _num(map['median']),
      stdDev: _num(map['std_dev']),
      p10: _num(map['p10']),
      p25: _num(map['p25']),
      p75: _num(map['p75']),
      p90: _num(map['p90']),
    );
  }

  Map<String, dynamic> toMap() => {
        'min': min,
        'max': max,
        'mean': mean,
        'median': median,
        'std_dev': stdDev,
        'p10': p10,
        'p25': p25,
        'p75': p75,
        'p90': p90,
      };
}

/// Resultado de una variable individual dentro de la simulación.
class VariableResult {
  final String variableId;
  final String name;
  final String unit;
  final DistributionStats stats;

  const VariableResult({
    required this.variableId,
    required this.name,
    required this.unit,
    required this.stats,
  });

  factory VariableResult.fromMap(Map<String, dynamic> map) {
    return VariableResult(
      variableId: map['variable_id'].toString(),
      name: map['name']?.toString() ?? '',
      unit: map['unit']?.toString() ?? '',
      stats: DistributionStats.fromMap(_map(map['stats'])),
    );
  }

  Map<String, dynamic> toMap() => {
        'variable_id': variableId,
        'name': name,
        'unit': unit,
        'stats': stats.toMap(),
      };
}

/// Intervalo del histograma (útil para graficar la distribución).
class HistogramBin {
  final double from;
  final double to;
  final int count;

  const HistogramBin({
    required this.from,
    required this.to,
    required this.count,
  });

  factory HistogramBin.fromMap(Map<String, dynamic> map) {
    return HistogramBin(
      from: _num(map['from']),
      to: _num(map['to']),
      count: _num(map['count']).toInt(),
    );
  }

  Map<String, dynamic> toMap() => {'from': from, 'to': to, 'count': count};
}

/// Resultado completo de una simulación.
class SimulationResult {
  /// Número de simulaciones (iteraciones) ejecutadas.
  final int iterations;

  /// Semilla usada (null si fue aleatoria).
  final int? seed;

  /// Resultado "sin azar": usando los valores exactos del escenario.
  final double baseValue;

  /// Estadísticas del resultado total de todas las iteraciones.
  final DistributionStats total;

  /// Estadísticas por variable.
  final List<VariableResult> variables;

  /// Distribución del resultado total.
  final List<HistogramBin> histogram;

  const SimulationResult({
    required this.iterations,
    required this.seed,
    required this.baseValue,
    required this.total,
    required this.variables,
    required this.histogram,
  });

  /// Reconstruye un resultado guardado con [toMap].
  factory SimulationResult.fromMap(Map<String, dynamic> map) {
    return SimulationResult(
      iterations: _num(map['iterations']).toInt(),
      seed: map['seed'] == null ? null : _num(map['seed']).toInt(),
      baseValue: _num(map['base_value']),
      total: DistributionStats.fromMap(_map(map['total'])),
      variables: [
        for (final v in (map['variables'] as List? ?? const []))
          VariableResult.fromMap(_map(v)),
      ],
      histogram: [
        for (final b in (map['histogram'] as List? ?? const []))
          HistogramBin.fromMap(_map(b)),
      ],
    );
  }

  /// Formato listo para guardarse (por ejemplo, en simulations.result).
  Map<String, dynamic> toMap() => {
        'iterations': iterations,
        'seed': seed,
        'base_value': baseValue,
        'total': total.toMap(),
        'variables': variables.map((v) => v.toMap()).toList(),
        'histogram': histogram.map((b) => b.toMap()).toList(),
      };
}