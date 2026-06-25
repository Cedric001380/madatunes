import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/song_model.dart';

class SearchService {
  static final YoutubeExplode _yt = YoutubeExplode();

  static Future<List<Song>> searchOnline(String query) async {
    if (query.isEmpty) return [];
    try {
      final searchList = await _yt.search.search("$query music malgache", filter: TypeFilters.video);
      return searchList.take(15).map((video) {
        return Song.create(
          trackId: video.id.value,
          title: video.title,
          artist: video.author,
          url: "https://www.youtube.com/watch?v=${video.id.value}",
          coverUrl: video.thumbnails.highResUrl,
          isStream: true,
        );
      }).toList();
    } catch (e) {
      debugPrint("Erreur recherche: $e");
      return [];
    }
  }

  static Future<String?> getStreamUrl(String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      
      // On cherche un flux audio simple et robuste
      final audioStream = manifest.audioOnly.firstWhere(
        (s) => s.container.name == 'm4a', 
        orElse: () => manifest.audioOnly.withHighestBitrate()
      );
      
      return audioStream.url.toString();
    } catch (e) {
      debugPrint("Erreur YouTube Explode: $e");
      return null;
    }
  }
}
