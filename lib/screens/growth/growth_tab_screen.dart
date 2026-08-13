import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../providers/growth_provider.dart';
import '../../providers/navigation_providers.dart';
import '../../models/growth_model.dart';

class GrowthTabScreen extends ConsumerStatefulWidget {
  final String childId;
  const GrowthTabScreen({super.key, required this.childId});

  @override
  ConsumerState<GrowthTabScreen> createState() => _GrowthTabScreenState();
}

class _GrowthTabScreenState extends ConsumerState<GrowthTabScreen> {
  String _selectedMetric = 'Weight';
  DateTime? _selectedDate;
  static const MaterialColor _primaryColor = Colors.teal;

  static const List<String> _periodOptions = ['Today', 'Yesterday', '7 Days Ago', 'Custom'];
  String _periodFilter = 'Today';
  DateTime? _customStart;
  DateTime? _customEnd;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  List<GrowthModel> _filterByPeriod(List<GrowthModel> measurements) {
    final today = _today();
    switch (_periodFilter) {
      case 'Today':
        return measurements.where((m) => _sameDay(m.recordedAt, today)).toList();
      case 'Yesterday':
        return measurements
            .where((m) => _sameDay(m.recordedAt, today.subtract(const Duration(days: 1))))
            .toList();
      case '7 Days Ago':
        final start = today.subtract(const Duration(days: 6));
        return measurements.where((m) {
          final d = _dateOnly(m.recordedAt);
          return !d.isBefore(start) && !d.isAfter(today);
        }).toList();
      case 'Custom':
        if (_customStart == null || _customEnd == null) return measurements;
        final start = _dateOnly(_customStart!);
        final end = _dateOnly(_customEnd!);
        return measurements.where((m) {
          final d = _dateOnly(m.recordedAt);
          return !d.isBefore(start) && !d.isAfter(end);
        }).toList();
      default:
        return measurements;
    }
  }

  void _onPeriodSelected(String period) {
    setState(() {
      _periodFilter = period;
      _selectedDate = null;
      if (period == 'Custom') {
        final today = _today();
        _customStart ??= today.subtract(const Duration(days: 6));
        _customEnd ??= today;
      }
    });
  }

  Future<void> _pickCustomDate({required bool isStart}) async {
    final now = DateTime.now();
    final current = isStart ? _customStart : _customEnd;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = null;
      if (isStart) {
        _customStart = _dateOnly(picked);
        if (_customEnd != null && _customStart!.isAfter(_customEnd!)) {
          _customEnd = _customStart;
        }
      } else {
        _customEnd = _dateOnly(picked);
        if (_customStart != null && _customEnd!.isBefore(_customStart!)) {
          _customStart = _customEnd;
        }
      }
    });
  }

  List<DateTime> _uniqueDates(List<GrowthModel> measurements) {
    final seen = <DateTime>{};
    final dates = <DateTime>[];
    for (final m in measurements) {
      final d = DateTime(m.recordedAt.year, m.recordedAt.month, m.recordedAt.day);
      if (seen.add(d)) {
        dates.add(d);
      }
    }
    return dates;
  }

  GrowthModel _resolveSelected(List<GrowthModel> measurements) {
    if (_selectedDate == null) return measurements.first;
    for (final m in measurements) {
      if (_sameDay(m.recordedAt, _selectedDate!)) return m;
    }
    return measurements.first;
  }

  GrowthModel? _resolvePrevious(List<GrowthModel> measurements, GrowthModel selected) {
    final index = measurements.indexOf(selected);
    if (index == -1 || index >= measurements.length - 1) return null;
    return measurements[index + 1];
  }

  @override
  Widget build(BuildContext context) {
    final growthAsync = ref.watch(growthListProvider(widget.childId));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: growthAsync.when(
        data: (allMeasurements) {
          final measurements = _filterByPeriod(allMeasurements);
          final selected = measurements.isNotEmpty ? _resolveSelected(measurements) : null;
          final previous = selected != null ? _resolvePrevious(measurements, selected) : null;

          double diffWeight = previous != null ? selected!.weight - previous.weight : 0.0;
          double diffHeight = previous != null ? selected!.height - previous.height : 0.0;
          double diffHead = previous != null ? selected!.headCircumference - previous.headCircumference : 0.0;

          return RefreshIndicator(
            color: _primaryColor,
            onRefresh: () async => ref.invalidate(growthListProvider(widget.childId)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPeriodFilter(),
                  if (_periodFilter == 'Custom') ...[
                    const SizedBox(height: 12),
                    _buildCustomRange(),
                  ],
                  const SizedBox(height: 20),
                  if (selected == null)
                    _buildEmptyPeriodState(allMeasurements.isEmpty)
                  else ...[
                    _buildDateStrip(measurements),
                    const SizedBox(height: 20),
                    _buildSelectedMeasurementSection(selected, diffWeight, diffHeight, diffHead),
                    const SizedBox(height: 24),
                    _buildDevelopmentSummary(selected, previous, diffWeight, diffHeight, diffHead),
                    const SizedBox(height: 24),
                    _buildTrendSection(measurements),
                    const SizedBox(height: 32),
                    const Text('History Log', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
                    const SizedBox(height: 16),
                    _buildHistoryList(measurements),
                  ],
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: _primaryColor)),
        error: (err, _) => Center(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('Unable to load growth data: $err', textAlign: TextAlign.center))),
      ),
    );
  }

  Widget _buildPeriodFilter() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _periodOptions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = _periodOptions[index];
          final active = _periodFilter == option;
          return GestureDetector(
            onTap: () => _onPeriodSelected(option),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? _primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: active ? _primaryColor : Colors.grey.shade200),
              ),
              child: Text(
                option,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : Colors.grey.shade600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCustomRange() {
    return Row(
      children: [
        Expanded(child: _buildDatePickerField('From', _customStart)),
        const SizedBox(width: 8),
        Expanded(child: _buildDatePickerField('To', _customEnd)),
      ],
    );
  }

  Widget _buildDatePickerField(String label, DateTime? value) {
    return InkWell(
      onTap: () => _pickCustomDate(isStart: label == 'From'),
      child: InputDecorator(
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          suffixIcon: const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        child: Text(
          value == null ? 'Select $label' : DateFormat('d MMM yyyy').format(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Widget _buildEmptyPeriodState(bool hasAnyData) {
    if (!hasAnyData) return _buildEmptyState(context);

    final String message = switch (_periodFilter) {
      'Today' => 'No growth data recorded today.',
      'Yesterday' => 'No growth data recorded yesterday.',
      '7 Days Ago' => 'No growth data in the last 7 days.',
      _ => 'No growth data in the selected date range.',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.05), shape: BoxShape.circle),
            child: const Icon(Icons.date_range_rounded, size: 48, color: _primaryColor),
          ),
          const SizedBox(height: 24),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildDateStrip(List<GrowthModel> measurements) {
    final dates = _uniqueDates(measurements);
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = dates[index];
          final active = _selectedDate != null
              ? _sameDay(date, _selectedDate!)
              : index == 0;
          return _buildDateChip(date, active);
        },
      ),
    );
  }

  Widget _buildDateChip(DateTime date, bool active) {
    return GestureDetector(
      onTap: () => setState(() => _selectedDate = date),
      child: Container(
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? _primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? _primaryColor : Colors.grey.shade200),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormat('MMM').format(date).toUpperCase(),
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : Colors.grey,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: active ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedMeasurementSection(GrowthModel selected, double diffW, double diffH, double diffHead) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Measurement', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
            Text(DateFormat('d MMM yyyy').format(selected.recordedAt), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildMetricCard('Weight', '${selected.weight}', 'kg', diffW)),
            const SizedBox(width: 8),
            Expanded(child: _buildMetricCard('Height', '${selected.height}', 'cm', diffH)),
            const SizedBox(width: 8),
            Expanded(child: _buildMetricCard('Head Circ.', '${selected.headCircumference}', 'cm', diffHead)),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, String unit, double diff) {
    bool isWeight = title == 'Weight';
    bool isPositive = diff >= 0;
    String diffString = '${isPositive ? '+' : ''}${diff.toStringAsFixed(1)}${isWeight ? 'kg' : 'cm'}';
    Color diffColor = isPositive ? Colors.green.shade700 : Colors.red.shade700;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87)),
                const SizedBox(width: 2),
                Text(unit, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(diffString, style: TextStyle(fontSize: 11, color: diffColor, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('vs previous entry', style: TextStyle(fontSize: 9, color: Colors.grey.shade400)),
        ],
      ),
    );
  }

  Widget _buildDevelopmentSummary(GrowthModel selected, GrowthModel? previous, double diffW, double diffH, double diffHead) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Development Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
          const SizedBox(height: 12),
          _buildSummaryRow('Weight', '${selected.weight.toStringAsFixed(1)} kg', diffW, 'kg'),
          _buildSummaryRow('Height', '${selected.height.toStringAsFixed(1)} cm', diffH, 'cm'),
          _buildSummaryRow('Head Circumference', '${selected.headCircumference.toStringAsFixed(1)} cm', diffHead, 'cm'),
          if (selected.notes != null && selected.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: Color(0xFFEEEEEE), thickness: 1),
            const SizedBox(height: 8),
            const Text('Notes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 4),
            Text(selected.notes!.trim(), style: const TextStyle(fontSize: 13, color: Colors.grey, height: 1.4)),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, double diff, String unit) {
    final isPositive = diff >= 0;
    final diffText = '${isPositive ? '+' : ''}${diff.toStringAsFixed(1)}$unit vs previous';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade600))),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              diffText,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendSection(List<GrowthModel> measurements) {
    List<String> metrics = ['Weight', 'Height', 'Head Circ.'];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$_selectedMetric Trend', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
              Text(
                _periodFilter == 'Custom' ? 'Custom range' : _periodFilter,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: metrics.map((metric) {
              bool isActive = _selectedMetric == metric;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedMetric = metric),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: isActive ? _primaryColor : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        metric,
                        style: TextStyle(
                          color: isActive ? Colors.white : Colors.grey.shade600,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: LineChart(_buildChartData(measurements)),
          ),
        ],
      ),
    );
  }

  LineChartData _buildChartData(List<GrowthModel> measurements) {
    final sortedList = measurements.reversed.toList();
    final selectedIndex = _selectedDate != null
        ? sortedList.indexWhere((m) => _sameDay(m.recordedAt, _selectedDate!))
        : sortedList.length - 1;

    List<FlSpot> spots = [];
    List<String> bottomTitles = [];

    for (int i = 0; i < sortedList.length; i++) {
      double yVal = _selectedMetric == 'Weight'
          ? sortedList[i].weight
          : (_selectedMetric == 'Height'
              ? sortedList[i].height
              : sortedList[i].headCircumference);

      spots.add(FlSpot(i.toDouble(), yVal));
      bottomTitles.add(DateFormat('d MMM').format(sortedList[i].recordedAt));
    }

    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return SideTitleWidget(
                axisSide: meta.axisSide,
                child: Text(value.toStringAsFixed(1), style: const TextStyle(color: Colors.grey, fontSize: 11)),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            getTitlesWidget: (value, meta) {
              int index = value.toInt();
              String text = index >= 0 && index < bottomTitles.length ? bottomTitles[index] : '';
              return SideTitleWidget(
                axisSide: meta.axisSide,
                space: 10,
                child: Text(text, style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w600)),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: _primaryColor,
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              final isSelected = index == selectedIndex;
              if (isSelected) {
                return FlDotCirclePainter(
                  radius: 6,
                  color: Colors.white,
                  strokeWidth: 3,
                  strokeColor: _primaryColor,
                );
              }
              return FlDotCirclePainter(
                radius: 3,
                color: _primaryColor,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            color: _primaryColor.withValues(alpha: 0.15),
          ),
        ),
      ],
      lineTouchData: LineTouchData(
        enabled: true,
        handleBuiltInTouches: true,
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (touchedSpots) {
            return touchedSpots.map((touchedSpot) {
              final index = touchedSpot.spotIndex;
              if (index < 0 || index >= sortedList.length) return null;
              final m = sortedList[index];
              return LineTooltipItem(
                '${DateFormat('d MMM yyyy').format(m.recordedAt)}\n'
                'Weight: ${m.weight.toStringAsFixed(1)} kg\n'
                'Height: ${m.height.toStringAsFixed(1)} cm\n'
                'Head: ${m.headCircumference.toStringAsFixed(1)} cm',
                const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              );
            }).toList();
          },
        ),
        touchCallback: (event, response) {
          if (event is FlTapUpEvent &&
              response != null &&
              response.lineBarSpots != null &&
              response.lineBarSpots!.isNotEmpty) {
            final index = response.lineBarSpots!.first.spotIndex;
            if (index >= 0 && index < sortedList.length) {
              setState(() => _selectedDate = sortedList[index].recordedAt);
            }
          }
        },
      ),
      minY: spots.isNotEmpty ? spots.map((spot) => spot.y).reduce((a, b) => a < b ? a : b) * 0.95 : 0,
    );
  }

  Widget _buildHistoryList(List<GrowthModel> measurements) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: measurements.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = measurements[index];
        String month = DateFormat('MMM').format(item.recordedAt).toUpperCase();
        String day = DateFormat('d').format(item.recordedAt);
        bool isSelected = _selectedDate != null
            ? _sameDay(item.recordedAt, _selectedDate!)
            : index == 0;

        return GestureDetector(
          onTap: () => setState(() => _selectedDate = item.recordedAt),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? _primaryColor : Colors.grey.shade100,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(day, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: _primaryColor)),
                      Text(month, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 10, color: _primaryColor.shade700)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.weight.toStringAsFixed(1)} kg • ${item.height.toStringAsFixed(1)} cm',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Head Circ: ${item.headCircumference.toStringAsFixed(1)} cm',
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.05), shape: BoxShape.circle),
              child: const Icon(Icons.show_chart_rounded, size: 64, color: _primaryColor),
            ),
            const SizedBox(height: 32),
            const Text('No growth measurements yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            const Text("Record your baby's first measurement in Tracker → Growth to start tracking growth and monitor their development.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, height: 1.5)),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              onPressed: () => ref.read(mainShellTabIndexProvider.notifier).state = 2,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Catat di Tracker → Growth', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}
