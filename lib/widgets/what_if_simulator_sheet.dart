import 'package:flutter/material.dart';

import '../services/attendance_engine.dart';
import '../theme/safebunk_theme.dart';

class WhatIfSimulatorSheet extends StatefulWidget {
  final String title;
  final AttendanceStats baseline;

  const WhatIfSimulatorSheet({
    super.key,
    required this.title,
    required this.baseline,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required AttendanceStats baseline,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WhatIfSimulatorSheet(title: title, baseline: baseline),
    );
  }

  @override
  State<WhatIfSimulatorSheet> createState() => _WhatIfSimulatorSheetState();
}

class _WhatIfSimulatorSheetState extends State<WhatIfSimulatorSheet> {
  int _extraAttend = 0;
  int _extraMiss = 0;
  int _extraCancel = 0;
  late double _target;

  @override
  void initState() {
    super.initState();
    _target = widget.baseline.targetPercentage;
  }

  @override
  Widget build(BuildContext context) {
    final sb = context.sbTheme;
    final cs = context.colors;
    final sim = AttendanceEngine.simulateWhatIf(
      widget.baseline,
      extraAttend: _extraAttend,
      extraMiss: _extraMiss,
      extraCancel: _extraCancel,
      customTarget: _target,
    );
    final proj = sim.projected;
    final statusColor = sb.colorForHealth(proj.healthStatus);
    final statusBg = sb.bgForHealth(proj.healthStatus);
    final scenarios = AttendanceEngine.predictFutureScenarios(
      proj,
      6,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: sb.cardBorderColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What-If Simulator',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        widget.title,
                        style: TextStyle(color: sb.mutedTextColor),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _extraAttend = 0;
                      _extraMiss = 0;
                      _extraCancel = 0;
                      _target = widget.baseline.targetPercentage;
                    });
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Projected Attendance',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          proj.conducted == 0
                              ? '0.0%'
                              : '${proj.percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: statusColor,
                          ),
                        ),
                        Text(
                          '${proj.attended}/${proj.conducted} conducted • ${proj.summaryMessage}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${sim.percentageDelta >= 0 ? '+' : ''}${sim.percentageDelta.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: sim.percentageDelta >= 0
                            ? sb.safeColor
                            : sb.belowColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _StepperRow(
              label: 'Attend upcoming lectures',
              value: _extraAttend,
              color: sb.safeColor,
              onChanged: (v) => setState(() => _extraAttend = v),
            ),
            const SizedBox(height: 10),
            _StepperRow(
              label: 'Bunk / miss lectures',
              value: _extraMiss,
              color: sb.belowColor,
              onChanged: (v) => setState(() => _extraMiss = v),
            ),
            const SizedBox(height: 10),
            _StepperRow(
              label: 'Cancelled lectures (not counted)',
              value: _extraCancel,
              color: sb.neutralColor,
              onChanged: (v) => setState(() => _extraCancel = v),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Simulated Target: ${_target.toStringAsFixed(0)}%',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  proj.isEligible ? 'Eligible' : 'Below Target',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: proj.isEligible ? sb.safeColor : sb.belowColor,
                  ),
                ),
              ],
            ),
            Slider(
              value: _target,
              min: 50,
              max: 100,
              divisions: 50,
              label: '${_target.toStringAsFixed(0)}%',
              onChanged: (v) => setState(() => _target = v.roundToDouble()),
            ),
            const SizedBox(height: 8),
            Text(
              'Next 6 Lectures Outlook',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...scenarios.map(
              (sc) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        sc.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${sc.projected.percentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: sb.colorForHealth(sc.projected.healthStatus),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final ValueChanged<int> onChanged;

  const _StepperRow({
    required this.label,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            onPressed: value > 0 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          IconButton(
            onPressed: value < 50 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
    );
  }
}
