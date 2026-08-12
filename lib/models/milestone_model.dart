class MilestoneItem {
  final String id;
  final String title;
  final String category;
  final int targetAgeYears;
  bool isCompleted;

  MilestoneItem({
    required this.id,
    required this.title,
    required this.category,
    required this.targetAgeYears,
    this.isCompleted = false,
  });

  factory MilestoneItem.fromJson(Map<String, dynamic> json) {
    return MilestoneItem(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      category: json['category'] ?? '',
      targetAgeYears: json['target_age_years'] ?? 1,
      isCompleted: json['is_completed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'target_age_years': targetAgeYears,
      };
}