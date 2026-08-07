class DiaperModel {
  final String? id;
  final String childId;
  final String diaperStatus; // Contoh: 'wet', 'dirty', 'mixed'
  final DateTime changedAt;
  final String? notes;

  DiaperModel({
    this.id,
    required this.childId,
    required this.diaperStatus,
    required this.changedAt,
    this.notes,
  });

  // Konversi dari JSON (Supabase) ke Object Dart
  factory DiaperModel.fromJson(Map<String, dynamic> json) {
    return DiaperModel(
      id: json['id']?.toString(),
      childId: json['child_id']?.toString() ?? '',
      diaperStatus: json['diaper_status']?.toString() ?? 'wet',
      changedAt: json['changed_at'] != null 
          ? DateTime.parse(json['changed_at']).toLocal() 
          : DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }

  // Konversi dari Object Dart ke JSON (Supabase)
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'child_id': childId,
      'diaper_status': diaperStatus,
      'changed_at': changedAt.toIso8601String(),
    };
    if (notes != null) {
      data['notes'] = notes;
    }
    return data;
  }
}