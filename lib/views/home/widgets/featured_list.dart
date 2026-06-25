import 'package:flutter/material.dart';
import '../../../models/song_model.dart';
import '../../../services/audio_service.dart';

class FeaturedList extends StatelessWidget {
  final List<Song> songs;
  const FeaturedList({super.key, required this.songs});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(16),
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return GestureDetector(
            onTap: () => AudioService().play(song),
            child: Container(
              width: 140,
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(song.coverUrl, width: 140, height: 110, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  Text(song.title, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(song.artist, maxLines: 1, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}