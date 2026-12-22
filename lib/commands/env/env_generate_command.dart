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
      throw CliException('Code generation failed:\n\n$output');
    }

    Logger.success('Generated successfully');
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
