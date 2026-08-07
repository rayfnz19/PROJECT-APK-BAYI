class SleepModel {
  final String? id;
  final String childId;
  final DateTime startTime;
  final DateTime? endTime;
  final String? notes;

  SleepModel({
    this.id,
    required this.childId,
    required this.startTime,
    this.endTime,
    this.notes,
  });

  // Konversi dari JSON (Supabase) ke Object Dart
  factory SleepModel.fromJson(Map<String, dynamic> json) {
    return SleepModel(
      id: json['id']?.toString(),
      childId: json['child_id']?.toString() ?? '',
      startTime: json['start_time'] != null 
          ? DateTime.parse(json['start_time']).toLocal() 
          : DateTime.now(),
      endTime: json['end_time'] != null 
          ? DateTime.parse(json['end_time']).toLocal() 
          : null,
      notes: json['notes']?.toString(),
    );
  }

  // Konversi dari Object Dart ke JSON (Supabase)
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'child_id': childId,
      'start_time': startTime.toIso8601String(),
    };
    if (endTime != null) {
      data['end_time'] = endTime!.toIso8601String();
    }
    if (notes != null) {
      data['notes'] = notes;
    }
    return data;
  }
}