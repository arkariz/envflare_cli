import 'dart:io';

import 'package:envflare_cli/core/index.dart';

/// Code generator for envied integration.
///
/// Generates Dart code that integrates with the envied package
/// to provide type-safe access to environment variables.
class EnviedGenerator {
  /// Generates the env.dart file with envied annotations.
  ///
  /// Creates a Dart class that uses envied to load environment variables
  /// for all configured flavors. The generated code provides type-safe
  /// access to environment variables based on the current FLAVOR. Without a
  /// FLAVOR it uses the first flavor; an unknown FLAVOR throws at runtime, so a
  /// typo can't ship the values of another flavor.
  static void generate() {
    final schema = Schema.load();
    final flavors = EnvFile.flavors();

    if (flavors.isEmpty) {
      throw CliException('No flavors found');
    }

    Directory('lib/env').createSync(recursive: true);

    final file = File('lib/env/env.dart');
    final b = StringBuffer();

    b.writeln("import 'package:envied/envied.dart';");
    b.writeln("part 'env.g.dart';");
    b.writeln();

    final inheritFrom = EnvFile.sharedVariables().isEmpty
        ? ''
        : "inheritFrom: ['${EnvFile.sharedPath}'], ";

    // Generate @Envied decorators for each flavor
    for (final flavor in flavors) {
      final className = 'Env${_cap(flavor)}';
      b.writeln(
        "@Envied(path: '.envs/$flavor.env', ${inheritFrom}name: '$className', obfuscate: true)",
      );
    }

    b.writeln("final class Env {");
    b.writeln(
      "  static const String flavor = String.fromEnvironment('FLAVOR');",
    );
    b.writeln();
    b.writeln("  factory Env() => _instance;");
    b.writeln();
    // With a single @Envied annotation, envied generates a class with static
    // fields that does not implement Env, so it can't be used as an instance.
    final isSingleFlavor = flavors.length == 1;
    if (isSingleFlavor) {
      b.writeln("  Env._();");
      b.writeln();
    }
    b.writeln("  static final Env _instance = switch (flavor) {");
    for (final flavor in flavors) {
      final pattern = flavor == flavors.first ? "'' || '$flavor'" : "'$flavor'";
      final instance = isSingleFlavor ? 'Env._()' : '_Env${_cap(flavor)}()';
      b.writeln("    $pattern => $instance,");
    }
    b.writeln("    _ => throw StateError(");
    b.writeln(
      "      'Unknown FLAVOR \"\$flavor\". Expected one of: ${flavors.join(', ')}',",
    );
    b.writeln("    ),");
    b.writeln("  };");
    b.writeln();

    final source = isSingleFlavor ? '_Env${_cap(flavors.first)}' : '_instance';

    // Generate fields
    for (final field in schema) {
      final name = fieldName(field.key);
      // With several annotations envied declares obfuscated int and bool fields
      // as static, which does not compile, so those can't be obfuscated.
      final isPlain =
          !isSingleFlavor &&
          (field.type == FieldType.integer || field.type == FieldType.boolean);
      final options = isPlain ? ', obfuscate: false' : '';
      b.writeln("  @EnviedField(varName: '${field.key}'$options)");
      b.writeln("  final ${field.type.dartType} $name = $source.$name;");
    }

    b.writeln("}");

    file.writeAsStringSync(b.toString());
  }

  static String _cap(String s) => s[0].toUpperCase() + s.substring(1);
}
