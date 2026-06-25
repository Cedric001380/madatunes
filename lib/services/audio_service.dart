import 'package:flutter/material.dart';
import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/song_model.dart';
import 'storage_service.dart';
import 'search_service.dart';
import 'remote_sync_service.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  
  final ValueNotifier<Song?> currentSongNotifier = ValueNotifier<Song?>(null);
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isBufferingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<Duration> positionNotifier = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> durationNotifier = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<List<Song>> queueNotifier = ValueNotifier<List<Song>>([]);
  final ValueNotifier<String> lyricsNotifier = ValueNotifier<String>("");
  final ValueNotifier<bool> isShuffleNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<LoopMode> loopModeNotifier = ValueNotifier<LoopMode>(LoopMode.off);
  final ValueNotifier<double> speedNotifier = ValueNotifier<double>(1.0);
  
  Timer? _sleepTimer;
  final ValueNotifier<int?> sleepTimerNotifier = ValueNotifier<int?>(null);

  void init() {
    _audioPlayer.playerStateStream.listen((state) {
      isPlayingNotifier.value = state.playing;
      isBufferingNotifier.value = state.processingState == ProcessingState.buffering || 
                                  state.processingState == ProcessingState.loading;
      
      if (state.processingState == ProcessingState.completed) next();
    });

    _audioPlayer.positionStream.listen((pos) => positionNotifier.value = pos);
    _audioPlayer.durationStream.listen((dur) => durationNotifier.value = dur ?? Duration.zero);
  }

  Future<void> play(Song song, {List<Song>? initialQueue}) async {
    try {
      isBufferingNotifier.value = true;
      currentSongNotifier.value = song;
      if (initialQueue != null) queueNotifier.value = initialQueue;

      // Nettoyage complet avant lecture
      await _audioPlayer.stop();
      positionNotifier.value = Duration.zero;

      AudioSource source;
      
      if (song.isStream || song.url.startsWith('http')) {
        String? streamUrl = await SearchService.getStreamUrl(song.trackId);
        
        if (streamUrl == null) {
          isBufferingNotifier.value = false;
          return;
        }

        source = AudioSource.uri(
          Uri.parse(streamUrl),
          // ✅ HEADERS CRITIQUES POUR ANDROID 11
          headers: {
            'User-Agent': 'Mozilla/5.0 (Linux; Android 11; OPPO A9 2020) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/90.0.4430.91 Mobile Safari/537.36',
            'Referer': 'https://www.youtube.com/',
            'Origin': 'https://www.youtube.com/',
          },
          tag: MediaItem(
            id: song.trackId,
            album: "MadaTunes Online",
            title: song.title,
            artist: song.artist,
            artUri: song.coverUrl.isNotEmpty ? Uri.parse(song.coverUrl) : null,
          ),
        );
      } else {
        source = AudioSource.uri(
          Uri.parse('file://${song.url}'),
          tag: MediaItem(id: song.trackId, album: "Ma Musique", title: song.title, artist: song.artist),
        );
      }

      // On attend un peu plus pour le buffering sur mobile
      await _audioPlayer.setAudioSource(source, preload: true);
      
      if (song.lastPosition > 0) {
        await _audioPlayer.seek(Duration(milliseconds: song.lastPosition));
      }

      await _audioPlayer.play();
      fetchLyrics(song.title, song.artist);

    } catch (e) {
      debugPrint("ERREUR LECTURE : $e");
      isBufferingNotifier.value = false;
    }
  }

  // Fonctions de base (next, previous, etc...)
  Future<void> next() async {
    final queue = queueNotifier.value;
    final current = currentSongNotifier.value;
    if (queue.isEmpty || current == null) return;
    int idx = queue.indexWhere((s) => s.trackId == current.trackId);
    if (idx != -1 && idx < queue.length - 1) play(queue[idx + 1]);
  }

  Future<void> previous() async {
    final queue = queueNotifier.value;
    final current = currentSongNotifier.value;
    if (queue.isEmpty || current == null) return;
    int idx = queue.indexWhere((s) => s.trackId == current.trackId);
    if (idx > 0) play(queue[idx - 1]);
  }

  Future<void> jumpToIndex(int index) async {
    if (index >= 0 && index < queueNotifier.value.length) play(queueNotifier.value[index]);
  }

  void toggleShuffle() {
    isShuffleNotifier.value = !isShuffleNotifier.value;
    if (isShuffleNotifier.value) {
      final newList = List<Song>.from(queueNotifier.value)..shuffle();
      queueNotifier.value = newList;
    }
  }

  void toggleLoop() {
    final nextMode = loopModeNotifier.value == LoopMode.off ? LoopMode.one : (loopModeNotifier.value == LoopMode.one ? LoopMode.all : LoopMode.off);
    loopModeNotifier.value = nextMode;
    _audioPlayer.setLoopMode(nextMode);
  }

  void removeFromQueue(int index) {
    final newList = List<Song>.from(queueNotifier.value)..removeAt(index);
    queueNotifier.value = newList;
  }

  Future<void> setSpeed(double s) async {
    await _audioPlayer.setSpeed(s);
    speedNotifier.value = s;
  }
  double get speed => _audioPlayer.speed;

  void setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    if (minutes == 0) {
      sleepTimerNotifier.value = null;
      return;
    }
    sleepTimerNotifier.value = minutes;
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      pause();
      sleepTimerNotifier.value = null;
    });
  }

  Future<void> setPitch(double p) async => await _audioPlayer.setPitch(p);
  double get pitch => _audioPlayer.pitch;
  Future<void> pause() async => await _audioPlayer.pause();
  Future<void> resume() async => await _audioPlayer.play();
  Future<void> stop() async {
    await _audioPlayer.stop();
    currentSongNotifier.value = null;
  }
  Future<void> seek(Duration pos) async => await _audioPlayer.seek(pos);

  Future<void> fetchLyrics(String title, String artist) async {
    lyricsNotifier.value = "";
    try {
      String cleanTitle = title.split('(')[0].split('[')[0].trim();
      final response = await http.get(Uri.parse('https://api.lyrics.ovh/v1/$artist/$cleanTitle')).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        lyricsNotifier.value = data['lyrics'] ?? "";
      }
    } catch (_) {}
  }
}
