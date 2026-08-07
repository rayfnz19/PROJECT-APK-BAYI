class ChildModel {
  final String id;
  final String parentId;
  final String name;
  final DateTime? birthDate;
  final String? gender; // 'L' or 'P'

  const ChildModel({
    required this.id,
    required this.parentId,
    required this.name,
    this.birthDate,
    this.gender,
  });

  factory ChildModel.fromMap(Map<String, dynamic> map) {
    return ChildModel(
      id: map['id'].toString(),
      parentId: map['parent_id'].toString(),
      name: map['name'] ?? '',
      birthDate:
          map['birth_date'] != null ? DateTime.tryParse(map['birth_date']) : null,
      gender: map['gender'],
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'parent_id': parentId,
      'name': name,
      'birth_date': birthDate?.toIso8601String(),
      'gender': gender,
    };
  }

  /// Age in a friendly format ("3 months", "1 year 2 months", etc.)
  String get ageLabel {
    if (birthDate == null) return '-';
    final now = DateTime.now();
    int months = (now.year - birthDate!.year) * 12 + (now.month - birthDate!.month);
    if (now.day < birthDate!.day) months--;
    if (months < 1) return 'Newborn';
    if (months < 12) return '$months months';
    final years = months ~/ 12;
    final remMonths = months % 12;
    if (remMonths == 0) return '$years years';
    return '$years years $remMonths months';
  }
}
