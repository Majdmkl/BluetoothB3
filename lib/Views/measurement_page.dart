// lib/Views/measurement_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:share_plus/share_plus.dart';

import '../ViewModels/measurement_view_model.dart';

class MeasurementPage extends StatelessWidget {
  final bool usePolar;

  const MeasurementPage({super.key, required this.usePolar});

  @override
  Widget build(BuildContext context) {
    // Vi använder samma MeasurementViewModel som redan finns i trädet
    // och startar inspelningen när sidan skapas.
    return ChangeNotifierProvider<MeasurementViewModel>.value(
      value: context.read<MeasurementViewModel>()..start(usePolar: usePolar),
      child: const _MeasurementPageContent(),
    );
  }
}

class _MeasurementPageContent extends StatelessWidget {
  const _MeasurementPageContent();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MeasurementViewModel>();

    // Max X-värde i grafen (index)
    final maxX =
        vm.rawSpots.isNotEmpty ? vm.rawSpots.last.x : 0.0;

    // För att undvika överlappning gör vi cirka 5–6 etiketter på X-axeln
    final double xInterval;
    if (maxX <= 0) {
      xInterval = 1;
    } else {
      final approxInterval = maxX / 5.0;
      xInterval = approxInterval < 1 ? 1 : approxInterval;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(vm.title),
        actions: [
          TextButton.icon(
            onPressed: vm.isRecording
                ? () {
                    vm.stop(); // stoppar inspelning men stannar kvar på sidan
                  }
                : null, // disabled när vi redan har stoppat
            icon: const Icon(Icons.stop),
            label: const Text('Stop'),
            style: TextButton.styleFrom(
              foregroundColor: vm.isRecording
                  ? Colors.red
                  : Colors.grey, // lite visuellt feedback
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Vinklar överst ---
              if (vm.latestRaw != null) ...[
                Text(
                  'Raw angle: ${vm.latestRaw!.toStringAsFixed(1)}°',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Algorithm 1 (EWMA): '
                  '${vm.latestAlgo1!.toStringAsFixed(1)}°',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  'Algorithm 2 (fusion): '
                  '${vm.latestAlgo2!.toStringAsFixed(1)}°',
                  style: const TextStyle(fontSize: 16),
                ),
              ] else
                const Text('Waiting for samples...'),
              const SizedBox(height: 16),

              // --- Själva grafen ---
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ],
                  ),
                  child: vm.rawSpots.isEmpty
                      ? const Center(
                          child: Text('No data recorded yet'),
                        )
                      : LineChart(
                          LineChartData(
                            // ---- ändrat till 0–180 grader ----
                            minY: 0,
                            maxY: 180,
                            minX: 0,
                            maxX: maxX,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: true,
                              // lite glesare horisontella linjer pga 0–180
                              horizontalInterval: 30,
                              verticalInterval: xInterval,
                              getDrawingHorizontalLine: (value) =>
                                  FlLine(
                                color: Colors.grey.shade300,
                                strokeWidth: 1,
                              ),
                              getDrawingVerticalLine: (value) =>
                                  FlLine(
                                color: Colors.grey.shade300,
                                strokeWidth: 1,
                              ),
                            ),
                            borderData: FlBorderData(
                              show: true,
                              border: Border.all(
                                color: Colors.grey.shade400,
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                sideTitles:
                                    SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles:
                                    SideTitles(showTitles: false),
                              ),
                              // Y-axeln: 0,30,60,90,120,150,180
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 30,
                                  reservedSize: 36,
                                  getTitlesWidget: (value, meta) {
                                    if (value % 30 != 0) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      value.toInt().toString(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              // X-axeln: få, jämnt fördelade etiketter
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: xInterval,
                                  reservedSize: 22,
                                  getTitlesWidget: (value, meta) {
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(top: 4),
                                      child: Text(
                                        value.toInt().toString(),
                                        style: const TextStyle(
                                          fontSize: 11,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: vm.rawSpots,
                                isCurved: false,
                                barWidth: 2,
                                dotData: FlDotData(show: false),
                                color: Colors.teal,
                              ),
                              // här kan du lägga till EWMA/fusion-linjer om du vill
                            ],
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 16),

              // --- Export-knapp ---
              Center(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Export CSV'),
                    onPressed: vm.samples.isEmpty
                        ? null
                        : () async {
                            final csv = vm.buildCsv();
                            await Share.share(
                              csv,
                              subject: 'Angle measurement CSV',
                            );
                          },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
