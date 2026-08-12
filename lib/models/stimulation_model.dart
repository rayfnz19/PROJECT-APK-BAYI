class StimulationItem {
  final String id;
  final String title;
  final String description;
  final String category;
  final int targetAgeYears;
  final String duration;
  final List<String> steps;
  final String benefits;

  StimulationItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.targetAgeYears,
    required this.duration,
    required this.steps,
    required this.benefits,
  });

  factory StimulationItem.fromJson(Map<String, dynamic> json) {
    var rawSteps = json['steps'];
    List<String> parsedSteps = [];
    if (rawSteps != null) {
      if (rawSteps is List) {
        parsedSteps = rawSteps.map((e) => e.toString()).toList();
      }
    }

    return StimulationItem(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? '',
      targetAgeYears: json['target_age_years'] ?? 1,
      duration: json['duration'] ?? '5-10 minutes',
      steps: parsedSteps,
      benefits: json['benefits'] ?? '',
    );
  }
}