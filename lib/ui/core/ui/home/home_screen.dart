import 'package:flutter/material.dart';
import 'package:ble_passive_sensing/ui/core/ui/scan/widgets/scan_results_widget.dart';
import 'package:ble_passive_sensing/ui/core/ui/scan/view_models/scan_view_model.dart';
import 'package:ble_passive_sensing/ui/core/ui/analytics/widgets/analytics_page.dart';
import 'package:ble_passive_sensing/ui/core/ui/analytics/view_models/analytics_viewmodel.dart';
import 'package:ble_passive_sensing/ui/core/ui/setting/widgets/settings_widget.dart';
import 'package:ble_passive_sensing/data/services/ble_service.dart';
import 'package:ble_passive_sensing/data/services/sqlite_service.dart';
import 'package:ble_passive_sensing/data/repositories/ble_repository.dart';
import 'package:ble_passive_sensing/data/repositories/scan_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isInitialized = false;
  String? _initError;

  // Initialize dependencies
  late final BleService _bleService;
  late final BleRepository _bleRepository;
  late final ScanViewModel _scanViewModel;
  late final SqliteService _sqliteService;
  late final ScanRepository _scanRepository;
  late final AnalyticsViewModel _analyticsViewModel;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      // Initialize BLE services
      _bleService = BleService();
      _bleRepository = BleRepository(_bleService);
      _scanViewModel = ScanViewModel(_bleRepository);

      // Initialize SQLite services
      _sqliteService = SqliteService.instance;
      await _sqliteService.database;

      // Initialize repositories
      _scanRepository = ScanRepository();

      // Initialize view models
      _analyticsViewModel = AnalyticsViewModel();

      // Link ScanViewModel with ScanRepository for saving data
      _scanViewModel.setScanRepository(_scanRepository);

      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      setState(() {
        _initError = e.toString();
        _isInitialized = true;
      });
      debugPrint('Error initializing services: $e');
    }
  }

  @override
  void dispose() {
    _scanViewModel.dispose();
    _analyticsViewModel.dispose();
    _sqliteService.close(); // Close database connection
    super.dispose();
  }

  // Pages for navigation - now using late initialization after services are ready
  List<Widget> get _pages => [
    ScanResultsWidget(viewModel: _scanViewModel),
    AnalyticsPage(),
    SettingsWidget(
      scanRepository:
          _scanRepository, // Pass repository for settings like reset data
    ),
  ];

  // Titles for app bar
  final List<String> _titles = ['BLE Scanner', 'Analytics', 'Settings'];

  @override
  Widget build(BuildContext context) {
    // Show loading screen while initializing
    if (!_isInitialized) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Initializing services...'),
            ],
          ),
        ),
      );
    }

    // Show error screen if initialization failed
    if (_initError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                SizedBox(height: 16),
                Text(
                  'Failed to initialize app',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  _initError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isInitialized = false;
                      _initError = null;
                    });
                    _initializeServices();
                  },
                  child: Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
