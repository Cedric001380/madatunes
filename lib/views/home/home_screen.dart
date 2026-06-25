import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../../models/song_model.dart';
import '../../widgets/song_tile.dart';
import '../../services/storage_service.dart';
import '../../services/audio_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Song> _allSongs = [];
  List<Song> _filteredSongs = [];
  List<Song> _recentlyAdded = [];
  List<Song> _favorites = [];
  List<Song> _podcasts = [];
  List<Song> _mostPlayed = [];
  List<Song> _neverPlayed = [];
  Map<String, List<Song>> _genres = {}; 
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final songs = await StorageService().getAllSongs();
    final recent = await StorageService().getRecentlyAdded();
    final favs = await StorageService().getFavorites();
    final genres = await StorageService().getSongsByGenre();
    final podcasts = await StorageService().getPodcasts();
    final mostPlayed = await StorageService().getMostPlayed();
    final neverPlayed = await StorageService().getNeverPlayed();

    if (!mounted) return;
    setState(() {
      _allSongs = songs;
      _filteredSongs = songs;
      _recentlyAdded = recent;
      _favorites = favs;
      _genres = genres;
      _podcasts = podcasts;
      _mostPlayed = mostPlayed;
      _neverPlayed = neverPlayed;
      _isLoading = false;
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filteredSongs = _allSongs
          .where((song) => song.title.toLowerCase().contains(query.toLowerCase()) || 
                           song.artist.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // FOND DYNAMIQUE
          Positioned(
            top: -100, right: -100,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.orange.withValues(alpha: 0.1)),
              child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100), child: Container(color: Colors.transparent)),
            ),
          ),

          SafeArea(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Colors.orange))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  color: Colors.orange,
                  backgroundColor: Colors.grey.shade900,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      _buildHeader(),
                      _buildSearchBarSliver(),

                      if (_mostPlayed.isNotEmpty && _searchController.text.isEmpty) ...[
                        _buildSectionSliver("VOTRE MIX PRIVÉ", subtitle: "Basé sur vos habitudes"),
                        _buildHorizontalSliver(_mostPlayed, isWide: true),
                      ],

                      if (_podcasts.isNotEmpty && _searchController.text.isEmpty) ...[
                        _buildSectionSliver("PODCASTS & ÉMISSIONS", subtitle: "Reprenez là où vous étiez"),
                        _buildHorizontalSliver(_podcasts, isPodcast: true),
                      ],

                      if (_genres.isNotEmpty && _searchController.text.isEmpty) _buildGenreSliver(),

                      if (_recentlyAdded.isNotEmpty && _searchController.text.isEmpty) ...[
                        _buildSectionSliver("NOUVEAUTÉS LOCALES"),
                        _buildHorizontalSliver(_recentlyAdded),
                      ],

                      if (_neverPlayed.isNotEmpty && _searchController.text.isEmpty) ...[
                        _buildSectionSliver("TRÉSORS CACHÉS", subtitle: "Jamais écoutés encore"),
                        _buildHorizontalSliver(_neverPlayed),
                      ],

                      _buildSectionSliver("BIBLIOTHÈQUE LOCALE", subtitle: "${_filteredSongs.length} morceaux"),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) => SongTile(song: _filteredSongs[index], queue: _filteredSongs), childCount: _filteredSongs.length)),
                      ),
                      
                      const SliverToBoxAdapter(child: SizedBox(height: 120)),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(25, 20, 25, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("MADATUNES", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.orange, letterSpacing: 4)),
              SizedBox(height: 4),
              Text("Ma Musique", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.5)),
            ],
          ),
          CircleAvatar(radius: 22, backgroundColor: Colors.white.withValues(alpha: 0.05), child: const Icon(Icons.person_outline, color: Colors.white70)),
        ],
      ),
    ),
  );

  Widget _buildSearchBarSliver() => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Rechercher dans mes fichiers...",
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: Colors.orange),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    ),
  );

  Widget _buildSectionSliver(String title, {String? subtitle}) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(25, 30, 25, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white70, letterSpacing: 1.5)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white24)),
          ],
        ],
      ),
    ),
  );

  Widget _buildHorizontalSliver(List<Song> songs, {bool isWide = false, bool isPodcast = false}) => SliverToBoxAdapter(
    child: SizedBox(
      height: isWide ? 190 : (isPodcast ? 170 : 155),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final s = songs[index];
          if (isWide) return _buildWideCard(s);
          if (isPodcast) return _buildPodcastCard(s);
          return _buildStandardCard(s);
        },
      ),
    ),
  );

  Widget _buildStandardCard(Song song) => GestureDetector(
    onTap: () => AudioService().play(song, initialQueue: _allSongs),
    child: Container(
      width: 110, margin: const EdgeInsets.only(right: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: QueryArtworkWidget(
              id: int.tryParse(song.trackId) ?? 0, type: ArtworkType.AUDIO,
              nullArtworkWidget: Container(color: Colors.white.withValues(alpha: 0.05), width: 110, height: 105, child: const Icon(Icons.music_note, color: Colors.orange)),
            ),
          ),
          const SizedBox(height: 8),
          Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
          Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.white38)),
        ],
      ),
    ),
  );

  Widget _buildWideCard(Song song) => GestureDetector(
    onTap: () => AudioService().play(song, initialQueue: _mostPlayed),
    child: Container(
      width: 240, margin: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Colors.orange.withValues(alpha: 0.15), Colors.black],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: QueryArtworkWidget(id: int.tryParse(song.trackId) ?? 0, type: ArtworkType.AUDIO, nullArtworkWidget: Container(width: 80, height: 80, color: Colors.white10, child: const Icon(Icons.music_note, color: Colors.orange))),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                  Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.orange)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(8)),
                    child: const Text("TOP ÉCOUTE", style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.black)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildPodcastCard(Song podcast) {
    double progress = podcast.durationMs > 0 ? podcast.lastPosition / podcast.durationMs : 0;
    return GestureDetector(
      onTap: () => AudioService().play(podcast, initialQueue: _podcasts),
      child: Container(
        width: 140, margin: const EdgeInsets.only(right: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: QueryArtworkWidget(
                    id: int.tryParse(podcast.trackId) ?? 0, type: ArtworkType.AUDIO,
                    nullArtworkWidget: Container(width: 140, height: 120, color: Colors.deepPurple.withValues(alpha: 0.1), child: const Icon(Icons.mic, color: Colors.deepPurpleAccent, size: 35)),
                  ),
                ),
                if (podcast.lastPosition > 0)
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      height: 4, decoration: const BoxDecoration(color: Colors.black45),
                      child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: progress.clamp(0.05, 1.0), child: Container(color: Colors.orange)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(podcast.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
            Text(podcast.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white38)),
          ],
        ),
      ),
    );
  }

  Widget _buildGenreSliver() => SliverToBoxAdapter(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitleBox("EXPLORER LES STYLES"),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: _genres.keys.map((g) => _buildGenreCard(g)).toList(),
          ),
        ),
      ],
    ),
  );

  Widget _buildSectionTitleBox(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(25, 30, 25, 15),
    child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white70, letterSpacing: 1.5)),
  );

  Widget _buildGenreCard(String genre) => GestureDetector(
    onTap: () => _showGenreDetails(genre),
    child: Container(
      width: 130, margin: const EdgeInsets.only(right: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Center(child: Text(genre, style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.orange, fontSize: 14))),
    ),
  );

  void _showGenreDetails(String genre) {
    final songs = _genres[genre] ?? [];
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(color: Colors.grey.shade900, borderRadius: const BorderRadius.vertical(top: Radius.circular(35))),
        child: Column(
          children: [
            const SizedBox(height: 15),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            Padding(padding: const EdgeInsets.all(25), child: Text("Collection $genre", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange))),
            Expanded(child: ListView.builder(itemCount: songs.length, itemBuilder: (context, idx) => SongTile(song: songs[idx], queue: songs))),
          ],
        ),
      ),
    );
  }
}
