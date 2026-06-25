import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../../models/song_model.dart';
import '../../services/storage_service.dart';
import '../../services/audio_service.dart';

class PodcastScreen extends StatefulWidget {
  const PodcastScreen({super.key});

  @override
  State<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends State<PodcastScreen> {
  List<Song> _podcasts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPodcasts();
  }

  Future<void> _loadPodcasts() async {
    final data = await StorageService().getPodcasts();
    setState(() {
      _podcasts = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Podcasts Malgaches', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : _podcasts.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _podcasts.length,
                  itemBuilder: (context, index) => _buildPodcastCard(_podcasts[index]),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.mic_none, size: 80, color: Colors.orange.withValues(alpha: 0.2)),
          const SizedBox(height: 20),
          const Text("Aucun podcast détecté", style: TextStyle(color: Colors.white54, fontSize: 18)),
          const Text("Les fichiers audio longs (>10 min) apparaîtront ici.", style: TextStyle(color: Colors.white24, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildPodcastCard(Song podcast) {
    return Card(
      color: Colors.grey.shade900.withValues(alpha: 0.5),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: QueryArtworkWidget(
            id: int.tryParse(podcast.trackId) ?? 0,
            type: ArtworkType.AUDIO,
            nullArtworkWidget: Container(color: Colors.orange.withValues(alpha: 0.1), width: 50, height: 50, child: const Icon(Icons.mic, color: Colors.orange)),
          ),
        ),
        title: Text(podcast.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        subtitle: Text(podcast.artist, style: const TextStyle(color: Colors.white54)),
        trailing: const Icon(Icons.play_circle_fill, color: Colors.orange, size: 40),
        onTap: () => AudioService().play(podcast, initialQueue: _podcasts),
      ),
    );
  }
}
