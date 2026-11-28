import 'package:flutter/material.dart';

import '../../data/simulation_repository.dart';
import '../../domain/simulation_record.dart';
import '../utils/date_format.dart';
import '../utils/number_format.dart';
import 'simulation_detail_page.dart';

class SimulationHistoryPage extends StatefulWidget {
  const SimulationHistoryPage({super.key});

  @override
  State<SimulationHistoryPage> createState() => _SimulationHistoryPageState();
}

class _SimulationHistoryPageState extends State<SimulationHistoryPage> {
  final _repository = SimulationRepository();

  HistoryData? _history;
  String? _decisionFilter; // null = todas las decisiones
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // CONSULTAR HISTORIAL
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final history = await _repository.loadHistory();

      if (!mounted) return;

      setState(() {
        _history = history;
        _loading = false;
        // si la decisión filtrada ya no existe, se quita el filtro
        if (!history.records.any((r) => r.decisionId == _decisionFilter)) {
          _decisionFilter = null;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  void _open(SimulationRecord record) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SimulationDetailPage(record: record),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de simulaciones'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 40),
              const SizedBox(height: 12),
              const Text('No se pudo cargar el historial.'),
              const SizedBox(height: 4),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }

    final history = _history;
    final all = history?.records ?? [];

    if (all.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.history, size: 55, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(
                'Todavía no hay simulaciones guardadas',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Text(
                'Ejecuta una simulación y pulsa "Guardar simulación" para '
                'verla aquí.',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              if ((history?.unreadable ?? 0) > 0) ...[
                const SizedBox(height: 16),
                _unreadableNotice(history!.unreadable),
              ],
            ],
          ),
        ),
      );
    }

    // decisiones distintas, para el filtro
    final decisions = <String, String>{};
    for (final r in all) {
      decisions.putIfAbsent(r.decisionId, () => r.decisionTitle);
    }

    final records = _decisionFilter == null
        ? all
        : all.where((r) => r.decisionId == _decisionFilter).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          '${records.length} simulaci${records.length == 1 ? 'ón' : 'ones'} '
          'guardada${records.length == 1 ? '' : 's'}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Toca una simulación para ver su resultado.',
          style: TextStyle(color: Colors.grey),
        ),
        if (decisions.length > 1) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<String?>(
            key: ValueKey(_decisionFilter),
            initialValue: _decisionFilter,
            decoration: const InputDecoration(labelText: 'Filtrar por decisión'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Todas las decisiones'),
              ),
              for (final entry in decisions.entries)
                DropdownMenuItem<String?>(
                  value: entry.key,
                  child: Text(entry.value),
                ),
            ],
            onChanged: (value) => setState(() => _decisionFilter = value),
          ),
        ],
        if ((history?.unreadable ?? 0) > 0) ...[
          const SizedBox(height: 12),
          _unreadableNotice(history!.unreadable),
        ],
        const SizedBox(height: 8),
        for (final record in records) _recordTile(record),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _recordTile(SimulationRecord record) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        isThreeLine: true,
        onTap: () => _open(record),
        leading: CircleAvatar(
          backgroundColor: Colors.indigo.withValues(alpha: 0.12),
          child: const Icon(Icons.history, color: Colors.indigo),
        ),
        title: Text(
          record.decisionTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Escenario: ${record.scenarioName}'),
              Text('Fecha: ${formatDateTime(record.createdAt)}'),
              Text('${record.iterations} simulaciones'),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Promedio',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                Text(
                  formatNumber(record.result.total.mean),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  Widget _unreadableNotice(int count) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.orange),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count simulaci${count == 1 ? 'ón' : 'ones'} guardada'
              '${count == 1 ? '' : 's'} con un formato anterior no se '
              '${count == 1 ? 'puede' : 'pueden'} mostrar.',
            ),
          ),
        ],
      ),
    );
  }
}