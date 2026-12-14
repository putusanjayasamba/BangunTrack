import 'package:flutter/foundation.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';

/// State management dashboard melalui `Provider`.
class DashboardController extends ChangeNotifier {
  DashboardController(this._repository);

  final DashboardRepository _repository;
  DashboardRepository get repository => _repository;

  DashboardSnapshot? _snapshot;
  bool _isLoading = false;
  bool _isMutating = false;
  String? _loadError;
  int _loadRequestId = 0;
  bool _disposed = false;

  DashboardSnapshot? get snapshot => _snapshot;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get loadError => _loadError;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    final requestId = ++_loadRequestId;
    _isLoading = true;
    _loadError = null;
    _safeNotify();
    try {
      final snapshot = await _repository.loadDashboard();
      if (_disposed || requestId != _loadRequestId) return;
      _snapshot = snapshot;
    } catch (error) {
      if (_disposed || requestId != _loadRequestId) return;
      debugPrint('Dashboard load error: \$error');
      _loadError = 'Gagal memuat data dashboard. Silakan coba muat ulang.';
    } finally {
      if (!_disposed && requestId == _loadRequestId) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void updateSnapshot(DashboardSnapshot snapshot) {
    _snapshot = snapshot;
    _safeNotify();
  }

  Future<String?> runMutation(Future<DashboardSnapshot> Function() action) async {
    if (_isMutating || _disposed) return null;
    _isMutating = true;
    _safeNotify();
    try {
      _snapshot = await action();
      return null;
    } on StateError catch (error) {
      debugPrint('Mutation StateError: \${error.message}');
      return error.message;
    } catch (error) {
      debugPrint('Mutation error: \$error');
      return 'Terjadi kesalahan saat menyimpan data.';
    } finally {
      if (!_disposed) {
        _isMutating = false;
        _safeNotify();
      }
    }
  }
}
