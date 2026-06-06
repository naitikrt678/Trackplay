import 'package:hive_flutter/hive_flutter.dart';
import '../models/project.dart';
import '../models/track.dart';

class StorageService {
  static const String projectsBoxName = 'projects';

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(TrackAdapter());
    Hive.registerAdapter(ProjectAdapter());
    await Hive.openBox<Project>(projectsBoxName);
  }

  static Box<Project> get projectsBox => Hive.box<Project>(projectsBoxName);

  static List<Project> getProjects() {
    return projectsBox.values.toList();
  }

  static Future<void> saveProject(Project project) async {
    await projectsBox.put(project.id, project);
  }

  static Future<void> deleteProject(String id) async {
    await projectsBox.delete(id);
  }
}
