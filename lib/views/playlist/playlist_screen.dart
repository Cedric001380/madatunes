import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/playlist_model.dart';
import '../../services/storage_service.dart';
import 'playlist_detail.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  List<Playlist> _playlists = [];
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshPlaylists();
  }

  void _refreshPlaylists() async {
    final data = await StorageService().getAllPlaylists();
    if (mounted) {
      setState(() {
        _playlists = data;
      });
    }
  }

  void _showCreateDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: const Text('Nouvelle Playlist', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Nom de la playlist...',
            hintStyle: TextStyle(color: Colors.white24),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler', style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              if (_nameController.text.isNotEmpty) {
                await StorageService().createCustomPlaylist(_nameController.text);
                _nameController.clear();
                if (!context.mounted) return;
                Navigator.pop(context);
                _refreshPlaylists();
              }
            },
            child: const Text('Créer', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // FOND DYNAMIQUE
          Positioned(
            bottom: -50, left: -50,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.deepPurple.withValues(alpha: 0.1)),
              child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: Container(color: Colors.transparent)),
            ),
          ),
          
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(25, 20, 25, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("BIBLIOTHÈQUE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.orange, letterSpacing: 4)),
                          SizedBox(height: 4),
                          Text("Mes Playlists", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_box_rounded, color: Colors.orange, size: 32),
                        onPressed: _showCreateDialog,
                      ),
                    ],
                  ),
                ),
                
                Expanded(
                  child: ValueListenableBuilder<int>(
                    valueListenable: StorageService().playlistChangeNotifier,
                    builder: (context, _, __) {
                      _refreshPlaylists();
                      if (_playlists.isEmpty) {
                        return const Center(child: CircularProgressIndicator(color: Colors.orange));
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = _playlists[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 15),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              leading: Container(
                                width: 55, height: 55,
                                decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(15)),
                                child: const Icon(Icons.playlist_play_rounded, color: Colors.orange, size: 30),
                              ),
                              title: Text(playlist.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                              subtitle: FutureBuilder(
                                future: StorageService().getSongsFromPlaylist(playlist),
                                builder: (context, snapshot) {
                                  final count = snapshot.data?.length ?? 0;
                                  return Text('$count morceau(x)', style: const TextStyle(color: Colors.white38, fontSize: 12));
                                },
                              ),
                              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white24),
                              onTap: () {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlist: playlist)));
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
