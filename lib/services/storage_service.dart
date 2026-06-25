import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  late Isar _isar;
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final ValueNotifier<int> playlistChangeNotifier = ValueNotifier<int>(0);

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [SongSchema, PlaylistSchema],
      directory: dir.path,
    );

    if (await _isar.playlists.count() == 0) {
      await _createDefaultPlaylists();
    }
  }

  // --- SCANNER ---
  Future<void> scanLocalSongs() async {
    try {
      List<SongModel> deviceSongs = await _audioQuery.querySongs(
        sortType: null,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      await _isar.writeTxn(() async {
        for (var s in deviceSongs) {
          final existing = await _isar.songs.filter().urlEqualTo(s.data).findFirst();
          if (existing == null) {
            // Détection Podcast : Fichiers longs (> 10 min) ou dans un dossier "Podcast"
            bool isPod = (s.duration ?? 0) > 600000 || (s.data.toLowerCase().contains('podcast')); 

            final newSong = Song.create(
              trackId: s.id.toString(),
              title: s.title,
              artist: s.artist ?? "Artiste Inconnu",
              url: s.data,
              coverUrl: "",
              isPodcast: isPod,
              durationMs: s.duration ?? 0,
            );
            await _isar.songs.put(newSong);
          }
        }
      });
      playlistChangeNotifier.value++;
    } catch (e) {
      debugPrint("Erreur lors du scan : $e");
    }
  }

  // --- RÉCUPÉRATION THÉMATIQUE (Le Cœur du Thème) ---
  
  // 1. Musique uniquement (But Lecture)
  Future<List<Song>> getAllSongs() async => await _isar.songs.where().filter().isPodcastEqualTo(false).findAll();
  
  // 2. Podcasts uniquement (But Podcast)
  Future<List<Song>> getPodcasts() async => await _isar.songs.where().filter().isPodcastEqualTo(true).findAll();

  // 3. Découvertes (But Découvertes)
  Future<List<Song>> getRecentlyAdded() async => await _isar.songs.where().sortByTrackIdDesc().limit(15).findAll();
  
  Future<List<Song>> getFavorites() async => await _isar.songs.where().filter().isFavoriteEqualTo(true).findAll();

  // 4. SMART PLAYLISTS (Pro)
  Future<List<Song>> getMostPlayed() async => await _isar.songs.where().sortByPlayCountDesc().limit(10).findAll();
  
  Future<List<Song>> getNeverPlayed() async => await _isar.songs.where().filter().playCountEqualTo(0).isPodcastEqualTo(false).limit(10).findAll();

  // --- GESTION ÉTATS ---
  Future<void> toggleFavorite(Song song) async {
    await _isar.writeTxn(() async {
      song.isFavorite = !song.isFavorite;
      await _isar.songs.put(song);
    });
    playlistChangeNotifier.value++;
  }

  Future<void> incrementPlayCount(Song song) async {
    await _isar.writeTxn(() async {
      song.playCount++;
      song.listenedAt = DateTime.now();
      await _isar.songs.put(song);
    });
  }

  Future<void> updateLastPosition(Song song, int position) async {
    await _isar.writeTxn(() async {
      song.lastPosition = position;
      await _isar.songs.put(song);
    });
  }

  // ✅ ANALYSE PAR GENRES MALGACHES
  Future<Map<String, List<Song>>> getSongsByGenre() async {
    final songs = await getAllSongs();
    final Map<String, List<Song>> genres = {};
    for (var s in songs) {
      String g = "Variété Mada";
      String txt = (s.title + s.artist).toLowerCase();
      if (txt.contains("salegy") || txt.contains("wawa") || txt.contains("vaiavy")) g = "⚡ Salegy";
      else if (txt.contains("kilalaky") || txt.contains("barinjaka")) g = "🇲🇬 Kilalaky";
      else if (txt.contains("tsapiky")) g = "🔥 Tsapiky";
      else if (txt.contains("reggae")) g = "🎵 Reggae Mada";
      else if (txt.contains("afro")) g = "🥁 Afrobeat";
      
      if (!genres.containsKey(g)) genres[g] = [];
      genres[g]!.add(s);
    }
    return genres;
  }

  // --- PLAYLISTS ---
  Future<void> _createDefaultPlaylists() async {
    await _isar.writeTxn(() async {
      await _isar.playlists.putAll([
        Playlist()..name = "Ambiance Fête",
        Playlist()..name = "Douceur Mada"
      ]);
    });
  }

  Future<List<Playlist>> getAllPlaylists() async => await _isar.playlists.where().findAll();

  Future<void> addSongToPlaylist(Playlist playlist, Song song) async {
    await _isar.writeTxn(() async {
      await _isar.songs.put(song);
      playlist.songs.add(song);
      await playlist.songs.save();
    });
    playlistChangeNotifier.value++;
  }

  Future<void> deletePlaylist(Playlist playlist) async {
    await _isar.writeTxn(() async {
      await _isar.playlists.delete(playlist.id);
    });
    playlistChangeNotifier.value++;
  }

  Future<List<Song>> getSongsFromPlaylist(Playlist playlist) async {
    await playlist.songs.load();
    return playlist.songs.toList();
  }

  Future<void> createCustomPlaylist(String name) async {
    await _isar.writeTxn(() async {
      await _isar.playlists.put(Playlist()..name = name);
    });
    playlistChangeNotifier.value++;
  }
}
