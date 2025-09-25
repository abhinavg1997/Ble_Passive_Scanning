import 'package:flutter/material.dart';
import 'package:ble_passive_sensing/ui/core/ui/scan/view_models/scan_view_model.dart';

class ScanResultsWidget extends StatelessWidget {
  final ScanViewModel viewModel;

  const ScanResultsWidget({Key? key, required this.viewModel})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, child) {
        return Column(
          children: [
            // Control buttons
            _buildControlButtons(context),

            // Error message if any
            if (viewModel.errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8.0),
                color: Colors.red.shade100,
                child: Text(
                  viewModel.errorMessage!,
                  style: TextStyle(color: Colors.red.shade900),
                ),
              ),

            // Scanning indicator
            if (viewModel.isScanning) const LinearProgressIndicator(),

            // Results table
            Expanded(child: _buildResultsTable(context)),
          ],
        );
      },
    );
  }

  Widget _buildControlButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ElevatedButton.icon(
            onPressed: viewModel.isScanning
                ? null
                : () =>
                      viewModel.startScan(timeout: const Duration(seconds: 30)),
            icon: const Icon(Icons.bluetooth_searching),
            label: const Text('Start Scan'),
          ),
          ElevatedButton.icon(
            onPressed: viewModel.isScanning ? viewModel.stopScan : null,
            icon: const Icon(Icons.stop),
            label: const Text('Stop Scan'),
          ),
          ElevatedButton.icon(
            onPressed: viewModel.devices.isEmpty
                ? null
                : viewModel.clearDevices,
            icon: const Icon(Icons.clear_all),
            label: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsTable(BuildContext context) {
    if (viewModel.devices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bluetooth_disabled,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              viewModel.isScanning
                  ? 'Scanning for devices...'
                  : 'No devices found',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: Colors.grey.shade600),
            ),
            if (!viewModel.isScanning) ...[
              const SizedBox(height: 8),
              Text(
                'Tap "Start Scan" to search for nearby devices',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade500),
              ),
            ],
          ],
        ),
      );
    }

    // Display devices in a table
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(
              Theme.of(context).primaryColor.withOpacity(0.1),
            ),
            columns: const [
              DataColumn(
                label: Text(
                  'Device Name',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Signal Strength',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Device ID',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows: viewModel.devices.map((device) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      device.name ?? 'Unknown Device',
                      style: TextStyle(
                        fontWeight: device.name != null
                            ? FontWeight.normal
                            : FontWeight.w300,
                      ),
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        _buildSignalStrengthIndicator(device.rssi),
                        const SizedBox(width: 8),
                        Text('${device.rssi ?? "--"} dBm'),
                      ],
                    ),
                  ),
                  DataCell(
                    Text(
                      device.deviceId,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // THIS IS A DUMMY IMPLEMENTATION GENERATED BY CHATGPT
  Widget _buildSignalStrengthIndicator(int? rssi) {
    if (rssi == null) {
      return const Icon(Icons.signal_cellular_null, size: 16);
    }

    IconData icon;
    Color color;

    if (rssi > -50) {
      icon = Icons.signal_cellular_4_bar;
      color = Colors.green;
    } else if (rssi > -70) {
      icon = Icons.signal_cellular_alt_2_bar;
      color = Colors.orange;
    } else if (rssi > -90) {
      icon = Icons.signal_cellular_alt_1_bar;
      color = Colors.deepOrange;
    } else {
      icon = Icons.signal_cellular_0_bar;
      color = Colors.red;
    }

    return Icon(icon, size: 16, color: color);
  }
}
