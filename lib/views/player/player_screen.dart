import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/audio_service.dart';
import '../../models/song_model.dart';
import '../../services/storage_service.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with SingleTickerProviderStateMixin {
  bool _showLyrics = false;
  final TextEditingController _lyricsController = TextEditingController();
  late AnimationController _visualizerController;

  @override
  void initState() {
    super.initState();
    _visualizerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  }

  @override
  void dispose() {
    _visualizerController.dispose();
    _lyricsController.dispose();
    super.dispose();
  }

  void _showOptions(BuildContext context, Song song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(color: Colors.grey.shade900.withValues(alpha: 0.95), borderRadius: const BorderRadius.vertical(top: Radius.circular(35))),
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _optionTile(Icons.edit_note, "Ajouter/Modifier les paroles", () {
              Navigator.pop(context);
              _editLyrics(context, song);
            }),
            _optionTile(Icons.share, "Partager le morceau", () {
              Navigator.pop(context);
              Share.share("Écoute ${song.title} par ${song.artist} sur MadaTunes !");
            }),
            _optionTile(Icons.speed, "Vitesse de lecture", () {
              Navigator.pop(context);
              _showSpeedSelector(context);
            }),
            _optionTile(Icons.bedtime_outlined, "Minuteur de veille (Sleep)", () {
              Navigator.pop(context);
              _showSleepTimerSelector(context);
            }),
            _optionTile(Icons.info_outline, "Informations", () {
              Navigator.pop(context);
              _showInfo(context, song);
            }),
          ],
        ),
      ),
    );
  }

  void _editLyrics(BuildContext context, Song song) {
    _lyricsController.text = AudioService().lyricsNotifier.value;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: const Text("Paroles", style: TextStyle(color: Colors.orange)),
        content: TextField(
          controller: _lyricsController,
          maxLines: 8,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(hintText: "Collez les paroles ici...", hintStyle: TextStyle(color: Colors.white24)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.black),
            onPressed: () {
              AudioService().lyricsNotifier.value = _lyricsController.text;
              Navigator.pop(context);
            },
            child: const Text("Enregistrer"),
          )
        ],
      ),
    );
  }

  Widget _optionTile(IconData icon, String title, VoidCallback onTap, {bool isRed = false}) {
    return ListTile(
      leading: Icon(icon, color: isRed ? Colors.redAccent : Colors.orange),
      title: Text(title, style: TextStyle(color: isRed ? Colors.redAccent : Colors.white)),
      onTap: onTap,
    );
  }

  void _showSpeedSelector(BuildContext context) {
    final audioService = AudioService();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) => ListTile(
          title: Text("${speed}x", textAlign: TextAlign.center, style: TextStyle(color: audioService.speed == speed ? Colors.orange : Colors.white)),
          onTap: () {
            audioService.setSpeed(speed);
            Navigator.pop(context);
          },
        )).toList(),
      ),
    );
  }

  void _showSleepTimerSelector(BuildContext context) {
    final audioService = AudioService();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Arrêter la musique dans...", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 15),
            ValueListenableBuilder<int?>(
              valueListenable: audioService.sleepTimerNotifier,
              builder: (context, activeTimer, _) => Wrap(
                spacing: 10,
                children: [15, 30, 45, 60].map((mins) => ChoiceChip(
                  label: Text("$mins min"),
                  selected: activeTimer == mins,
                  selectedColor: Colors.orange,
                  labelStyle: TextStyle(color: activeTimer == mins ? Colors.black : Colors.white),
                  onSelected: (selected) {
                    audioService.setSleepTimer(selected ? mins : 0);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(selected ? "Minuteur réglé sur $mins minutes" : "Minuteur annulé")));
                  },
                )).toList(),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.timer_off, color: Colors.redAccent),
              title: const Text("Désactiver le minuteur", style: TextStyle(color: Colors.white)),
              onTap: () {
                audioService.setSleepTimer(0);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, Song song) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: const Text("Détails", style: TextStyle(color: Colors.orange)),
        content: Text("Titre: ${song.title}\nArtiste: ${song.artist}\nSource: ${song.url}", style: const TextStyle(color: Colors.white70)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Fermer"))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioService = AudioService();

    return ValueListenableBuilder<Song?>(
      valueListenable: audioService.currentSongNotifier,
      builder: (context, song, child) {
        if (song == null) return const Scaffold(body: Center(child: Text('Lecteur vide')));

        final screenSize = MediaQuery.of(context).size;
        final coverSize = screenSize.width * 0.82;

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              // 1. FOND DYNAMIQUE FLOU
              Positioned.fill(
                child: song.url.startsWith('http')
                  ? Image.network(song.coverUrl, fit: BoxFit.cover)
                  : QueryArtworkWidget(id: int.tryParse(song.trackId) ?? 0, type: ArtworkType.AUDIO, artworkFit: BoxFit.cover, nullArtworkWidget: Container(color: Colors.black)),
              ),
              Positioned.fill(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: Container(color: Colors.black.withValues(alpha: 0.75)))),

              SafeArea(
                child: Column(
                  children: [
                    // BARRE HAUTE
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 35, color: Colors.white), onPressed: () => Navigator.pop(context)),
                          const Column(
                            children: [
                              Text('LECTURE EN COURS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2.5, color: Colors.white54)),
                              Text('MadaTunes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white70)),
                            ],
                          ),
                          IconButton(icon: const Icon(Icons.more_horiz_rounded, size: 30, color: Colors.white), onPressed: () => _showOptions(context, song)),
                        ],
                      ),
                    ),

                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // IMAGE CENTRALE ET VISUALIZER
                            _buildArtAndVisualizer(song, coverSize, audioService),

                            // TITRE ET COEUR
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.5)),
                                      Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, color: Colors.white.withValues(alpha: 0.5))),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(song.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: song.isFavorite ? Colors.orange : Colors.white, size: 32),
                                  onPressed: () => StorageService().toggleFavorite(song),
                                ),
                              ],
                            ),

                            // PROGRESS SLIDER
                            _buildProgressSlider(audioService),

                            // CONTROLES PRINCIPAUX
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildShuffleBtn(audioService),
                                IconButton(icon: const Icon(Icons.skip_previous_rounded, size: 55, color: Colors.white), onPressed: audioService.previous),
                                _buildPlayBtn(audioService),
                                IconButton(icon: const Icon(Icons.skip_next_rounded, size: 55, color: Colors.white), onPressed: audioService.next),
                                _buildLoopBtn(audioService),
                              ],
                            ),

                            // ICONES BAS
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(icon: const Icon(Icons.tune_rounded, color: Colors.orange, size: 28), onPressed: () => _showMixer(context)),
                                IconButton(icon: const Icon(Icons.playlist_play_rounded, color: Colors.white54, size: 30), onPressed: () => _showQueue(context)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildArtAndVisualizer(Song song, double size, AudioService audioService) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // VISUALIZER ANIME (FONCTIONNALITÉ PRO)
        ValueListenableBuilder<bool>(
          valueListenable: audioService.isPlayingNotifier,
          builder: (context, isPlaying, _) => isPlaying ? SizedBox(
            width: size + 60, height: size + 60,
            child: AnimatedBuilder(
              animation: _visualizerController,
              builder: (context, child) => CustomPaint(
                painter: VisualizerPainter(animationValue: _visualizerController.value, color: Colors.orange.withValues(alpha: 0.4)),
              ),
            ),
          ) : const SizedBox.shrink(),
        ),

        GestureDetector(
          onTap: () => setState(() => _showLyrics = !_showLyrics),
          child: Hero(
            tag: 'player_art',
            child: Container(
              width: size, height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(35),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 40, offset: const Offset(0, 20))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(35),
                child: _showLyrics ? _buildLyricsView(audioService) : _buildCover(song),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCover(Song song) {
    return song.url.startsWith('http')
      ? Image.network(song.coverUrl, fit: BoxFit.cover)
      : QueryArtworkWidget(id: int.tryParse(song.trackId) ?? 0, type: ArtworkType.AUDIO, nullArtworkWidget: Container(color: Colors.grey.shade900, child: const Icon(Icons.music_note, color: Colors.orange, size: 100)));
  }

  Widget _buildLyricsView(AudioService audioService) {
    return ValueListenableBuilder<String>(
      valueListenable: audioService.lyricsNotifier,
      builder: (context, lyrics, _) => Container(
        padding: const EdgeInsets.all(30),
        color: Colors.black.withValues(alpha: 0.8),
        child: SingleChildScrollView(
          child: Text(lyrics.isEmpty ? "Recherche des paroles..." : lyrics, 
            textAlign: TextAlign.center, 
            style: const TextStyle(fontSize: 18, height: 1.6, color: Colors.white70)),
        ),
      ),
    );
  }

  Widget _buildProgressSlider(AudioService audioService) {
    return ValueListenableBuilder<Duration>(
      valueListenable: audioService.durationNotifier,
      builder: (context, duration, _) => ValueListenableBuilder<Duration>(
        valueListenable: audioService.positionNotifier,
        builder: (context, position, _) {
          double max = duration.inMilliseconds.toDouble();
          if (max <= 0) max = 1.0;
          return Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3.5, 
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7), 
                  activeTrackColor: Colors.white, 
                  inactiveTrackColor: Colors.white12, 
                  thumbColor: Colors.white,
                  overlayColor: Colors.white10,
                ),
                child: Slider(max: max, value: position.inMilliseconds.toDouble().clamp(0.0, max), onChanged: (v) => audioService.seek(Duration(milliseconds: v.toInt()))),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                  children: [
                    Text(_formatDuration(position), style: const TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)), 
                    Text(_formatDuration(duration), style: const TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold))
                  ]
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPlayBtn(AudioService audioService) {
    return ValueListenableBuilder<bool>(
      valueListenable: audioService.isBufferingNotifier,
      builder: (context, isBuffering, _) {
        if (isBuffering) {
          return const SizedBox(
            height: 85, width: 85,
            child: Center(child: CircularProgressIndicator(color: Colors.orange, strokeWidth: 4)),
          );
        }
        return ValueListenableBuilder<bool>(
          valueListenable: audioService.isPlayingNotifier,
          builder: (context, isPlaying, _) => GestureDetector(
            onTap: isPlaying ? audioService.pause : audioService.resume,
            child: Container(
              height: 85, width: 85,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 55, color: Colors.black),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShuffleBtn(AudioService audioService) => ValueListenableBuilder<bool>(
    valueListenable: audioService.isShuffleNotifier,
    builder: (context, isS, _) => IconButton(icon: Icon(Icons.shuffle_rounded, color: isS ? Colors.orange : Colors.white24, size: 26), onPressed: audioService.toggleShuffle),
  );

  Widget _buildLoopBtn(AudioService audioService) => ValueListenableBuilder<LoopMode>(
    valueListenable: audioService.loopModeNotifier,
    builder: (context, loop, _) => IconButton(icon: Icon(loop == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded, color: loop != LoopMode.off ? Colors.orange : Colors.white24, size: 26), onPressed: audioService.toggleLoop),
  );

  void _showMixer(BuildContext context) {
    final audioService = AudioService();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(color: Colors.grey.shade900.withValues(alpha: 0.95), borderRadius: const BorderRadius.vertical(top: Radius.circular(35))),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("MADA MIXER DJ", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 2)),
            const SizedBox(height: 15),
            const Text("PERSONNALISEZ VOTRE SON", style: TextStyle(color: Colors.white24, fontSize: 10, letterSpacing: 1)),
            const SizedBox(height: 30),
            
            _buildMixerSlider("Tempo (BPM)", audioService.speed, 0.5, 2.0, (v) => audioService.setSpeed(v)),
            const SizedBox(height: 20),
            _buildMixerSlider("Tonalité (Pitch)", audioService.pitch, 0.5, 2.0, (v) => audioService.setPitch(v)),
            
            const SizedBox(height: 30),
            Row(
              children: [
                Expanded(child: _buildPresetBtn("NORMAL", 1.0, 1.0, audioService)),
                const SizedBox(width: 10),
                Expanded(child: _buildPresetBtn("SALEGY BOOST", 1.1, 1.0, audioService)),
                const SizedBox(width: 10),
                Expanded(child: _buildPresetBtn("SLOW VIBE", 0.8, 0.9, audioService)),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetBtn(String label, double speed, double pitch, AudioService audioService) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: Colors.white10, padding: const EdgeInsets.symmetric(vertical: 12)),
      onPressed: () {
        audioService.setSpeed(speed);
        audioService.setPitch(pitch);
        Navigator.pop(context);
      },
      child: Text(label, style: const TextStyle(fontSize: 10, color: Colors.white)),
    );
  }

  Widget _buildMixerSlider(String label, double value, double min, double max, Function(double) onChanged) {
    return StatefulBuilder(builder: (context, setState) => Column(
      children: [
        Row(children: [Text(label, style: const TextStyle(color: Colors.white)), const Spacer(), Text("${value.toStringAsFixed(1)}x", style: const TextStyle(color: Colors.orange))]),
        Slider(value: value, min: min, max: max, activeColor: Colors.orange, onChanged: (v) { setState(() => value = v); onChanged(v); }),
      ],
    ));
  }

  void _showQueue(BuildContext context) {
    final audioService = AudioService();
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(color: Colors.grey.shade900.withValues(alpha: 0.98), borderRadius: const BorderRadius.vertical(top: Radius.circular(35))),
        child: Column(
          children: [
            const SizedBox(height: 12), Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const Padding(padding: EdgeInsets.all(24), child: Text("LISTE D'AVENIR", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.orange, letterSpacing: 2))),
            Expanded(child: ValueListenableBuilder<List<Song>>(
              valueListenable: audioService.queueNotifier,
              builder: (context, queue, _) => ValueListenableBuilder<Song?>(
                valueListenable: audioService.currentSongNotifier,
                builder: (context, curr, _) => ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: queue.length,
                  itemBuilder: (context, idx) {
                    final s = queue[idx]; final isP = curr?.trackId == s.trackId;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(color: isP ? Colors.orange.withValues(alpha: 0.1) : Colors.transparent, borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        onTap: () => audioService.jumpToIndex(idx),
                        leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: QueryArtworkWidget(id: int.tryParse(s.trackId) ?? 0, type: ArtworkType.AUDIO, nullArtworkWidget: const Icon(Icons.music_note, color: Colors.orange))),
                        title: Text(s.title, maxLines: 1, style: TextStyle(fontWeight: isP ? FontWeight.bold : FontWeight.normal, color: isP ? Colors.orange : Colors.white)),
                        subtitle: Text(s.artist, maxLines: 1, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        trailing: isP ? const Icon(Icons.bar_chart_rounded, color: Colors.orange) : IconButton(icon: const Icon(Icons.close, size: 18, color: Colors.white38), onPressed: () => audioService.removeFromQueue(idx)),
                      ),
                    );
                  }
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    String m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    String s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$m:$s";
  }
}

class VisualizerPainter extends CustomPainter {
  final double animationValue;
  final Color color;

  VisualizerPainter({required this.animationValue, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (int i = 0; i < 40; i++) {
      double angle = (i * 9) * math.pi / 180;
      double h = math.sin(animationValue * 2 * math.pi + i) * 20 + 20;
      
      Offset p1 = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      Offset p2 = Offset(center.dx + (radius + h) * math.cos(angle), center.dy + (radius + h) * math.sin(angle));
      
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant VisualizerPainter oldDelegate) => true;
}
