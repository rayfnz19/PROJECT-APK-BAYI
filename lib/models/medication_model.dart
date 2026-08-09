class MedicationModel {
  final String? id;
  final String childId;
  final String medicineName;
  final String dosage;
  final DateTime loggedTime;
  final String? notes;

  MedicationModel({
    this.id,
    required this.childId,
    required this.medicineName,
    required this.dosage,
    required this.loggedTime,
    this.notes,
  });

  factory MedicationModel.fromJson(Map<String, dynamic> json) {
    return MedicationModel(
      id: json['id']?.toString(),
      childId: json['child_id']?.toString() ?? '',
      medicineName: json['medicine_name']?.toString() ?? '',
      dosage: json['dosage']?.toString() ?? '',
      loggedTime: json['logged_time'] != null 
          ? DateTime.parse(json['logged_time']).toLocal() 
          : DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'child_id': childId,
      'medicine_name': medicineName,
      'dosage': dosage,
      'logged_time': loggedTime.toIso8601String(),
    };
    if (notes != null && notes!.isNotEmpty) data['notes'] = notes;
    return data;
  }
}