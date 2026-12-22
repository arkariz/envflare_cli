import 'package:envflare_cli/core/index.dart';

/// Validation utilities for environment files.
///
/// Provides methods to validate that all required environment variables
/// are present and non-empty in all flavor files according to the schema.
class Validator {
  /// Validates all environment files against the schema.
  ///
  /// Checks each flavor's environment file to ensure all schema-defined
  /// keys are present and have non-empty values of the right type. Logs
  /// success for valid flavors and throws [CliException] with detailed error
  /// information for invalid flavors, or if there are no flavors to check.
  static void validateAll() {
    final schema = Schema.load();
    final flavors = EnvFile.flavors();
    if (flavors.isEmpty) throw CliException('No flavors configured');

    final problems = <String>[];

    for (final flavor in flavors) {
      final env = EnvFile.getResolvedKeyPair(flavor);
      final emptyKeys = <String>[];
      final wrongTypes = <String>[];

      for (final field in schema) {
        final value = env[field.key];

        if (value == null || value.trim().isEmpty) {
          emptyKeys.add('- ${field.key}');
        } else if (!field.type.accepts(value)) {
          // The value itself may be a secret, so it is not printed.
          wrongTypes.add('- ${field.key} (expected ${field.type.label})');
        }
      }

      if (emptyKeys.isNotEmpty) {
        problems.add(
          '❌ Missing or empty keys in $flavor:\n${emptyKeys.join('\n')}',
        );
      }
      if (wrongTypes.isNotEmpty) {
        problems.add(
          '❌ Values of the wrong type in $flavor:\n${wrongTypes.join('\n')}',
        );
      }
      if (emptyKeys.isEmpty && wrongTypes.isEmpty) {
        Logger.success('$flavor valid');
      }
    }

    if (problems.isNotEmpty) {
      throw CliException(
        "ENV files validation failed:\n\n${problems.join('\n\n')}",
      );
    }
  }
}
