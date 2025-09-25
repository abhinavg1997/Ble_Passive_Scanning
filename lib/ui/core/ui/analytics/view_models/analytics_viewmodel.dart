import 'package:flutter/foundation.dart';
import '/domain/models/scan/scan_session.dart';
import '/data/repositories/scan_repository.dart';

enum LoadingState { idle, loading, loaded, error }

class AnalyticsViewModel extends ChangeNotifier {
  final ScanRepository _repository = ScanRepository();

  // State variables
  LoadingState _loadingState = LoadingState.idle;
  List<ScanSession> _scanSessions = [];
  Map<String, int> _dashboardStats = {};
  String _selectedTimeRange = '24h';
  String? _errorMessage;

  // Getters
  LoadingState get loadingState => _loadingState;
  List<ScanSession> get scanSessions => _scanSessions;
  Map<String, int> get dashboardStats => _dashboardStats;
  String get selectedTimeRange => _selectedTimeRange;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _loadingState == LoadingState.loading;
  bool get hasError => _loadingState == LoadingState.error;
  bool get hasData => _scanSessions.isNotEmpty || _dashboardStats.isNotEmpty;

  // Computed properties
  String get averageDevicesPerScan {
    final sessions = _dashboardStats['sessions'] ?? 0;
    final total = _dashboardStats['totalScans'] ?? 0;
    if (sessions == 0) return '0';
    return (total / sessions).toStringAsFixed(1);
  }

  int get totalScans => _dashboardStats['sessions'] ?? 0;
  int get uniqueDevices => _dashboardStats['uniqueDevices'] ?? 0;
  int get totalDetections => _dashboardStats['totalScans'] ?? 0;

  // Constructor - load data on initialization
  AnalyticsViewModel() {
    loadData();
  }

  // Set time range and reload data
  void setTimeRange(String timeRange) {
    if (_selectedTimeRange != timeRange) {
      _selectedTimeRange = timeRange;
      notifyListeners();
      loadData();
    }
  }

  // Get start date based on selected time range
  DateTime _getStartDate() {
    switch (_selectedTimeRange) {
      case '24h':
        return DateTime.now().subtract(Duration(hours: 24));
      case '7d':
        return DateTime.now().subtract(Duration(days: 7));
      case '30d':
        return DateTime.now().subtract(Duration(days: 30));
      default:
        return DateTime.now().subtract(Duration(hours: 24));
    }
  }

  // Main data loading function
  Future<void> loadData() async {
    _setLoadingState(LoadingState.loading);
    _errorMessage = null;

    try {
      // Load dashboard stats
      final stats = await _repository.getDashboardStats();

      // Load sessions based on time range
      final sessions = await _repository.getSessionsInRange(
        start: _getStartDate(),
        end: DateTime.now(),
      );

      _dashboardStats = stats;
      _scanSessions = sessions;
      _setLoadingState(LoadingState.loaded);

      debugPrint('AnalyticsViewModel: Loaded ${sessions.length} sessions');
    } catch (e, stackTrace) {
      _errorMessage = e.toString();
      _setLoadingState(LoadingState.error);
      debugPrint('AnalyticsViewModel: Error loading data: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // Refresh data (same as load but can be called from UI)
  Future<void> refresh() async {
    await loadData();
  }

  // Load more sessions (for pagination if needed)
  Future<void> loadMoreSessions({int limit = 20, int offset = 0}) async {
    try {
      final moreSessions = await _repository.getSessionsPaginated(
        limit: limit,
        offset: offset,
      );

      _scanSessions.addAll(moreSessions);
      notifyListeners();
    } catch (e) {
      debugPrint('AnalyticsViewModel: Error loading more sessions: $e');
    }
  }

  // Delete old data (data retention)
  Future<bool> deleteOldData({int daysToKeep = 30}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
      final deletedCount = await _repository.deleteScansOlderThan(cutoffDate);

      if (deletedCount > 0) {
        await loadData(); // Reload data after deletion
      }

      debugPrint('AnalyticsViewModel: Deleted $deletedCount old sessions');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete old data: $e';
      notifyListeners();
      return false;
    }
  }

  // Reset all data
  Future<bool> resetAllData() async {
    try {
      await _repository.resetAllData();

      // Clear local data
      _scanSessions = [];
      _dashboardStats = {};
      notifyListeners();

      debugPrint('AnalyticsViewModel: All data reset');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to reset data: $e';
      notifyListeners();
      return false;
    }
  }

  // Private helper to set loading state
  void _setLoadingState(LoadingState state) {
    _loadingState = state;
    notifyListeners();
  }

  @override
  void dispose() {
    // Clean up if needed
    super.dispose();
  }
}
