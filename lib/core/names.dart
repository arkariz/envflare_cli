import 'package:envflare_cli/core/cli_exception.dart';

final _flavorPattern = RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*$');
final _keyPattern = RegExp(r'^[a-zA-Z][a-zA-Z0-9]*(_[a-zA-Z0-9]+)*$');

/// Names that can't be used for a field of the generated `Env` class.
const _unavailableFields = {
  // Reserved words.
  'assert', 'break', 'case', 'catch', 'class', 'const', 'continue', 'default',
  'do', 'else', 'enum', 'extends', 'false', 'final', 'finally', 'for', 'if',
  'in', 'is', 'new', 'null', 'rethrow', 'return', 'super', 'switch', 'this',
  'throw', 'true', 'try', 'var', 'void', 'while', 'with',
  // Members that Env already has.
  'flavor', 'hashCode', 'noSuchMethod', 'runtimeType', 'toString',
};

/// Checks that [name] can be added next to the [existing] flavors.
///
/// The name becomes part of a file name and of a Dart class name.
void checkFlavorName(String name, Iterable<String> existing) {
  if (existing.contains(name)) {
    throw CliException('Flavor "$name" already exists');
  }
  if (!_flavorPattern.hasMatch(name)) {
    throw CliException(
      'Invalid flavor name "$name": use letters, digits and "_", starting with a letter',
    );
  }
  // "dev" and "Dev" would share a class name, and a file on some systems.
  for (final other in existing) {
    if (other.toLowerCase() == name.toLowerCase()) {
      throw CliException('Flavor "$name" conflicts with "$other"');
    }
  }
}

/// Checks that [key] can be added next to the [existing] schema keys.
///
/// The key becomes a field of the generated Dart class.
void checkKeyName(String key, Iterable<String> existing) {
  if (existing.contains(key)) {
    throw CliException('Key "$key" already exists in schema');
  }
  if (!_keyPattern.hasMatch(key)) {
    throw CliException(
      'Invalid key "$key": use letters and digits separated by single "_", starting with a letter',
    );
  }

  final field = fieldName(key);
  if (_unavailableFields.contains(field)) {
    throw CliException(
      'Invalid key "$key": "$field" can\'t be used as a Dart field name',
    );
  }
  for (final other in existing) {
    if (fieldName(other) == field) {
      throw CliException(
        'Key "$key" conflicts with "$other": both become the Dart field "$field"',
      );
    }
  }
}

/// Converts a key such as `API_URL` to its Dart field name, `apiUrl`.
String fieldName(String key) => key
    .toLowerCase()
    .split('_')
    .where((part) => part.isNotEmpty)
    .fold(
      '',
      (a, b) => a.isEmpty ? b : a + b[0].toUpperCase() + b.substring(1),
    );
