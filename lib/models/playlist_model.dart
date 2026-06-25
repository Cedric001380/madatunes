import 'package:isar/isar.dart';
import 'song_model.dart';

part 'playlist_model.g.dart';

@collection
class Playlist {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String name;

  // Isar utilise des Links pour lier des objets entre eux
  final songs = IsarLinks<Song>();
}