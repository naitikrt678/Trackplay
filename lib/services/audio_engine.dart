import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/project.dart';
import '../models/track.dart';

class AudioEngine extends ChangeNotifier {
  Project? currentProject;
  final Map<String, AudioPlayer> _players = {};

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  Duration _position = Duration.zero;
  Duration get position => _position;

  Duration _duration = Duration.zero;
  Duration get duration => _duration;

  AudioEngine();

  StreamSubscription? _positionSub;
  StreamSubscription? _stateSub;

  Future<void> loadProject(Project project) async {
    await stop();
    currentProject = project;
    _players.clear();

    Duration maxDuration = Duration.zero;

    for (var track in project.tracks) {
      final player = AudioPlayer();
      await player.setFilePath(track.filePath);

      // Setup initial states
      await _applyTrackSettings(player, track, project);

      _players[track.id] = player;

      if (player.duration != null && player.duration! > maxDuration) {
        maxDuration = player.duration!;
      }
    }

    _duration = maxDuration;
    _attachListeners();
    notifyListeners();
  }

  void _attachListeners() {
    _positionSub?.cancel();
    _stateSub?.cancel();

    if (_players.isNotEmpty) {
      final player = _players.values.first;
      _positionSub = player.positionStream.listen((pos) {
        _position = pos;
        notifyListeners();
      });

      _stateSub = player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          stop();
        }
      });
    }
  }

  Future<void> _applyTrackSettings(
    AudioPlayer player,
    Track track,
    Project project,
  ) async {
    double trackVolume = track.isMuted ? 0.0 : (track.volume / 0.7);

    // Solo logic: if any track is soloed, mute others
    bool anySolo = project.tracks.any((t) => t.isSoloed);
    if (anySolo && !track.isSoloed) {
      trackVolume = 0.0;
    }

    await player.setVolume(trackVolume);
    await player.setSpeed(project.playbackSpeed);
    
    // Pitch shift stored in semitones. Convert to ratio.
    double pitchRatio = math.pow(2.0, project.pitchShift / 12.0).toDouble();
    await player.setPitch(pitchRatio);
  }

  void updateTrack(Track track) {
    if (currentProject == null) return;

    int index = currentProject!.tracks.indexWhere((t) => t.id == track.id);
    if (index != -1) {
      currentProject!.tracks[index] = track;

      // Update ALL audio players because Solo/Mute state affects others
      for (var t in currentProject!.tracks) {
        final p = _players[t.id];
        if (p != null) {
          _applyTrackSettings(p, t, currentProject!);
        }
      }
      notifyListeners();
    }
  }

  void updateGlobalSpeed(double speed) {
    if (currentProject == null) return;
    currentProject!.playbackSpeed = speed;
    for (var player in _players.values) {
      player.setSpeed(speed);
    }
    notifyListeners();
  }

  void updateGlobalPitch(double pitchSemitones) {
    if (currentProject == null) return;
    currentProject!.pitchShift = pitchSemitones;
    
    double pitchRatio = math.pow(2.0, pitchSemitones / 12.0).toDouble();
    for (var player in _players.values) {
      player.setPitch(pitchRatio);
    }
    notifyListeners();
  }

  Future<void> play() async {
    _isPlaying = true;
    notifyListeners();
    for (var player in _players.values) {
      player.play();
    }
  }

  Future<void> pause() async {
    _isPlaying = false;
    notifyListeners();
    for (var player in _players.values) {
      player.pause();
    }
  }

  Future<void> stop() async {
    _isPlaying = false;
    _position = Duration.zero;
    notifyListeners();
    for (var player in _players.values) {
      await player.stop();
      await player.seek(Duration.zero);
    }
  }

  Future<void> seek(Duration position) async {
    _position = position;
    notifyListeners();
    for (var player in _players.values) {
      player.seek(position);
    }
  }

  Future<void> addTrack(Track track) async {
    if (currentProject == null) return;
    currentProject!.tracks.add(track);
    final player = AudioPlayer();
    await player.setFilePath(track.filePath);
    await _applyTrackSettings(player, track, currentProject!);
    _players[track.id] = player;

    if (player.duration != null && player.duration! > _duration) {
      _duration = player.duration!;
    }

    if (_players.length == 1) {
      _attachListeners();
    }

    // Sync current position and play state
    await player.seek(_position);
    if (_isPlaying) {
      player.play();
    }
    notifyListeners();
  }

  Future<void> removeTrack(String trackId) async {
    if (currentProject == null) return;
    currentProject!.tracks.removeWhere((t) => t.id == trackId);
    final player = _players.remove(trackId);
    if (player != null) {
      await player.stop();
      await player.dispose();
    }

    // Recalculate duration if needed
    Duration maxDuration = Duration.zero;
    for (var p in _players.values) {
      if (p.duration != null && p.duration! > maxDuration) {
        maxDuration = p.duration!;
      }
    }
    _duration = maxDuration;

    notifyListeners();
  }

  @override
  void dispose() {
    for (var player in _players.values) {
      player.dispose();
    }
    super.dispose();
  }
}
