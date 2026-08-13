class GrowthModel {
  final String id;
  final String childId;
  final double weight;
  final double height;
  final double headCircumference;
  final DateTime recordedAt;
  final String? notes;

  GrowthModel({
    required this.id,
    required this.childId,
    required this.weight,
    required this.height,
    required this.headCircumference,
    required this.recordedAt,
    this.notes,
  });

  factory GrowthModel.fromJson(Map<String, dynamic> json) {
    // Helper untukparsing angka dari text/numeric di supabase
    double parseVal(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      // Bersihkan string jika ada satuan seperti '45.0 cm' -> jadi 45.0
      final cleaned = val.toString().replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleaned) ?? 0.0;
    }

    return GrowthModel(
      id: json['id'].toString(),
      childId: json['child_id'].toString(),
      weight: parseVal(json['weight_kg'] ?? json['weight']), // Sesuaikan jika kolom weight Anda bernama weight_kg
      height: parseVal(json['height_cm'] ?? json['height']), // Sesuaikan jika kolom height Anda bernama height_cm
      headCircumference: parseVal(json['head_circumference_cm']),
      recordedAt: DateTime.parse(json['logged_date'] ?? json['created_at']),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'child_id': childId,
      'weight_kg': weight, // Sesuaikan dengan kolom Supabase Anda
      'height_cm': height, // Sesuaikan dengan kolom Supabase Anda
      'head_circumference_cm': headCircumference,
      'logged_date': recordedAt.toIso8601String(),
      'notes': notes,
    };
  }
}