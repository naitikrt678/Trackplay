import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart' hide Permission;
import 'package:uuid/uuid.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import '../../models/project.dart';
import '../../models/track.dart';
import '../../services/audio_engine.dart';
import '../../services/storage_service.dart';
import '../widgets/track_mixer.dart';

class ProjectScreen extends StatefulWidget {
  final Project project;

  const ProjectScreen({super.key, required this.project});

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  late Project _project;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudioEngine>().loadProject(_project);
    });
  }

  @override
  void dispose() {
    // Save project on exit
    StorageService.saveProject(_project);
    super.dispose();
  }

  Future<void> _addTracks() async {
    final mode = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Audio'),
        content: const Text('Select import method:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'folder'),
            child: const Text('Folder Import'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'files'),
            child: const Text('Select Files'),
          ),
        ],
      ),
    );

    if (mode == null) return;

    List<File> selectedFiles = [];

    try {
      if (mode == 'folder') {
        // Request storage permissions before proceeding
        if (Platform.isAndroid) {
          await [
            Permission.storage,
            Permission.audio,
            Permission.manageExternalStorage,
          ].request();
        }
        
        final String? directoryPath = await FilePicker.getDirectoryPath();
        if (directoryPath != null) {
          final dir = Directory(directoryPath);
          final List<FileSystemEntity> entities = await dir.list().toList();
          final extensions = ['.mp3', '.wav', '.flac', '.ogg', '.m4a', '.aac'];
          for (var entity in entities) {
            if (entity is File) {
              final ext = entity.path
                  .substring(entity.path.lastIndexOf('.'))
                  .toLowerCase();
              if (extensions.contains(ext)) {
                selectedFiles.add(entity);
              }
            }
          }
        }
      } else if (mode == 'files') {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['mp3', 'wav', 'flac', 'ogg', 'm4a', 'aac'],
          allowMultiple: true,
        );
        if (result != null) {
          for (var file in result.files) {
            if (file.path != null) {
              selectedFiles.add(File(file.path!));
            }
          }
        }
      }

      if (selectedFiles.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No supported audio files selected.')),
          );
        }
        return;
      }

      for (var file in selectedFiles) {
        final track = Track(
          id: const Uuid().v4(),
          filePath: file.path,
          originalName: file.path.split(Platform.pathSeparator).last,
        );

        await context.read<AudioEngine>().addTrack(track);
      }
      StorageService.saveProject(_project);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added ${selectedFiles.length} track(s)')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error importing files: $e')),
        );
      }
    }
  }

  void _onTrackChanged(Track track) {
    setState(() {
      int idx = _project.tracks.indexWhere((t) => t.id == track.id);
      if (idx != -1) {
        _project.tracks[idx] = track;
      }
    });
    context.read<AudioEngine>().updateTrack(track);
    StorageService.saveProject(_project);
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(d.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(d.inSeconds.remainder(60));
    return "${twoDigits(d.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioEngine>();
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(
        title: Text(_project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Tracks',
            onPressed: _addTracks,
          ),
        ],
      ),
      body: isLandscape
          ? _buildLandscapeLayout(audio)
          : _buildPortraitLayout(audio),
    );
  }

  Widget _buildPortraitLayout(AudioEngine audio) {
    return Column(
      children: [
        // Track List
        Expanded(
          child: _project.tracks.isEmpty
              ? const Center(child: Text('No tracks. Tap + to add.'))
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _project.tracks.length,
                  itemBuilder: (context, index) {
                    return TrackMixer(
                      track: _project.tracks[index],
                      onChanged: _onTrackChanged,
                    );
                  },
                ),
        ),
        // Global Controls
        _buildGlobalControls(audio),
      ],
    );
  }

  Widget _buildLandscapeLayout(AudioEngine audio) {
    return Row(
      children: [
        // Pitch Control
        _buildStepperControl(
          label: 'Pitch\n${_project.pitchShift > 0 ? '+' : ''}${_project.pitchShift.toStringAsFixed(1)} st',
          value: _project.pitchShift,
          min: -6.0,
          max: 6.0,
          step: 1.0,
          defaultValue: 0.0,
          isVertical: true,
          onChanged: (val) {
            setState(() => _project.pitchShift = val);
            audio.updateGlobalPitch(val);
          },
        ),

        // Main Content (Seekbar, Transport, Mixers)
        Expanded(
          child: Column(
            children: [
              _buildTransportAndSeekbar(audio),
              Expanded(
                child: _project.tracks.isEmpty
                    ? const Center(child: Text('No tracks added.'))
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _project.tracks.length,
                        itemBuilder: (context, index) {
                          return TrackMixer(
                            track: _project.tracks[index],
                            onChanged: _onTrackChanged,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),

        // Speed Control
        _buildStepperControl(
          label: 'Speed\n${_project.playbackSpeed.toStringAsFixed(2)}x',
          value: _project.playbackSpeed,
          min: 0.25,
          max: 2.0,
          step: 0.25,
          defaultValue: 1.0,
          isVertical: true,
          onChanged: (val) {
            setState(() => _project.playbackSpeed = val);
            audio.updateGlobalSpeed(val);
          },
        ),
      ],
    );
  }

  Widget _buildGlobalControls(AudioEngine audio) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStepperControl(
                label: 'Speed: ${_project.playbackSpeed.toStringAsFixed(2)}x',
                value: _project.playbackSpeed,
                min: 0.25,
                max: 2.0,
                step: 0.25,
                defaultValue: 1.0,
                isVertical: false,
                onChanged: (val) {
                  setState(() => _project.playbackSpeed = val);
                  audio.updateGlobalSpeed(val);
                },
              ),
              _buildStepperControl(
                label: 'Pitch: ${_project.pitchShift > 0 ? '+' : ''}${_project.pitchShift.toStringAsFixed(1)} st',
                value: _project.pitchShift,
                min: -6.0,
                max: 6.0,
                step: 1.0,
                defaultValue: 0.0,
                isVertical: false,
                onChanged: (val) {
                  setState(() => _project.pitchShift = val);
                  audio.updateGlobalPitch(val);
                },
              ),
            ],
          ),
          _buildTransportAndSeekbar(audio),
        ],
      ),
    );
  }

  Widget _buildStepperControl({
    required String label,
    required double value,
    required double min,
    required double max,
    required double step,
    required double defaultValue,
    required ValueChanged<double> onChanged,
    required bool isVertical,
  }) {
    // Avoid floating point precision issues by rounding to 2 decimal places
    double roundTo2(double val) => (val * 100).roundToDouble() / 100;
    
    final canDecrease = roundTo2(value) > min;
    final canIncrease = roundTo2(value) < max;
    
    final decrementBtn = IconButton(
      icon: Icon(isVertical ? Icons.keyboard_arrow_down : Icons.remove),
      onPressed: canDecrease ? () {
        double newVal = value - step;
        if (newVal < min) newVal = min;
        onChanged(roundTo2(newVal));
      } : null,
    );
    
    final incrementBtn = IconButton(
      icon: Icon(isVertical ? Icons.keyboard_arrow_up : Icons.add),
      onPressed: canIncrease ? () {
        double newVal = value + step;
        if (newVal > max) newVal = max;
        onChanged(roundTo2(newVal));
      } : null,
    );
    
    final resetBtn = IconButton(
      icon: const Icon(Icons.refresh, size: 20),
      onPressed: roundTo2(value) != defaultValue ? () => onChanged(defaultValue) : null,
      tooltip: 'Reset to default',
    );
    
    final valueText = Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
    );

    if (isVertical) {
      return Container(
        width: 70,
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            valueText,
            const SizedBox(height: 8),
            incrementBtn,
            resetBtn,
            decrementBtn,
          ],
        ),
      );
    } else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          valueText,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              decrementBtn,
              resetBtn,
              incrementBtn,
            ],
          ),
        ],
      );
    }
  }

  Widget _buildTransportAndSeekbar(AudioEngine audio) {
    return Column(
      children: [
        Row(
          children: [
            Text(_formatDuration(audio.position)),
            Expanded(
              child: Slider(
                value: audio.position.inMilliseconds.toDouble(),
                max: audio.duration.inMilliseconds.toDouble() > 0
                    ? audio.duration.inMilliseconds.toDouble()
                    : 1.0,
                onChanged: (val) {
                  audio.seek(Duration(milliseconds: val.toInt()));
                },
              ),
            ),
            Text(_formatDuration(audio.duration)),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.stop, size: 36),
              onPressed: () => audio.stop(),
            ),
            IconButton(
              icon: Icon(
                audio.isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_fill,
                size: 54,
                color: Theme.of(context).primaryColor,
              ),
              onPressed: () {
                if (audio.isPlaying) {
                  audio.pause();
                } else {
                  audio.play();
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}
