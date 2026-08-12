import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/sound_item.dart';

/// 1 kotak icon + label di grid (sesuai screenshot "baby" & "Sound Relax").
class SoundGridItem extends StatelessWidget {
  final SoundItem item;
  final VoidCallback onTap;

  const SoundGridItem({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: _buildImage(),
          ),
          const SizedBox(height: 6),
          Text(
            item.nama,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    if (item.imageUrl.isEmpty) {
      return const Icon(Icons.child_care, size: 32, color: Colors.grey);
    }
    // Kalau image dari cache lokal berupa path file, pakai Image.file/asset.
    // Kalau dari Supabase Storage berupa URL, pakai CachedNetworkImage.
    if (item.imageUrl.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: item.imageUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (_, __, ___) => const Icon(Icons.broken_image),
      );
    }
    return Image.asset(
      item.imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Icon(Icons.child_care),
    );
  }
}
