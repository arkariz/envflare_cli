import 'dart:io';

import 'package:test/test.dart';

import 'support/sandbox.dart';

/// Runs the real build_runner and the generated code: whether envied accepts the
/// annotations, and whether its output compiles, can't be seen in `env.dart`.
///
/// The packages come from the pub cache, which holds them because they are
/// dependencies of envflare_cli itself.
void main() {
  for (final flavors in [
    ['dev'],
    ['dev', 'prod'],
  ]) {
    test(
      'generated code compiles and returns typed values for $flavors',
      () => inSandbox((_) async {
        File('pubspec.yaml').writeAsStringSync('''
name: sandbox
environment:
  sdk: ^3.9.0
dependencies:
  envied: ^1.3.11
dev_dependencies:
  build_runner: ^2.13.1
  envied_generator: ^1.3.11
''');
        File('main.dart').writeAsStringSync('''
import 'package:sandbox/env/env.dart';

void main() {
  final int port = Env().port;
  final double rate = Env().rate;
  final bool debug = Env().debug;
  final String name = Env().name;
  print([port, rate, debug, name]);
}
''');
        Future<ProcessResult> dart(List<String> args) =>
            Process.run(Platform.resolvedExecutable, args);
        final get = await dart(['pub', 'get', '--offline']);
        expect(get.exitCode, 0, reason: '${get.stderr}');

        await envflare(['init']);
        for (final flavor in flavors) {
          await envflare(['flavor', 'add', flavor]);
        }
        for (final key in ['PORT:int', 'RATE:double', 'DEBUG:bool', 'NAME']) {
          await envflare(['add', key]);
        }
        await envflare(['set', 'PORT', '--', '-80']);
        await envflare(['set', 'RATE', '5']);
        await envflare(['set', 'DEBUG', 'true', '--shared']);
        for (final flavor in flavors) {
          await envflare(['set', 'NAME', '$flavor \$x #1', '-f', flavor]);
        }

        final generate = await envflare(['generate']);
        expect(generate.exitCode, 0, reason: generate.stdout);

        for (final flavor in flavors) {
          final run = await dart(['run', '-DFLAVOR=$flavor', 'main.dart']);
          expect(
            run.stdout,
            '[-80, 5.0, true, $flavor \$x #1]\n',
            reason: '${run.stderr}',
          );
        }

        final typo = await dart(['run', '-DFLAVOR=typo', 'main.dart']);
        expect(typo.exitCode, isNot(0));
        expect(typo.stderr, contains('Unknown FLAVOR "typo"'));
      }),
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
