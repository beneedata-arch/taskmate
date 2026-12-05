import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/task_item.dart';
import 'storage_service.dart';

/// Create / read / update / delete operations for the signed-in student's
/// tasks in Cloud Firestore (collection: `tasks`).
class TaskService {
  TaskService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    StorageService? storage,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _storage = storage ?? StorageService();

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final StorageService _storage;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('tasks');

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in.');
    return user.uid;
  }

  /// Creates a new document id without writing anything yet. Needed so an
  /// attachment can be uploaded under the task's id before the task is saved.
  String newId() => _col.doc().id;

  String get currentUserId => _uid;

  /// Real-time stream of the current user's tasks, soonest deadline first.
  /// Sorting happens on the device so no composite Firestore index is needed.
  Stream<List<TaskItem>> watchTasks() {
    return _col.where('userId', isEqualTo: _uid).snapshots().map((snapshot) {
      final tasks = snapshot.docs.map(TaskItem.fromDoc).toList();
      tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return tasks;
    });
  }

  Stream<TaskItem?> watchTask(String id) {
    return _col
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists ? TaskItem.fromDoc(doc) : null);
  }

  Future<void> addTask(TaskItem task) {
    return _col.doc(task.id).set({
      ...task.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateTask(TaskItem task) {
    return _col.doc(task.id).update({
      ...task.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setCompleted(String id, bool completed) {
    return _col.doc(id).update({
      'isCompleted': completed,
      'status': completed ? 'Completed' : 'Pending',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setStatus(String id, String status) {
    final completed = status == 'Completed';
    return _col.doc(id).update({
      'status': status,
      'isCompleted': completed,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTask(TaskItem task) {
    final path = task.attachmentPath;
    if (path != null && path.isNotEmpty) {
      unawaited(_storage.delete(path).catchError((Object _) {}));
    }
    return _col.doc(task.id).delete();
  }
}
