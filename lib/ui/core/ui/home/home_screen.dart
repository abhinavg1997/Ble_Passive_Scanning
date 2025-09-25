import 'package:flutter/material.dart';
import 'package:ble_passive_sensing/ui/core/ui/scan/widgets/scan_results_widget.dart';
import 'package:ble_passive_sensing/ui/core/ui/scan/view_models/scan_view_model.dart';
import 'package:ble_passive_sensing/ui/core/ui/analytics/widgets/analytics_widget.dart';
import 'package:ble_passive_sensing/ui/core/ui/setting/widgets/settings_widget.dart';
import 'package:ble_passive_sensing/data/services/ble_service.dart';
import 'package:ble_passive_sensing/data/repositories/ble_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Initialize dependencies
  late final BleService _bleService;
  late final BleRepository _bleRepository;
  late final ScanViewModel _scanViewModel;

  //TODO: Implement splash screen for loading services
  @override
  void initState() {
    super.initState();
    // Dependency injection
    _bleService = BleService();
    _bleRepository = BleRepository(_bleService);
    _scanViewModel = ScanViewModel(_bleRepository);
  }

  @override
  void dispose() {
    _scanViewModel.dispose();
    super.dispose();
  }

  // Pages for navigation
  late final List<Widget> _pages = [
    ScanResultsWidget(viewModel: _scanViewModel),
    AnalyticsWidget(scanViewModel: _scanViewModel),
    const SettingsWidget(),
  ];

  // Titles for app bar
  final List<String> _titles = ['BLE Scanner', 'Analytics', 'Settings'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        elevation: 2,
        centerTitle: true,
        actions: [
          // Show scanning indicator in app bar
          if (_selectedIndex == 0)
            ListenableBuilder(
              listenable: _scanViewModel,
              builder: (context, child) {
                if (_scanViewModel.isScanning) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bluetooth_searching_outlined),
            selectedIcon: Icon(Icons.bluetooth_searching),
            label: 'Scan',
            tooltip: 'Scan for BLE devices',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Analytics',
            tooltip: 'View device analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
            tooltip: 'App settings',
          ),
        ],
      ),
    );
  }
}
