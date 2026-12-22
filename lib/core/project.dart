import 'dart:io';

import 'package:envflare_cli/core/cli_exception.dart';
import 'package:envflare_cli/core/config.dart';
import 'package:path/path.dart' as p;

/// Checks that envflare runs in the root folder of a project.
class Project {
  /// The error for a project file that is not in the current folder.
  static CliException missing(String file) {
    final parent = _findParent();
    return CliException(
      parent == null
          ? 'Missing $file. Run "envflare init" in the root of your project first.'
          : 'Missing $file. The envflare project is in $parent: run envflare from there.',
    );
  }

  /// Throws [CliException] if a new project here would be a second one by mistake.
  ///
  /// A folder with its own `pubspec.yaml` is a separate package, as in a monorepo.
  static void checkCanInit() {
    if (File(Config.path).existsSync() || File('pubspec.yaml').existsSync()) {
      return;
    }
    final parent = _findParent();
    if (parent != null) {
      throw CliException(
        'There already is an envflare project in $parent: run envflare from there.',
      );
    }
  }

  static String? _findParent() {
    var folder = Directory.current.path;
    while (p.dirname(folder) != folder) {
      folder = p.dirname(folder);
      if (File(p.join(folder, Config.path)).existsSync()) return folder;
    }
    return null;
  }
}
