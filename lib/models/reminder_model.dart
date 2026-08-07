class ReminderModel {
  final String id;
  final String userId;
  final String? childId;
  final String title;
  final String? note;
  final DateTime remindAt;
  final bool isDone;

  const ReminderModel({
    required this.id,
    required this.userId,
    this.childId,
    required this.title,
    this.note,
    required this.remindAt,
    this.isDone = false,
  });

  factory ReminderModel.fromMap(Map<String, dynamic> map) {
    return ReminderModel(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      childId: map['child_id']?.toString(),
      title: map['title'] ?? '',
      note: map['note'],
      remindAt: DateTime.parse(map['remind_at']),
      isDone: map['is_done'] ?? false,
    );
  }

  bool get isToday {
    final now = DateTime.now();
    return remindAt.year == now.year &&
        remindAt.month == now.month &&
        remindAt.day == now.day;
  }
}
