import 'dart:io';

/// Keeps files that contain environment values out of version control.
class Gitignore {
  /// The path to the ignore file.
  static const path = '.gitignore';

  /// The env files, and the generated code that embeds their values.
  static const entries = ['.envs/', 'lib/env/env.g.dart'];

  /// Adds the missing [entries] and returns the ones that were added.
  static List<String> init() {
    final file = File(path);
    final content = file.existsSync() ? file.readAsStringSync() : '';
    final present = content.split('\n').map(_normalize).toSet();
    final missing = entries
        .where((entry) => !present.contains(_normalize(entry)))
        .toList();
    if (missing.isEmpty) return missing;

    final separator = switch (content) {
      '' => '',
      _ when content.endsWith('\n') => '\n',
      _ => '\n\n',
    };
    file.writeAsStringSync(
      '$separator# Environment values (envflare_cli)\n${missing.join('\n')}\n',
      mode: FileMode.append,
    );
    return missing;
  }

  /// Makes `/.envs`, `.envs/` and `.envs` compare as equal.
  static String _normalize(String line) =>
      line.trim().replaceAll(RegExp(r'^/|/$'), '');
}
