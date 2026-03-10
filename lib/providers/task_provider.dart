import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/task_model.dart';
import '../services/firebase_rest_service.dart';
import 'auth_provider.dart';

class TaskProvider with ChangeNotifier {
  AuthProvider _authProvider;
  final FirebaseRestService _restService;
  List<TaskModel> _previousTasks = [];
  String? _lastUserId; // Track to refetch only when user changes

  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<TaskModel> get tasks => List.unmodifiable(_tasks);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  TaskProvider({required AuthProvider authProvider, TaskProvider? previous})
      : _authProvider = authProvider,
        _restService = FirebaseRestService(
          databaseUrl: DefaultFirebaseOptions.currentPlatform.databaseURL ?? '',
        ) {
    _previousTasks = previous?.tasks ?? [];
    _lastUserId = _authProvider.user?.uid;
    if (_authProvider.user != null) {
      fetchTasks();
    }
    // Listen to auth state so we refetch when user changes (e.g. sign out → sign in with different email)
    authProvider.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final newUid = _authProvider.user?.uid;
    // Only act when user uid actually changes (sign in, sign out, or switch account)
    if (newUid == _lastUserId) return;
    _lastUserId = newUid;

    if (newUid == null) {
      _tasks = [];
      _previousTasks = [];
      notifyListeners();
    } else {
      _tasks = [];
      _previousTasks = [];
      notifyListeners();
      fetchTasks();
    }
  }

  void updateAuth(AuthProvider auth) {
    if (_authProvider.user?.uid == auth.user?.uid) return;
    _authProvider.removeListener(_onAuthChanged);
    _authProvider = auth;
    _authProvider.addListener(_onAuthChanged);
    _lastUserId = auth.user?.uid;
    if (auth.user != null) {
      _tasks = [];
      _previousTasks = [];
      notifyListeners();
      fetchTasks();
    } else {
      _tasks = [];
      _previousTasks = [];
      notifyListeners();
    }
  }

  String? get _userId => _authProvider.user?.uid;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _clearError();
    notifyListeners();
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> fetchTasks() async {
    final uid = _userId;
    if (uid == null) return;

    _clearError();
    _setLoading(true);
    try {
      _tasks = await _restService.getTasks(uid);
    } catch (e) {
      _setError('Failed to load tasks');
      _tasks = _previousTasks;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> addTask(TaskModel task) async {
    final uid = _userId;
    if (uid == null) return false;

    _clearError();
    try {
      final added = await _restService.addTask(uid, task);
      if (added != null) {
        _tasks.insert(0, added);
        notifyListeners();
        return true;
      }
      _setError('Failed to add task');
      return false;
    } catch (e) {
      final msg = e is Exception ? e.toString().replaceFirst('Exception: ', '') : 'Failed to add task';
      _setError(msg);
      return false;
    }
  }

  Future<bool> updateTask(TaskModel task) async {
    final uid = _userId;
    if (uid == null || task.id == null) return false;

    _clearError();
    try {
      final success = await _restService.updateTask(uid, task);
      if (success) {
        final idx = _tasks.indexWhere((t) => t.id == task.id);
        if (idx >= 0) _tasks[idx] = task;
        notifyListeners();
        return true;
      }
      _setError('Failed to update task');
      return false;
    } catch (e) {
      _setError('Failed to update task');
      return false;
    }
  }

  Future<bool> toggleComplete(TaskModel task) async {
    final uid = _userId;
    if (uid == null || task.id == null) return false;

    _clearError();
    final newState = !task.isCompleted;
    try {
      final success = await _restService.toggleTaskComplete(uid, task.id!, newState);
      if (success) {
        final idx = _tasks.indexWhere((t) => t.id == task.id);
        if (idx >= 0) _tasks[idx] = task.copyWith(isCompleted: newState);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError('Failed to update task');
      return false;
    }
  }

  Future<bool> deleteTask(TaskModel task) async {
    final uid = _userId;
    if (uid == null || task.id == null) return false;

    _clearError();
    try {
      final success = await _restService.deleteTask(uid, task.id!);
      if (success) {
        _tasks.removeWhere((t) => t.id == task.id);
        notifyListeners();
        return true;
      }
      _setError('Failed to delete task');
      return false;
    } catch (e) {
      _setError('Failed to delete task');
      return false;
    }
  }
}
