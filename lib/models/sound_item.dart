/// Model generik untuk 1 item suara.
/// Dipakai baik untuk collection `baby` maupun `SoundRelax`
/// karena struktur field-nya sama persis:
/// nama (string), urutan (int), image (path/url), audio (path/url)
class SoundItem {
  final String id;
  final String nama;
  final int urutan;
  final String imageUrl;
  final String audioUrl;

  /// Rating dari user (1-6 bintang sesuai UI), disimpan lokal saja per device.
  final int rating;

  const SoundItem({
    required this.id,
    required this.nama,
    required this.urutan,
    required this.imageUrl,
    required this.audioUrl,
    this.rating = 0,
  });

  factory SoundItem.fromSupabase(Map<String, dynamic> map) {
    return SoundItem(
      id: map['id'].toString(),
      nama: map['nama'] ?? '',
      urutan: (map['urutan'] ?? 0) is int
          ? map['urutan'] ?? 0
          : int.tryParse(map['urutan'].toString()) ?? 0,
      imageUrl: map['image'] ?? '',
      audioUrl: map['audio'] ?? '',
      rating: map['rating'] ?? 0,
    );
  }

  factory SoundItem.fromCache(Map<dynamic, dynamic> map) {
    return SoundItem(
      id: map['id'].toString(),
      nama: map['nama'] ?? '',
      urutan: map['urutan'] ?? 0,
      imageUrl: map['imageUrl'] ?? '',
      audioUrl: map['audioUrl'] ?? '',
      rating: map['rating'] ?? 0,
    );
  }

  Map<String, dynamic> toCacheMap() {
    return {
      'id': id,
      'nama': nama,
      'urutan': urutan,
      'imageUrl': imageUrl,
      'audioUrl': audioUrl,
      'rating': rating,
    };
  }

  SoundItem copyWith({int? rating}) {
    return SoundItem(
      id: id,
      nama: nama,
      urutan: urutan,
      imageUrl: imageUrl,
      audioUrl: audioUrl,
      rating: rating ?? this.rating,
    );
  }
}
