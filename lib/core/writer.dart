import 'dart:io';

import 'package:envflare_cli/core/cli_exception.dart';
import 'package:envflare_cli/core/parser.dart';

final _needsQuotes = RegExp(r'''[#$'"]|^\s|\s$''');
final _exportPrefix = RegExp(r'^\s*export\s+');

/// Applies [changes] to an environment file, creating it if needed.
///
/// A null value removes the key. Every other line, including comments and blank
/// lines, stays exactly as it is.
///
/// Throws [CliException] if a value can't be stored in an env file.
void updateEnv(File file, Map<String, String?> changes) {
  final encoded = changes.map(
    (key, value) =>
        MapEntry(key, value == null ? null : _encodeLine(key, value)),
  );
  final written = <String>{};
  final lines = <String>[];

  for (final line in file.existsSync() ? file.readAsLinesSync() : <String>[]) {
    final key = parseEnvLine(line)?.key;
    if (key == null || !encoded.containsKey(key)) {
      lines.add(line);
      continue;
    }

    // Later duplicates of a changed key are dropped: only the first one counts.
    final replacement = encoded[key];
    if (replacement != null && written.add(key)) {
      lines.add('${_exportPrefix.stringMatch(line) ?? ''}$replacement');
    }
  }

  encoded.forEach((key, line) {
    if (line != null && written.add(key)) lines.add(line);
  });

  file.writeAsStringSync(lines.map((line) => '$line\n').join());
}

/// Formats `KEY=VALUE`, quoting the value if envied would otherwise change it.
String _encodeLine(String key, String value) {
  final text = _needsQuotes.hasMatch(value)
      ? "'${value.replaceAll("'", r"\'")}'"
      : value;
  final line = '$key=$text';

  // The format has no escape for some values, such as line breaks.
  if (value.contains(RegExp(r'[\r\n]')) || parseEnvLine(line)?.value != value) {
    throw CliException('The value of "$key" can\'t be stored in an .env file');
  }
  return line;
}
