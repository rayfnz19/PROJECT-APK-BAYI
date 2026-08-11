factory TimelineEvent.fromMap(Map<String, dynamic> map, String categoryType) {
    // 1. Ambil waktu dari berbagai kemungkinan nama kolom di database
    final dateStr = map['logged_time'] ?? 
                    map['start_time'] ?? 
                    map['created_at'] ?? 
                    map['started_at'] ?? 
                    map['date'] ?? 
                    map['timestamp'];
                    
    final DateTime dt = dateStr != null 
        ? (DateTime.tryParse(dateStr.toString()) ?? DateTime.now()) 
        : DateTime.now();
    
    final String formattedTime = "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";

    // 2. Tentukan title dan subtitle berdasarkan kategorinya
    String title = map['title'] ?? map['name'] ?? '$categoryType Log';
    String subtitle = map['notes'] ?? map['description'] ?? '';

    if (categoryType == 'Feeding') {
      title = map['feeding_type'] ?? map['food_type'] ?? 'Feeding';
      subtitle = map['amount_ml'] != null ? '${map['amount_ml']} ml - ${map['notes'] ?? ''}' : (map['notes'] ?? '');
    } else if (categoryType == 'Breastfeeding') {
      title = 'Breastfeeding (${map['side'] ?? 'Both'})';
      subtitle = map['duration_minutes'] != null ? '${map['duration_minutes']} mins' : (map['notes'] ?? '');
    } else if (categoryType == 'Sleep') {
      title = 'Sleep';
      subtitle = map['duration_minutes'] != null ? '${map['duration_minutes']} mins - ${map['notes'] ?? ''}' : (map['notes'] ?? '');
    } else if (categoryType == 'Diaper') {
      title = 'Diaper (${map['status'] ?? map['condition'] ?? 'Wet/Dirty'})';
      subtitle = map['notes'] ?? '';
    } else if (categoryType == 'Medication') {
      title = map['medicine_name'] ?? map['name'] ?? 'Medication';
      subtitle = map['dosage'] != null ? '${map['dosage']} - ${map['notes'] ?? ''}' : (map['notes'] ?? '');
    } else if (categoryType == 'Growth') {
      title = 'Growth Update';
      subtitle = 'Weight: ${map['weight'] ?? '-'} kg, Height: ${map['height'] ?? '-'} cm';
    }

    return TimelineEvent(
      id: map['id']?.toString() ?? '',
      childId: map['child_id']?.toString() ?? '',
      title: title,
      subtitle: subtitle,
      category: categoryType,
      time: formattedTime,
      date: dt,
    );
  }