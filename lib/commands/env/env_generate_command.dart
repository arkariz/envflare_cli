import 'dart:io';

import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvGenerateCommand implements BaseCommand {
  @override
  String get name => 'generate';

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

    final result = await Process.run('dart', [
      'run',
      'build_runner',
      'build',
      '--define',
      'envied_generator:envied=envflare_run=$runId',
    ], runInShell: true);

    if (result.exitCode != 0) {
      throw CliException(result.stderr);
    }

    Logger.success('Generated successfully');
  }
}
