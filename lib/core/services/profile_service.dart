import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/user_profile.dart';

class ProfileService {
  static const String _fileName = 'finzy_profile.json';

  static Future<File> _profileFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _fileName));
  }

  static Future<UserProfile> loadProfile() async {
    try {
      final file = await _profileFile();
      if (!await file.exists()) {
        return const UserProfile(name: '');
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserProfile.fromJson(decoded);
      }
    } catch (_) {
      // Fallback to unboarded state if file is unreadable
    }
    return const UserProfile(name: '');
  }

  static Future<void> saveProfile(UserProfile profile) async {
    final file = await _profileFile();
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(profile.toJson()),
      flush: true,
    );
  }
}
