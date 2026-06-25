import 'package:flutter/material.dart';
import '../../models/playlist_model.dart';
import '../../models/song_model.dart';
import '../../widgets/song_tile.dart';
import '../../services/storage_service.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final Playlist playlist;
  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  List<Song> _songs = [];

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  void _loadSongs() async {
    final songs = await StorageService().getSongsFromPlaylist(widget.playlist);
    setState(() {
      _songs = songs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: StorageService().playlistChangeNotifier,
        builder: (context, _, __) {
          _loadSongs(); // Rechargement automatique si une chanson est ajoutée ailleurs
          return _songs.isEmpty
              ? const Center(child: Text('Cette playlist est encore vide.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: _songs.length,
                  itemBuilder: (context, index) => SongTile(
                    song: _songs[index],
                    queue: _songs, // Permet de nexter dans la playlist
                  ),
                );
        },
      ),
    );
  }
}
