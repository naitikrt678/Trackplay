import 'package:hive/hive.dart';

class Track {
  String id;
  String filePath;
  String originalName;
  String customName;
  double volume; // 0.0 to 1.5+ (0.7 = 100% of original)
  bool isMuted;
  bool isSoloed;

  Track({
    required this.id,
    required this.filePath,
    required this.originalName,
    this.customName = '',
    this.volume = 0.7,
    this.isMuted = false,
    this.isSoloed = false,
  });

  String get displayName => customName.isNotEmpty ? customName : originalName;

  Track copyWith({
    String? id,
    String? filePath,
    String? originalName,
    String? customName,
    double? volume,
    bool? isMuted,
    bool? isSoloed,
  }) {
    return Track(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      originalName: originalName ?? this.originalName,
      customName: customName ?? this.customName,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      isSoloed: isSoloed ?? this.isSoloed,
    );
  }
}

class TrackAdapter extends TypeAdapter<Track> {
  @override
  final typeId = 1;

  @override
  Track read(BinaryReader reader) {
    return Track(
      id: reader.readString(),
      filePath: reader.readString(),
      originalName: reader.readString(),
      customName: reader.readString(),
      volume: reader.readDouble(),
      isMuted: reader.readBool(),
      isSoloed: reader.readBool(),
    );
  }

  @override
  void write(BinaryWriter writer, Track obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.filePath);
    writer.writeString(obj.originalName);
    writer.writeString(obj.customName);
    writer.writeDouble(obj.volume);
    writer.writeBool(obj.isMuted);
    writer.writeBool(obj.isSoloed);
  }
}
