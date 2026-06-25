import 'package:isar/isar.dart';

part 'song_model.g.dart';

@collection
class Song {
  Id id = Isar.autoIncrement;

  late String trackId;
  late String title;
  late String artist;
  late String url;
  late String coverUrl;
  bool isStream = false;
  bool isPodcast = false;
  bool isFavorite = false;
  int lastPosition = 0;
  int playCount = 0;
  int durationMs = 0; // ✅ Nouveau : Stockage de la durée en millisecondes
  DateTime? listenedAt;

  Song();

  Song.create({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.url,
    required this.coverUrl,
    this.isStream = false,
    this.isPodcast = false,
    this.isFavorite = false,
    this.lastPosition = 0,
    this.playCount = 0,
    this.durationMs = 0,
    this.listenedAt,
  });
}
