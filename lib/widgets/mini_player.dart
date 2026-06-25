import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../services/audio_service.dart';
import '../views/player/player_screen.dart';
import '../models/song_model.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final audioService = AudioService();

    return ValueListenableBuilder<Song?>(
      valueListenable: audioService.currentSongNotifier,
      builder: (context, song, child) {
        if (song == null) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) => const PlayerScreen(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  var begin = const Offset(0.0, 1.0);
                  var end = Offset.zero;
                  var curve = Curves.easeOutQuint;
                  var trend = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                  return SlideTransition(position: animation.drive(trend), child: child);
                },
              ),
            );
          },
          child: Container(
            height: 75,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'player_art',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: song.url.startsWith('http')
                            ? Image.network(song.coverUrl, width: 48, height: 48, fit: BoxFit.cover, errorBuilder: (_,__,___) => _buildPlaceholder())
                            : QueryArtworkWidget(
                                id: int.tryParse(song.trackId) ?? 0,
                                type: ArtworkType.AUDIO,
                                nullArtworkWidget: _buildPlaceholder(),
                              ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
                          ],
                        ),
                      ),
                      
                      // INDICATION PROGRESSION
                      _buildMiniProgress(audioService),
                      
                      ValueListenableBuilder<bool>(
                        valueListenable: audioService.isBufferingNotifier,
                        builder: (context, isBuffering, _) {
                          if (isBuffering) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8.0),
                              child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.orange, strokeWidth: 2)),
                            );
                          }
                          return ValueListenableBuilder<bool>(
                            valueListenable: audioService.isPlayingNotifier,
                            builder: (context, isPlaying, _) {
                              return IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 32),
                                onPressed: isPlaying ? audioService.pause : audioService.resume,
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMiniProgress(AudioService audioService) {
    return ValueListenableBuilder<Duration>(
      valueListenable: audioService.durationNotifier,
      builder: (context, duration, _) => ValueListenableBuilder<Duration>(
        valueListenable: audioService.positionNotifier,
        builder: (context, position, _) {
          double max = duration.inMilliseconds.toDouble();
          double val = position.inMilliseconds.toDouble();
          if (max <= 0) return const SizedBox.shrink();
          return Container(
            width: 35, height: 35,
            margin: const EdgeInsets.only(right: 8),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: (val / max).clamp(0.0, 1.0),
                  backgroundColor: Colors.white10,
                  color: Colors.orange,
                  strokeWidth: 2,
                ),
                const Icon(Icons.equalizer_rounded, size: 14, color: Colors.orange),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 48, height: 48,
      color: Colors.white.withValues(alpha: 0.05),
      child: const Icon(Icons.music_note_rounded, color: Colors.orange, size: 22),
    );
  }
}
