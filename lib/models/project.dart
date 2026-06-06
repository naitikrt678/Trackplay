import 'package:hive/hive.dart';
import 'track.dart';

class Project {
  String id;
  String name;
  List<Track> tracks;
  double playbackSpeed;
  double pitchShift;

  Project({
    required this.id,
    required this.name,
    this.tracks = const [],
    this.playbackSpeed = 1.0,
    this.pitchShift = 0.0,
  });

  Project copyWith({
    String? id,
    String? name,
    List<Track>? tracks,
    double? playbackSpeed,
    double? pitchShift,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      tracks: tracks ?? this.tracks,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      pitchShift: pitchShift ?? this.pitchShift,
    );
  }
}

class ProjectAdapter extends TypeAdapter<Project> {
  @override
  final typeId = 0;

  @override
  Project read(BinaryReader reader) {
    return Project(
      id: reader.readString(),
      name: reader.readString(),
      tracks: reader.readList().cast<Track>(),
      playbackSpeed: reader.readDouble(),
      pitchShift: reader.readDouble(),
    );
  }

  @override
  void write(BinaryWriter writer, Project obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeList(obj.tracks);
    writer.writeDouble(obj.playbackSpeed);
    writer.writeDouble(obj.pitchShift);
  }
}
