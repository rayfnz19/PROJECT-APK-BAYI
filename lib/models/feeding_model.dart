class FeedingModel {
  final String? id;
  final String childId;
  final String feedingType; // Contoh: 'bottle', 'breast', 'solids'
  final double? amountMl;
  final DateTime startTime;
  final String? notes;

  FeedingModel({
    this.id,
    required this.childId,
    required this.feedingType,
    this.amountMl,
    required this.startTime,
    this.notes,
  });

  factory FeedingModel.fromJson(Map<String, dynamic> json) {
    return FeedingModel(
      id: json['id']?.toString(),
      childId: json['child_id']?.toString() ?? '',
      feedingType: json['feeding_type']?.toString() ?? 'bottle',
      amountMl: json['amount_ml'] != null ? (json['amount_ml'] as num).toDouble() : null,
      startTime: json['start_time'] != null 
          ? DateTime.parse(json['start_time']).toLocal() 
          : DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'child_id': childId,
      'feeding_type': feedingType,
      'start_time': startTime.toIso8601String(),
    };
    if (amountMl != null) data['amount_ml'] = amountMl;
    if (notes != null) data['notes'] = notes;
    return data;
  }
}