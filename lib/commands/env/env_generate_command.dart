import 'dart:io';

import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';
import 'package:path/path.dart' as p;

class EnvGenerateCommand extends BaseCommand {
  @override
  String get name => 'generate';

  @override
  String get description => 'Generate the Dart code with envied';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    // envied would only fail after a slow build, or accept an empty string.
    Validator.validateAll();
    EnviedGenerator.generate();

    Logger.info('Running build_runner to generate code...');

    // build_runner does not track the hidden .envs directory, so after an edit it
    // would keep the old values. A changed builder option makes it rerun envied,
    // which ignores options it does not know.
    final runId = DateTime.now().microsecondsSinceEpoch;

    final dart = _dartExecutable();
    final result = await Process.run(dart ?? 'dart', [
      'run',
      'build_runner',
      'build',
      '--define',
      'envied_generator:envied=envflare_run=$runId',
    ], runInShell: dart == null);

    if (result.exitCode != 0) {
      // build_runner prints build errors to stdout.
      final output = '${result.stdout}\n${result.stderr}'.trim();
      throw CliException('Code generation failed:\n\n$output${_packageHint()}');
    }

    // Without envied_generator the build succeeds but creates nothing.
    if (!File('lib/env/env.g.dart').existsSync()) {
      throw CliException(
        'build_runner did not create lib/env/env.g.dart${_packageHint()}',
      );
    }

    Logger.success('Generated successfully');
  }

  /// How to add the packages that `pubspec.yaml` lacks, or an empty string.
  static String _packageHint() {
    final pubspec = File('pubspec.yaml');
    if (!pubspec.existsSync()) {
      return '\n\nThere is no pubspec.yaml here: run envflare in the root of your project.';
    }

    final content = pubspec.readAsStringSync();
    final missing = ['envied', 'dev:build_runner', 'dev:envied_generator']
        .where((package) {
          final name = package.split(':').last;
          return !RegExp('^\\s+$name:', multiLine: true).hasMatch(content);
        });
    return missing.isEmpty
        ? ''
        : '\n\nAdd the missing packages: dart pub add ${missing.join(' ')}';
  }

  /// The `dart` of the SDK that runs envflare, which may not be on the PATH (fvm).
  ///
  /// Returns null if there is none next to the running executable, for example
  /// when envflare was compiled to a native executable.
  static String? _dartExecutable() {
    final dart = p.join(
      p.dirname(Platform.resolvedExecutable),
      Platform.isWindows ? 'dart.exe' : 'dart',
    );
    return File(dart).existsSync() ? dart : null;
  }
}
