import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart' hide Permission;
import 'package:permission_handler/permission_handler.dart';
import '../../models/project.dart';
import '../../services/storage_service.dart';
import '../../theme/theme_provider.dart';
import 'project_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Project> _projects = [];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  void _loadProjects() {
    setState(() {
      _projects = StorageService.getProjects();
    });
  }

  Future<void> _createProject() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Project'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(hintText: 'Project Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, nameController.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (name != null && name.trim().isNotEmpty) {
      final project = Project(id: const Uuid().v4(), name: name.trim());
      await StorageService.saveProject(project);
      _loadProjects();
    }
  }

  Future<void> _deleteProject(Project project) async {
    await StorageService.deleteProject(project.id);
    _loadProjects();
  }

  Future<void> _openProject(Project project) async {
    // Check for missing files before opening
    List<String> missingTracks = [];
    for (var track in project.tracks) {
      if (!await File(track.filePath).exists()) {
        missingTracks.add(track.displayName);
      }
    }

    if (missingTracks.isNotEmpty && context.mounted) {
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Missing Files'),
          content: Text(
            'The following tracks are missing:\n${missingTracks.join('\n')}\n\nDo you want to continue without them or try to find them?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'cancel'),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'continue'),
              child: const Text('Continue Without'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'find'),
              child: const Text('Find Another File'),
            ),
          ],
        ),
      );

      if (result == 'cancel' || result == null) return;

      if (result == 'find') {
        try {
          if (Platform.isAndroid) {
            await [
              Permission.storage,
              Permission.audio,
              Permission.manageExternalStorage,
            ].request();
          }

          // Implement logic to let user pick new files for missing ones
          for (int i = 0; i < project.tracks.length; i++) {
            if (!await File(project.tracks[i].filePath).exists()) {
              final picked = await FilePicker.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['mp3', 'wav', 'flac', 'ogg', 'm4a', 'aac'],
              );
              if (picked != null &&
                  picked.files.isNotEmpty &&
                  picked.files.first.path != null) {
                project.tracks[i] = project.tracks[i].copyWith(
                  filePath: picked.files.first.path!,
                );
              }
            }
          }
          await StorageService.saveProject(project);
          
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tracks relinked successfully.')),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error linking files: $e')),
            );
          }
        }
      }
    }

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ProjectScreen(project: project),
        ),
      ).then((_) => _loadProjects());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TrackPlay'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New Project',
            onPressed: _createProject,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _projects.isEmpty
          ? const Center(child: Text('No projects yet. Tap + to create one.'))
          : ListView.builder(
              itemCount: _projects.length,
              itemBuilder: (context, index) {
                final project = _projects[index];
                return ListTile(
                  title: Text(project.name),
                  subtitle: Text('${project.tracks.length} tracks'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteProject(project),
                  ),
                  onTap: () => _openProject(project),
                );
              },
            ),
    );
  }
}
