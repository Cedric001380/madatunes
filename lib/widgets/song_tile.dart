import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../models/song_model.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final List<Song>? queue;
  const SongTile({super.key, required this.song, this.queue});

  void _showPlaylistSelector(BuildContext context) async {
    final playlists = await StorageService().getAllPlaylists();
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ajouter à une playlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: playlists.length,
                itemBuilder: (context, index) {
                  final playlist = playlists[index];
                  return ListTile(
                    leading: const Icon(Icons.playlist_add, color: Colors.orange),
                    title: Text(playlist.name),
                    onTap: () async {
                      await StorageService().addSongToPlaylist(playlist, song);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ajouté à ${playlist.name}')));
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade900.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: () => AudioService().play(song, initialQueue: queue),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: song.url.startsWith('http') 
            ? Image.network(song.coverUrl, width: 55, height: 55, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildPlaceholder())
            : QueryArtworkWidget(
                id: int.tryParse(song.trackId) ?? 0,
                type: ArtworkType.AUDIO,
                nullArtworkWidget: _buildPlaceholder(),
              ),
        ),
        title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(song.isFavorite ? Icons.favorite : Icons.favorite_border, color: song.isFavorite ? Colors.orange : Colors.grey, size: 20),
              onPressed: () => StorageService().toggleFavorite(song),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.grey),
              onPressed: () => _showPlaylistSelector(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 55, height: 55,
      color: Colors.grey.shade800,
      child: const Icon(Icons.music_note, color: Colors.orange),
    );
  }
}
