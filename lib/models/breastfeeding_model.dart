class BreastfeedingModel {
  final String? id;
  final String childId;
  final String side; // Contoh: 'Left', 'Right', 'Both'
  final int durationMinutes;
  final DateTime loggedTime;
  final String? notes;

  BreastfeedingModel({
    this.id,
    required this.childId,
    required this.side,
    required this.durationMinutes,
    required this.loggedTime,
    this.notes,
  });

  factory BreastfeedingModel.fromJson(Map<String, dynamic> json) {
    return BreastfeedingModel(
      id: json['id']?.toString(),
      childId: json['child_id']?.toString() ?? '',
      side: json['side']?.toString() ?? 'Left',
      durationMinutes: json['duration_minutes'] != null ? (json['duration_minutes'] as num).toInt() : 10,
      loggedTime: json['logged_time'] != null 
          ? DateTime.parse(json['logged_time']).toLocal() 
          : DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'child_id': childId,
      'side': side,
      'duration_minutes': durationMinutes,
      'logged_time': loggedTime.toIso8601String(),
    };
    if (notes != null && notes!.isNotEmpty) data['notes'] = notes;
    return data;
  }
}