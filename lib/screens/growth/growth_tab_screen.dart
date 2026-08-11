import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/growth_provider.dart';
import '../../models/growth_model.dart';
import 'record_growth_screen.dart';

class GrowthTabScreen extends ConsumerStatefulWidget {
  final String childId;
  const GrowthTabScreen({super.key, required this.childId});

  @override
  ConsumerState<GrowthTabScreen> createState() => _GrowthTabScreenState();
}

class _GrowthTabScreenState extends ConsumerState<GrowthTabScreen> {
  String _selectedMetric = 'Weight';

  @override
  Widget build(BuildContext context) {
    const tealColor = Colors.teal;
    final growthAsync = ref.watch(growthListProvider(widget.childId));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: growthAsync.when(
        data: (measurements) {
          if (measurements.isEmpty) {
            return _buildEmptyState(context);
          }

          final latest = measurements.first;
          final previous = measurements.length > 1 ? measurements[1] : null;

          double diffWeight = previous != null ? latest.weight - previous.weight : 0.0;
          double diffHeight = previous != null ? latest.height - previous.height : 0.0;
          double diffHead = previous != null ? latest.headCircumference - previous.headCircumference : 0.0;

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(growthListProvider(widget.childId)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 8, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('This Month', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(_formatMonthYear(latest.recordedAt), style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _buildMetricCard('Weight', '${latest.weight}', 'kg', '${diffWeight >= 0 ? '+' : ''}${diffWeight.toStringAsFixed(1)} kg', _selectedMetric == 'Weight', () => setState(() => _selectedMetric = 'Weight'))),
                            const SizedBox(width: 8),
                            Expanded(child: _buildMetricCard('Height', '${latest.height}', 'cm', '${diffHeight >= 0 ? '+' : ''}${diffHeight.toStringAsFixed(1)} cm', _selectedMetric == 'Height', () => setState(() => _selectedMetric = 'Height'))),
                            const SizedBox(width: 8),
                            // Bagian ini yang typo di kode sebelumnya (kebanyakan 1 tutup kurung), sudah diperbaiki!
                            Expanded(child: _buildMetricCard('Head Circ.', '${latest.headCircumference}', 'cm', '${diffHead >= 0 ? '+' : ''}${diffHead.toStringAsFixed(1)} cm', _selectedMetric == 'Head Circ.', () => setState(() => _selectedMetric = 'Head Circ.'))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 8, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$_selectedMetric Trend', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text('Last 6 months • ${_selectedMetric == 'Weight' ? 'kg' : 'cm'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 200,
                          child: LineChart(_buildChartData(measurements)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tealColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => RecordGrowthScreen(childId: widget.childId)),
                        );
                        if (result == true) {
                          ref.invalidate(growthListProvider(widget.childId));
                        }
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text('Record New Measurement', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: measurements.length,
                    itemBuilder: (context, index) {
                      final item = measurements[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text('📏', style: TextStyle(fontSize: 20)),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${item.weight} kg • ${item.height} cm', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 2),
                                    Text('Head: ${item.headCircumference} cm', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                            Text(_formatMonthShort(item.recordedAt), style: const TextStyle(fontWeight: FontWeight.bold, color: tealColor)),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: tealColor)),
        error: (err, _) => Center(child: Text('Unable to load growth data: $err')),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String unit, String diff, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? Colors.teal.shade50 : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? Colors.teal : Colors.transparent, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: isActive ? Colors.teal.shade800 : Colors.grey)),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(width: 2),
                Text(unit, style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 4),
            Text(diff, style: TextStyle(fontSize: 10, color: diff.startsWith('+') ? Colors.green : Colors.red)),
          ],
        ),
      ),
    );
  }

  LineChartData _buildChartData(List<GrowthModel> measurements) {
    final sortedList = measurements.reversed.toList();
    List<FlSpot> spots = [];
    for (int i = 0; i < sortedList.length; i++) {
      double yVal = _selectedMetric == 'Weight' 
          ? sortedList[i].weight 
          : (_selectedMetric == 'Height' 
              ? sortedList[i].height 
              : sortedList[i].headCircumference);
      spots.add(FlSpot(i.toDouble(), yVal));
    }

    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots.isEmpty ? [const FlSpot(0, 0)] : spots,
          isCurved: true,
          color: Colors.teal,
          barWidth: 3,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(show: true, color: Colors.teal.withValues(alpha: 0.1)),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('No growth measurements yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            const Text("Record your baby's first measurement to start tracking growth.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => RecordGrowthScreen(childId: widget.childId)),
                );
                ref.invalidate(growthListProvider(widget.childId));
              },
              child: const Text('+ Record New Measurement', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMonthYear(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${months[date.month - 1]} ${date.year}';
  }

  String _formatMonthShort(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return months[date.month - 1];
  }
}