import 'dart:io';

final _trailingComment = RegExp(r'''#[^'"]*$''');
final _anyComment = RegExp(r'#.*$');
final _export = RegExp(r'^export\s+');
final _surroundingQuotes = RegExp(r'''^(["'])(.*?[^\\])\1''');
final _variable = RegExp(r'(\\)?\$\{?([a-zA-Z_]\w*)\}?');

/// Parses an environment file into a key-value map.
///
/// Follows the rules of the envied parser, so the values are the ones that end
/// up in the generated code: comments are dropped, quotes are removed, `$VAR`
/// is replaced, and the first of several duplicate keys wins. [inherited] holds
/// the values that `$VAR` can refer to besides the ones in [file].
///
/// Returns an empty map if the file doesn't exist.
Map<String, String> parseEnv(
  File file, {
  Map<String, String> inherited = const {},
}) {
  if (!file.existsSync()) return {};

  final map = <String, String>{};

  for (final line in file.readAsLinesSync()) {
    final entry = parseEnvLine(line, variables: {...inherited, ...map});
    if (entry != null) map.putIfAbsent(entry.key, () => entry.value);
  }

  return map;
}

/// Parses a single line, or returns null if it does not define a variable.
MapEntry<String, String>? parseEnvLine(
  String line, {
  Map<String, String> variables = const {},
}) {
  final stripped = line.replaceAll(_trailingComment, '').trim();
  final idx = stripped.indexOf('=');
  if (idx == -1) return null;

  final key = stripped.substring(0, idx).replaceFirst(_export, '').trim();
  if (key.isEmpty) return null;

  final raw = stripped.substring(idx + 1).trim();
  final quoted = _surroundingQuotes.firstMatch(raw);

  // Single quotes keep the value literal.
  if (quoted?.group(1) == "'") {
    return MapEntry(key, quoted!.group(2)!.replaceAll(r"\'", "'"));
  }

  final value = quoted != null
      ? quoted.group(2)!.replaceAll(r'\"', '"').replaceAll(r'\n', '\n')
      : raw.replaceAll(_anyComment, '').trim();

  return MapEntry(
    key,
    value
        .replaceAllMapped(
          _variable,
          (m) => m[1] != null ? m[0]! : variables[m[2]] ?? '',
        )
        .replaceAll(r'\$', r'$'),
  );
}
