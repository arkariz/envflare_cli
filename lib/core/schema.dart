import 'dart:io';

import 'package:envflare_cli/core/index.dart';

/// The type a field has in the generated code.
enum FieldType {
  string('string', 'String'),
  integer('int', 'int'),
  decimal('double', 'double'),
  boolean('bool', 'bool');

  const FieldType(this.label, this.dartType);

  /// The name used in the schema file.
  final String label;

  /// The name of the Dart type.
  final String dartType;

  /// Whether envied can convert [value] to this type.
  bool accepts(String value) => switch (this) {
    string => true,
    integer => int.tryParse(value) != null,
    decimal => double.tryParse(value) != null,
    boolean => bool.tryParse(value) != null,
  };
}

/// Represents a single field in the environment schema.
class SchemaField {
  /// The key name of this schema field.
  final String key;

  /// The type of the value.
  final FieldType type;

  /// Creates a new schema field with the given key.
  SchemaField(this.key, [this.type = FieldType.string]);

  /// Parses `KEY` or `KEY:type`.
  ///
  /// Throws [CliException] if the type is unknown.
  factory SchemaField.parse(String text) {
    final idx = text.indexOf(':');
    if (idx == -1) return SchemaField(text.trim());

    final key = text.substring(0, idx).trim();
    final label = text.substring(idx + 1).trim();
    for (final type in FieldType.values) {
      if (type.label == label.toLowerCase()) return SchemaField(key, type);
    }
    throw CliException(
      'Unknown type "$label" for key "$key": use ${FieldType.values.map((type) => type.label).join(', ')}',
    );
  }

  /// Throws [CliException] if [value] does not match the type.
  ///
  /// An empty value is accepted: it means that the key has no value yet.
  void checkValue(String value) {
    if (value.isEmpty || type.accepts(value)) return;
    throw CliException('The value of "$key" must be a valid ${type.label}');
  }

  /// The line that represents this field in the schema file.
  @override
  String toString() => type == FieldType.string ? key : '$key:${type.label}';
}

/// Schema management for environment variables.
///
/// Handles loading and managing the .env.schema file which defines
/// the required environment variables for the project.
class Schema {
  /// The path to the schema file.
  static const path = '.env.schema';

  /// Loads the schema from the .env.schema file.
  ///
  /// Throws [CliException] if the schema file is missing.
  static List<SchemaField> load() {
    final file = File(path);

    if (!file.existsSync()) {
      throw CliException('Missing schema');
    }

    return file
        .readAsLinesSync()
        .where((line) => line.trim().isNotEmpty)
        .map(SchemaField.parse)
        .toList();
  }

  /// Adds a new key, given as `KEY` or `KEY:type`, and returns its field.
  ///
  /// Throws [CliException] if the key already exists or its name is invalid.
  static SchemaField addKey(String text) {
    final field = SchemaField.parse(text);
    checkKeyName(field.key, load().map((other) => other.key));

    final file = File(path);
    file.writeAsStringSync('$field\n', mode: FileMode.append);
    return field;
  }

  /// Removes a key from the schema.
  ///
  /// Throws [CliException] if the key does not exist in the schema.
  static void removeKey(String key) {
    if (!_isKeyExists(key)) {
      throw CliException('Key "$key" not found in schema');
    }

    final file = File(path);
    final lines = file.readAsLinesSync();
    final filteredLines = lines
      ..removeWhere((l) => SchemaField.parse(l).key == key);
    // Keep the trailing newline: addKey appends "KEY\n", so without it the next
    // key would be glued onto the last remaining one ("API_URL" + "TOKEN").
    file.writeAsStringSync(
      filteredLines.isEmpty ? '' : '${filteredLines.join('\n')}\n',
    );
  }

  /// Creates the .env.schema file if it doesn't exist.
  static void init() {
    final file = File(path);

    if (!file.existsSync()) {
      file.writeAsStringSync('');
    }
  }

  /// Checks if a key already exists in the schema.
  static bool _isKeyExists(String key) {
    return load().any((field) => field.key == key);
  }
}
