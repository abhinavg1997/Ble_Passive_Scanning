import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '/ui/core/ui/analytics/view_models/analytics_viewmodel.dart';
import '/domain/models/scan/scan_session.dart';
import 'package:intl/intl.dart';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AnalyticsViewModel(),
      child: _AnalyticsPageContent(),
    );
  }
}

class _AnalyticsPageContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Bluetooth Analytics'),
            elevation: 0,
            actions: [
              // Time range selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: DropdownButton<String>(
                  value: viewModel.selectedTimeRange,
                  dropdownColor: Theme.of(context).cardColor,
                  underline: Container(),
                  icon: Icon(Icons.arrow_drop_down, color: Colors.white),
                  items: const [
                    DropdownMenuItem(value: '24h', child: Text('24 Hours')),
                    DropdownMenuItem(value: '7d', child: Text('7 Days')),
                    DropdownMenuItem(value: '30d', child: Text('30 Days')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      viewModel.setTimeRange(value);
                    }
                  },
                ),
              ),
              // More options menu
              PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'delete_old':
                      await _showDeleteOldDataDialog(context, viewModel);
                      break;
                    case 'reset':
                      await _showResetDataDialog(context, viewModel);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'delete_old',
                    child: Text('Delete old data'),
                  ),
                  PopupMenuItem(value: 'reset', child: Text('Reset all data')),
                ],
              ),
            ],
          ),
          body: _buildBody(context, viewModel),
          floatingActionButton: FloatingActionButton(
            onPressed: viewModel.refresh,
            child: viewModel.isLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(Icons.refresh),
            tooltip: 'Refresh Data',
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AnalyticsViewModel viewModel) {
    if (viewModel.isLoading && !viewModel.hasData) {
      return Center(child: CircularProgressIndicator());
    }

    if (viewModel.hasError && !viewModel.hasData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            SizedBox(height: 16),
            Text('Error loading data', style: TextStyle(fontSize: 18)),
            SizedBox(height: 8),
            Text(
              viewModel.errorMessage ?? 'Unknown error',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            ElevatedButton(onPressed: viewModel.refresh, child: Text('Retry')),
          ],
        ),
      );
    }

    if (!viewModel.hasData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bluetooth_disabled, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No scan data available',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Start scanning to see analytics',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dashboard Stats Cards
            _buildStatsCards(viewModel),
            SizedBox(height: 24),

            // Charts Section
            if (viewModel.scanSessions.isNotEmpty) ...[
              // Device Count Chart
              _buildChartCard(
                context: context,
                title: 'Devices Detected Over Time',
                chart: DeviceCountChart(
                  sessions: viewModel.scanSessions,
                  timeRange: viewModel.selectedTimeRange,
                ),
              ),
              SizedBox(height: 16),

              // Average RSSI Chart
              _buildChartCard(
                context: context,
                title: 'Average Signal Strength (RSSI)',
                chart: AverageRssiChart(
                  sessions: viewModel.scanSessions,
                  timeRange: viewModel.selectedTimeRange,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCards(AnalyticsViewModel viewModel) {
    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          icon: Icons.scanner,
          title: 'Total Scans',
          value: viewModel.totalScans.toString(),
          color: Colors.blue,
        ),
        _buildStatCard(
          icon: Icons.devices,
          title: 'Unique Devices',
          value: viewModel.uniqueDevices.toString(),
          color: Colors.green,
        ),
        _buildStatCard(
          icon: Icons.bluetooth_searching,
          title: 'Total Detections',
          value: viewModel.totalDetections.toString(),
          color: Colors.orange,
        ),
        _buildStatCard(
          icon: Icons.timeline,
          title: 'Avg Devices/Scan',
          value: viewModel.averageDevicesPerScan,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard({
    required BuildContext context,
    required String title,
    required Widget chart,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            SizedBox(height: 250, child: chart),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteOldDataDialog(
    BuildContext context,
    AnalyticsViewModel viewModel,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Old Data'),
        content: Text('Delete all scan data older than 30 days?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (result == true) {
      final success = await viewModel.deleteOldData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? 'Old data deleted' : 'Failed to delete data',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showResetDataDialog(
    BuildContext context,
    AnalyticsViewModel viewModel,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reset All Data'),
        content: Text(
          'This will delete all scan data. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Reset', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (result == true) {
      final success = await viewModel.resetAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'All data reset' : 'Failed to reset data'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }
}

// Device Count Chart Widget
class DeviceCountChart extends StatelessWidget {
  final List<ScanSession> sessions;
  final String timeRange;

  const DeviceCountChart({
    Key? key,
    required this.sessions,
    required this.timeRange,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return Center(child: Text('No data'));
    }

    final spots = _createSpots();
    if (spots.isEmpty) return Center(child: Text('No data'));

    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final minX = spots.first.x;
    final maxX = spots.last.x;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: maxY > 0 ? (maxY / 5).ceilToDouble() : 1,
          verticalInterval: (maxX - minX) > 0 ? (maxX - minX) / 5 : 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: (maxX - minX) > 0 ? (maxX - minX) / 5 : 1,
              getTitlesWidget: (value, meta) {
                final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                String format;
                switch (timeRange) {
                  case '24h':
                    format = 'HH:mm';
                    break;
                  case '7d':
                    format = 'EEE';
                    break;
                  case '30d':
                    format = 'MM/dd';
                    break;
                  default:
                    format = 'HH:mm';
                }
                return Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    DateFormat(format).format(date),
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: maxY > 0 ? (maxY / 5).ceilToDouble() : 1,
              reservedSize: 42,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.withOpacity(0.3)),
        ),
        minX: minX,
        maxX: maxX,
        minY: 0,
        maxY: (maxY * 1.1).ceilToDouble(),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            gradient: LinearGradient(colors: [Colors.blue, Colors.lightBlue]),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: sessions.length <= 20,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: Colors.blue,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withOpacity(0.3),
                  Colors.blue.withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipRoundedRadius: 8,
            getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
              return touchedBarSpots.map((barSpot) {
                final date = DateTime.fromMillisecondsSinceEpoch(
                  barSpot.x.toInt(),
                );
                return LineTooltipItem(
                  '${DateFormat('MM/dd HH:mm').format(date)}\n'
                  '${barSpot.y.toInt()} devices',
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  List<FlSpot> _createSpots() {
    final sortedSessions = List<ScanSession>.from(sessions)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return sortedSessions.map((session) {
      return FlSpot(
        session.timestamp.millisecondsSinceEpoch.toDouble(),
        session.deviceCount.toDouble(),
      );
    }).toList();
  }
}

// Average RSSI Chart Widget
class AverageRssiChart extends StatelessWidget {
  final List<ScanSession> sessions;
  final String timeRange;

  const AverageRssiChart({
    Key? key,
    required this.sessions,
    required this.timeRange,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return Center(child: Text('No data'));
    }

    final spots = _createSpots();
    if (spots.isEmpty) return Center(child: Text('No data'));

    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final minX = spots.first.x;
    final maxX = spots.last.x;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 10,
          verticalInterval: (maxX - minX) > 0 ? (maxX - minX) / 5 : 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: (maxX - minX) > 0 ? (maxX - minX) / 5 : 1,
              getTitlesWidget: (value, meta) {
                final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                String format;
                switch (timeRange) {
                  case '24h':
                    format = 'HH:mm';
                    break;
                  case '7d':
                    format = 'EEE';
                    break;
                  case '30d':
                    format = 'MM/dd';
                    break;
                  default:
                    format = 'HH:mm';
                }
                return Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    DateFormat(format).format(date),
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 10,
              reservedSize: 42,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.withOpacity(0.3)),
        ),
        minX: minX,
        maxX: maxX,
        minY: (minY - 10).floorToDouble(),
        maxY: (maxY + 10).ceilToDouble(),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            gradient: LinearGradient(colors: _getRssiGradientColors(spots)),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: sessions.length <= 20,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: _getRssiColor(spot.y),
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  _getRssiColor(maxY).withOpacity(0.3),
                  _getRssiColor(minY).withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipRoundedRadius: 8,
            getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
              return touchedBarSpots.map((barSpot) {
                final date = DateTime.fromMillisecondsSinceEpoch(
                  barSpot.x.toInt(),
                );
                final rssi = barSpot.y.toInt();
                final strength = _getSignalStrength(rssi);
                return LineTooltipItem(
                  '${DateFormat('MM/dd HH:mm').format(date)}\n'
                  'RSSI: $rssi dBm\n'
                  'Signal: $strength',
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: -30,
              color: Colors.green.withOpacity(0.5),
              strokeWidth: 1,
              dashArray: [5, 5],
              label: HorizontalLineLabel(
                show: true,
                labelResolver: (line) => 'Excellent',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            HorizontalLine(
              y: -50,
              color: Colors.orange.withOpacity(0.5),
              strokeWidth: 1,
              dashArray: [5, 5],
              label: HorizontalLineLabel(
                show: true,
                labelResolver: (line) => 'Good',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            HorizontalLine(
              y: -70,
              color: Colors.red.withOpacity(0.5),
              strokeWidth: 1,
              dashArray: [5, 5],
              label: HorizontalLineLabel(
                show: true,
                labelResolver: (line) => 'Weak',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _createSpots() {
    final sortedSessions = List<ScanSession>.from(sessions)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return sortedSessions.map((session) {
      return FlSpot(
        session.timestamp.millisecondsSinceEpoch.toDouble(),
        session.averageRssi,
      );
    }).toList();
  }

  Color _getRssiColor(double rssi) {
    if (rssi >= -30) return Colors.green;
    if (rssi >= -50) return Colors.lightGreen;
    if (rssi >= -70) return Colors.orange;
    return Colors.red;
  }

  List<Color> _getRssiGradientColors(List<FlSpot> spots) {
    final avgRssi =
        spots.map((s) => s.y).reduce((a, b) => a + b) / spots.length;
    return [_getRssiColor(avgRssi), _getRssiColor(avgRssi).withOpacity(0.7)];
  }

  String _getSignalStrength(int rssi) {
    if (rssi >= -30) return 'Excellent';
    if (rssi >= -50) return 'Good';
    if (rssi >= -70) return 'Fair';
    return 'Weak';
  }
}
