import 'package:cloud_firestore/cloud_firestore.dart';

/// One academic task (assignment, project, quiz, ...) owned by a student.
class TaskItem {
  const TaskItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.dueDate,
    this.description = '',
    this.subject = '',
    this.category = 'Assignment',
    this.status = 'Pending',
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
    this.attachmentUrl,
    this.attachmentPath,
    this.attachmentName,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final String subject;
  final String category;
  final String status;
  final DateTime dueDate;
  final bool isCompleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? attachmentUrl;
  final String? attachmentPath;
  final String? attachmentName;

  bool get hasAttachment => attachmentUrl != null && attachmentUrl!.isNotEmpty;

  bool get isOverdue => !isCompleted && dueDate.isBefore(DateTime.now());

  bool isDueWithin(Duration window) {
    final now = DateTime.now();
    return !isCompleted &&
        dueDate.isAfter(now) &&
        dueDate.isBefore(now.add(window));
  }

  factory TaskItem.fromMap(String id, Map<String, dynamic> data) {
    DateTime? toDate(dynamic value) => value is Timestamp ? value.toDate() : null;
    final completed = data['isCompleted'] == true;
    final statusStr = data['status']?.toString() ?? (completed ? 'Completed' : 'Pending');

    return TaskItem(
      id: id,
      userId: data['userId']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      subject: data['subject']?.toString() ?? '',
      category: data['category']?.toString() ?? 'Assignment',
      status: completed ? 'Completed' : statusStr,
      dueDate: toDate(data['dueDate']) ?? DateTime.now(),
      isCompleted: completed,
      createdAt: toDate(data['createdAt']),
      updatedAt: toDate(data['updatedAt']),
      attachmentUrl: data['attachmentUrl'] as String?,
      attachmentPath: data['attachmentPath'] as String?,
      attachmentName: data['attachmentName'] as String?,
    );
  }

  factory TaskItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return TaskItem.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }

  /// Fields written by the app. Timestamps (createdAt/updatedAt) are added by
  /// the service using server time.
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'subject': subject,
      'category': category,
      'status': isCompleted ? 'Completed' : status,
      'dueDate': Timestamp.fromDate(dueDate),
      'isCompleted': isCompleted,
      'attachmentUrl': attachmentUrl,
      'attachmentPath': attachmentPath,
      'attachmentName': attachmentName,
      // Reset whenever a task is created/edited so the optional Cloud
      // Function can send a reminder for the (new) due date.
      'reminderSent': false,
    };
  }
}
