import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/task_model.dart';

class FirebaseRestService {
  final String _databaseUrl;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  FirebaseRestService({required String databaseUrl}) : _databaseUrl = databaseUrl;

  String get _baseUrl => '$_databaseUrl.json';

  Future<String?> _getIdToken() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    // Force refresh to avoid expired token (causes "Permission denied")
    return user.getIdToken(true);
  }

  String _tasksPath(String userId) => 'users/$userId/tasks';

  String _parseErrorResponse(String body) {
    try {
      final decoded = json.decode(body);
      if (decoded is Map && decoded.containsKey('error')) {
        return decoded['error'] as String;
      }
    } catch (_) {}
    return 'Request failed';
  }

  Future<List<TaskModel>> getTasks(String userId) async {
    if (_databaseUrl.isEmpty || _databaseUrl.contains('YOUR_PROJECT')) {
      return [];
    }
    final token = await _getIdToken();
    final url = '$_databaseUrl/${_tasksPath(userId)}.json${token != null ? '?auth=${Uri.encodeComponent(token)}' : ''}';

    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
        final data = response.body;
        if (data == 'null' || data.isEmpty) return [];

        final decoded = json.decode(data) as Map<String, dynamic>?;
        if (decoded == null) return [];

        return decoded.entries.map((e) {
          final map = e.value as Map<String, dynamic>;
          return TaskModel.fromJson(e.key, map);
        }).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
    return [];
  }

  Future<TaskModel?> addTask(String userId, TaskModel task) async {
    if (_databaseUrl.isEmpty || _databaseUrl.contains('YOUR_PROJECT')) {
      throw Exception(
        'Firebase Database URL not configured. Run flutterfire configure and '
        'ensure databaseURL is set in firebase_options.dart.',
      );
    }
    final token = await _getIdToken();
    if (token == null) {
      throw Exception('Not authenticated. Please sign in again.');
    }
    final url = '$_databaseUrl/${_tasksPath(userId)}.json?auth=${Uri.encodeComponent(token)}';

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(task.toJson()),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final id = decoded['name'] as String?;
      return task.copyWith(id: id);
    }
    final errorMsg = _parseErrorResponse(response.body);
    throw Exception(errorMsg);
  }

  Future<bool> updateTask(String userId, TaskModel task) async {
    if (task.id == null) return false;

    final token = await _getIdToken();
    if (token == null) throw Exception('Not authenticated.');
    final url = '$_databaseUrl/${_tasksPath(userId)}/${task.id}.json?auth=${Uri.encodeComponent(token)}';

    final response = await http.patch(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(task.toJson()),
    );
    if (response.statusCode != 200) {
      throw Exception(_parseErrorResponse(response.body));
    }
    return true;
  }

  Future<bool> toggleTaskComplete(String userId, String taskId, bool isCompleted) async {
    final token = await _getIdToken();
    if (token == null) throw Exception('Not authenticated.');
    final url = '$_databaseUrl/${_tasksPath(userId)}/$taskId.json?auth=${Uri.encodeComponent(token)}';

    final response = await http.patch(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'isCompleted': isCompleted}),
    );
    if (response.statusCode != 200) {
      throw Exception(_parseErrorResponse(response.body));
    }
    return true;
  }

  Future<bool> deleteTask(String userId, String taskId) async {
    final token = await _getIdToken();
    if (token == null) throw Exception('Not authenticated.');
    final url = '$_databaseUrl/${_tasksPath(userId)}/$taskId.json?auth=${Uri.encodeComponent(token)}';

    final response = await http.delete(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception(_parseErrorResponse(response.body));
    }
    return true;
  }
}
