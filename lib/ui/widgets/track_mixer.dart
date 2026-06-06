import 'package:flutter/material.dart';
import '../../models/track.dart';

class TrackMixer extends StatelessWidget {
  final Track track;
  final ValueChanged<Track> onChanged;

  const TrackMixer({super.key, required this.track, required this.onChanged});

  void _editName(BuildContext context) async {
    final controller = TextEditingController(text: track.customName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Track Name'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: track.originalName,
            helperText: 'Clear to reset to original name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (name != null) {
      onChanged(track.copyWith(customName: name.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    // 0.7 = 1.0 (100%), so we map slider 0.0-1.0 to track.volume directly (0.0 to 1.5 max or similar).
    // Let's keep track.volume as the raw multiplier (0.0 to 1.5). 1.0 is default.
    // If user asked for "Default/Unity Gain: 70%", we can set max volume to ~1.42 (1.0 / 0.7).

    return Container(
      width: 100, // For horizontal stacking
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          // Name and Edit
          InkWell(
            onTap: () => _editName(context),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                track.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // Revert Button
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: 'Revert to default',
            onPressed: () {
              onChanged(
                track.copyWith(
                  volume: 0.7, // Internal volume 0.7 represents unity
                  isMuted: false,
                  isSoloed: false,
                  customName: '',
                ),
              );
            },
          ),

          // Slider
          Expanded(
            child: RotatedBox(
              quarterTurns: 3,
              child: Slider(
                value: track.volume,
                min: 0.0,
                max:
                    1.0, // Let max be 1.0 for UI, but it represents > 100%. Actually 0.7 is unity.
                onChanged: (val) {
                  onChanged(track.copyWith(volume: val));
                },
              ),
            ),
          ),

          // Mute / Solo Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildToggleButton(
                text: 'M',
                isActive: track.isMuted,
                activeColor: Colors.red,
                onTap: () {
                  onChanged(track.copyWith(isMuted: !track.isMuted));
                },
              ),
              _buildToggleButton(
                text: 'S',
                isActive: track.isSoloed,
                activeColor: Colors.green,
                onTap: () {
                  onChanged(track.copyWith(isSoloed: !track.isSoloed));
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required String text,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.grey[800],
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isActive ? activeColor.withOpacity(0.5) : Colors.white24,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
