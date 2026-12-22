import 'dart:io';

import 'package:test/test.dart';

import 'support/sandbox.dart';

/// End-to-end: the real `bin/envflare.dart` as a subprocess, so argument parsing,
/// printed output and the process exit code are exactly what a user or CI job sees.
void main() {
  test(
    '--help lists the commands and exits 0',
    () => inSandbox((_) async {
      final r = await envflare(['--help']);

      expect(r.exitCode, 0);
      expect(
        r.stdout,
        allOf(
          contains('init'),
          contains('flavor'),
          contains('validate'),
          contains('generate'),
        ),
      );
    }),
  );

  test(
    'a complete workflow validates with exit code 0',
    () => inSandbox((_) async {
      expect((await envflare(['init'])).exitCode, 0);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['flavor', 'add', 'prod']);
      await envflare(['add', 'API_URL']);
      await envflare(['set', 'API_URL', 'https://dev.test', '--flavor', 'dev']);
      await envflare([
        'set',
        'API_URL',
        'https://prod.test',
        '--flavor',
        'prod',
      ]);

      final r = await envflare(['validate']);

      expect(r.exitCode, 0);
      expect(r.stdout, allOf(contains('dev valid'), contains('prod valid')));
      expect(
        File('.envs/dev.env').readAsStringSync(),
        'API_URL=https://dev.test\n',
      );
    }),
  );

  test(
    'shared values survive sync and flavor add',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'A']);
      expect((await envflare(['set', 'A', 'x', '--shared'])).exitCode, 0);
      await envflare(['sync']);
      await envflare(['flavor', 'add', 'prod']);

      expect((await envflare(['validate'])).exitCode, 0);
      expect(
        (await envflare(['list', '--flavor', 'prod', '--show-values'])).stdout,
        contains('A=x'),
      );
      expect(
        (await envflare(['set', 'A', 'x', '--shared', '-f', 'dev'])).exitCode,
        isNot(0),
      );
    }),
  );

  // Regression: validate used to print the failure but exit 0, so it could not gate CI.
  test(
    'validate exits non-zero and names the missing key',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'API_URL']); // added, never given a value

      final r = await envflare(['validate']);

      expect(r.exitCode, isNot(0));
      expect(
        r.stderr,
        allOf(contains('Missing or empty keys in dev'), contains('- API_URL')),
      );
    }),
  );

  test(
    'an unknown command and a missing project both exit non-zero',
    () => inSandbox((_) async {
      expect((await envflare(['frobnicate'])).exitCode, isNot(0));
      expect(
        (await envflare(['validate'])).exitCode,
        isNot(0),
      ); // not initialized
    }),
  );

  test(
    'sync fills keys that a flavor is missing',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'A']);
      File(
        '.envs/dev.env',
      ).writeAsStringSync(''); // drop the value the add created

      expect((await envflare(['sync'])).exitCode, 0);

      expect(File('.envs/dev.env').readAsStringSync(), 'A=\n');
    }),
  );

  test(
    'removing a key and then adding one no longer corrupts the schema',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'API_URL']);
      await envflare(['add', 'DEBUG']);
      await envflare(['remove', 'DEBUG']);
      await envflare(['add', 'TOKEN']);

      expect(File('.env.schema').readAsStringSync(), 'API_URL\nTOKEN\n');
    }),
  );

  // Regression: options were read as the key or the value, so
  // `set API_URL --flavor dev` stored "--flavor" and reported success.
  test(
    'set accepts options in any position and rejects a wrong argument count',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'A']);
      String env() => File('.envs/dev.env').readAsStringSync();

      expect((await envflare(['set', 'A', '-f', 'dev'])).exitCode, isNot(0));
      expect((await envflare(['set', 'A', 'x', 'y'])).exitCode, isNot(0));
      expect(env(), 'A=\n');

      expect((await envflare(['set', '-f', 'dev', 'A', 'x'])).exitCode, 0);
      expect(env(), 'A=x\n');
      expect((await envflare(['set', 'A', '--', '-5'])).exitCode, 0);
      expect(env(), 'A=-5\n');
    }),
  );

  test(
    'sync keeps comments and references in env files',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'HOST']);
      await envflare(['add', 'URL']);
      await envflare(['add', 'TOKEN']);
      const content = '# note\nHOST=x.test\nURL=https://\$HOST\n';
      File('.envs/dev.env').writeAsStringSync(content);

      expect((await envflare(['sync'])).exitCode, 0);

      expect(File('.envs/dev.env').readAsStringSync(), '${content}TOKEN=\n');
    }),
  );

  test(
    'wizard init writes nothing when an answer is invalid',
    () => inSandbox((dir) async {
      Future<int> wizard(String answers) async =>
          (await envflare(['wizard'], input: answers)).exitCode;

      expect(await wizard('1\ndev,prod-eu\nA\nn\n'), isNot(0));
      expect(dir.listSync(), isEmpty);

      expect(await wizard('1\ndev,prod\nA,B\nn\n'), 0);
      expect(File('.env.schema').readAsStringSync(), 'A\nB\n');
      expect(File('.envs/prod.env').readAsStringSync(), 'A=\nB=\n');
    }),
  );

  test(
    'init adds the files with values to .gitignore',
    () => inSandbox((_) async {
      final r = await envflare(['init']);

      expect(r.stdout, contains('Added to .gitignore'));
      expect(File('.gitignore').readAsStringSync(), contains('.envs/\n'));
    }),
  );

  // Regression: generate looked up `dart` on the PATH, which fvm does not set.
  // The sandbox has no build_runner, so dart itself must be what reports that.
  test(
    'generate finds dart without a PATH and reports why it failed',
    () => inSandbox((_) async {
      File(
        'pubspec.yaml',
      ).writeAsStringSync('name: sandbox\nenvironment:\n  sdk: ^3.9.0\n');
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);

      final r = await envflare(['generate'], environment: {'PATH': ''});

      expect(r.exitCode, isNot(0));
      expect(r.stderr, contains('build_runner`'));
    }),
  );

  test(
    'typed keys reject a value of another type',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      expect((await envflare(['add', 'DEBUG:bool'])).exitCode, 0);
      String env() => File('.envs/dev.env').readAsStringSync();
      expect(env(), 'DEBUG=\n');

      expect((await envflare(['set', 'DEBUG', 'yes'])).exitCode, isNot(0));
      expect(env(), 'DEBUG=\n');
      expect((await envflare(['set', 'DEBUG', 'true'])).exitCode, 0);
      expect((await envflare(['validate'])).exitCode, 0);

      // The wizard asks again instead of failing halfway.
      final r = await envflare(['wizard'], input: '3\nPORT:int\nx\n80\nn\n');
      expect(r.exitCode, 0);
      expect(env(), 'DEBUG=true\nPORT=80\n');
    }),
  );

  // Regression: the flavor was saved before the missing schema was noticed.
  test(
    'flavor add without a schema changes nothing',
    () => inSandbox((_) async {
      File('.envflare_cli.json').writeAsStringSync('{"flavors":[]}');

      expect((await envflare(['flavor', 'add', 'dev'])).exitCode, isNot(0));
      expect(File('.envflare_cli.json').readAsStringSync(), '{"flavors":[]}');
    }),
  );

  test(
    'list hides values unless --show-values is given',
    () => inSandbox((_) async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['add', 'TOKEN']);
      await envflare(['add', 'UNSET']);
      await envflare(['set', 'TOKEN', 'hunter2']);

      for (final options in [
        <String>[],
        ['-f', 'dev'],
      ]) {
        final hidden = await envflare(['list', ...options]);
        expect(hidden.exitCode, 0);
        expect(
          hidden.stdout,
          allOf(contains('TOKEN=****'), contains('UNSET=(empty)')),
        );
        expect(hidden.stdout, isNot(contains('hunter2')));

        final shown = await envflare(['list', '--show-values', ...options]);
        expect(shown.stdout, contains('TOKEN=hunter2'));
      }
    }),
  );

  test(
    'list fails for an unknown flavor',
    () => inSandbox((_) async {
      await envflare(['init']);

      expect((await envflare(['list', '-f', 'nope'])).exitCode, isNot(0));
    }),
  );

  test('--version prints the version in pubspec.yaml', () async {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final r = await envflare(['--version']);

    expect(r.exitCode, 0);
    expect(
      pubspec,
      contains('\nversion: ${r.stdout.trim().split(' ').last}\n'),
    );
  });

  test(
    'help describes every command and its arguments',
    () => inSandbox((_) async {
      final help = (await envflare(['--help'])).stdout;
      expect(help, contains(RegExp(r'sync +Add missing keys')));
      expect(help, contains('--version'));

      final set = await envflare(['set', '--help']);
      expect(set.stdout, contains('envflare set <KEY> <VALUE> [options]'));
      expect((await envflare(['--help', 'set'])).stdout, set.stdout);

      final flavor = await envflare(['flavor', 'add', '--help']);
      expect(flavor.stdout, contains('envflare flavor add <NAME>'));
      expect(
        (await envflare(['flavor', '--help'])).stdout,
        contains('Subcommands:'),
      );

      // A leading --help shows help instead of running the command.
      await envflare(['init']);
      final leading = await envflare(['--help', 'flavor', 'add', 'dev']);
      expect(leading.stdout, contains('envflare flavor <add|remove|list>'));
      expect(
        (await envflare(['flavor', 'list'])).stdout,
        isNot(contains('dev')),
      );
    }),
  );

  test(
    'errors go to stderr, without a stack of technical detail',
    () => inSandbox((_) async {
      final r = await envflare(['--nope']);

      expect(r.exitCode, isNot(0));
      expect(r.stdout, isEmpty);
      expect(r.stderr, allOf(contains('--nope'), isNot(contains('Exception'))));
    }),
  );
}
