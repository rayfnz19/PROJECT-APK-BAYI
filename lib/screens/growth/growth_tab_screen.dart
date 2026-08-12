import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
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
  static const MaterialColor _primaryColor = Colors.teal;

  @override
  Widget build(BuildContext context) {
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
            color: _primaryColor,
            onRefresh: () async => ref.invalidate(growthListProvider(widget.childId)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildThisMonthSection(latest, diffWeight, diffHeight, diffHead),
                  const SizedBox(height: 24),
                  _buildTrendSection(measurements),
                  const SizedBox(height: 24),
                  _buildRecordButton(context),
                  const SizedBox(height: 32),
                  const Text('History Log', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
                  const SizedBox(height: 16),
                  _buildHistoryList(measurements),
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

  Widget _buildThisMonthSection(GrowthModel latest, double diffW, double diffH, double diffHHead) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Current Measurement', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
            Text(DateFormat('d MMM yyyy').format(latest.recordedAt), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildMetricCard('Weight', '${latest.weight}', 'kg', diffW)),
            const SizedBox(width: 8), // Diperkecil dari 12 ke 8
            Expanded(child: _buildMetricCard('Height', '${latest.height}', 'cm', diffH)),
            const SizedBox(width: 8), // Diperkecil dari 12 ke 8
            Expanded(child: _buildMetricCard('Head Circ.', '${latest.headCircumference}', 'cm', diffHHead)),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14), // Padding kiri-kanan dikurangi
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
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
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87)), // Font diperkecil dari 24 ke 20
                const SizedBox(width: 2),
                Text(unit, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(diffString, style: TextStyle(fontSize: 11, color: diffColor, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('vs last month', style: TextStyle(fontSize: 9, color: Colors.grey.shade400)),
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
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$_selectedMetric Trend', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
              Text('Last ${measurements.length > 6 ? 6 : measurements.length} entries', style: const TextStyle(color: Colors.grey, fontSize: 12)),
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
    final visibleData = sortedList.length > 6 ? sortedList.sublist(sortedList.length - 6) : sortedList;
    
    List<FlSpot> spots = [];
    List<String> bottomTitles = [];

    for (int i = 0; i < visibleData.length; i++) {
      double yVal = _selectedMetric == 'Weight'
          ? visibleData[i].weight
          : (_selectedMetric == 'Height'
              ? visibleData[i].height
              : visibleData[i].headCircumference);
      
      spots.add(FlSpot(i.toDouble(), yVal));
      bottomTitles.add(DateFormat('MMM').format(visibleData[i].recordedAt));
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
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: _primaryColor.withOpacity(0.15),
          ),
        ),
      ],
      lineTouchData: const LineTouchData(enabled: true),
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

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Row(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(day, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: _primaryColor)),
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
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Head Circ: ${item.headCircumference.toStringAsFixed(1)} cm', 
                      style: const TextStyle(fontSize: 13, color: Colors.grey)
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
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
              decoration: BoxDecoration(color: _primaryColor.withOpacity(0.05), shape: BoxShape.circle),
              child: const Icon(Icons.show_chart_rounded, size: 64, color: _primaryColor),
            ),
            const SizedBox(height: 32),
            const Text('No growth measurements yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            const Text("Record your baby's first measurement to start tracking growth and monitor their development.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, height: 1.5)),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              onPressed: () async => _navigateToRecordGrowth(context),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Record First Measurement', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        onPressed: () async => _navigateToRecordGrowth(context),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Record New Measurement', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
  
  Future<void> _navigateToRecordGrowth(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecordGrowthScreen(childId: widget.childId)),
    );
    if (result == true) {
      ref.invalidate(growthListProvider(widget.childId));
    }
  }
}