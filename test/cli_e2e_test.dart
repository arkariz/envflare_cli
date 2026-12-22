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
      expect((await envflare(['set', 'A', '--yes', '--', '-5'])).exitCode, 0);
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

      expect(await wizard('1\ndev,prod-eu\n'), isNot(0)); // then input ends
      expect(dir.listSync(), isEmpty);

      // Invalid answers are asked again; the values are left empty.
      const answers = '1\ndev,prod-eu\ndev,prod\nmy-key\nA,B\n\n\n\n\n';
      expect(await wizard(answers), 0);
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
      expect(
        r.stderr,
        allOf(
          contains('build_runner`'),
          contains('dart pub add envied dev:build_runner dev:envied_generator'),
        ),
      );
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
      expect(r.exitCode, 0, reason: r.stderr);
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

  group('values are not lost by accident', () {
    // The subprocess has no terminal, so it can't ask and must refuse.
    Future<void> setUpValues() async {
      await envflare(['init']);
      await envflare(['flavor', 'add', 'dev']);
      await envflare(['flavor', 'add', 'prod']);
      await envflare(['add', 'A']);
      await envflare(['set', 'A', 'one', '-f', 'dev']);
      await envflare(['set', 'A', 'two', '-f', 'prod']);
    }

    String env(String flavor) => File('.envs/$flavor.env').readAsStringSync();

    test(
      'set without a flavor needs --yes to replace a different value',
      () => inSandbox((_) async {
        await setUpValues();

        final refused = await envflare(['set', 'A', 'one']);
        expect(refused.exitCode, isNot(0));
        expect(refused.stderr, allOf(contains('in: prod'), contains('--yes')));
        expect([env('dev'), env('prod')], ['A=one\n', 'A=two\n']);

        expect((await envflare(['set', 'A', 'x', '-f', 'dev'])).exitCode, 0);
        final forced = await envflare(['set', 'A', 'y', '--yes']);
        expect(forced.stdout, contains('Updated A in: dev, prod'));
        expect([env('dev'), env('prod')], ['A=y\n', 'A=y\n']);
        expect((await envflare(['set', 'A', 'y'])).exitCode, 0);
      }),
    );

    test(
      'remove and flavor remove need --yes when there are values',
      () => inSandbox((_) async {
        await setUpValues();

        expect((await envflare(['remove', 'A'])).stderr, contains('dev, prod'));
        final flavor = await envflare(['flavor', 'remove', 'prod']);
        expect(flavor.stderr, allOf(contains('prod of: A'), contains('--yes')));
        expect([env('dev'), env('prod')], ['A=one\n', 'A=two\n']);

        final removed = await envflare(['flavor', 'remove', 'prod', '-y']);
        expect(removed.exitCode, 0);
        expect((await envflare(['remove', 'A', '-y'])).exitCode, 0);
        expect(env('dev'), isEmpty);
      }),
    );

    test(
      'set tells that a shared value no longer applies',
      () => inSandbox((_) async {
        await envflare(['init']);
        await envflare(['flavor', 'add', 'dev']);
        await envflare(['add', 'A']);
        await envflare(['set', 'A', 'common', '--shared']);

        expect(
          (await envflare(['set', 'A', 'own'])).stdout,
          contains('shared value of A no longer applies'),
        );
      }),
    );

    // Regression: add and flavor add replaced a hand-written value with nothing.
    test(
      'add and flavor add keep a value that is already in the file',
      () => inSandbox((_) async {
        await envflare(['init']);
        Directory('.envs').createSync();
        File('.envs/dev.env').writeAsStringSync('A=one\nB=two\n');
        await envflare(['add', 'A']);
        await envflare(['flavor', 'add', 'dev']);
        await envflare(['add', 'B']);

        expect(env('dev'), 'A=one\nB=two\n');
      }),
    );

    test(
      'the wizard removes a key only after an explicit yes',
      () => inSandbox((_) async {
        await setUpValues();

        await envflare(['wizard'], input: '5\n\n');
        await envflare(['wizard'], input: '5\n');
        expect(env('dev'), 'A=one\n');

        await envflare(['wizard'], input: '5\ny\n');
        expect(env('dev'), isEmpty);
      }),
    );
  });

  test(
    'the wizard sets up a project with values, and changes one later',
    () => inSandbox((_) async {
      final setup = await envflare([
        'wizard',
      ], input: '1\ndev,prod\nA,PORT:int\na1\nx\n1\na2\n2\nn\n');
      expect(setup.exitCode, 0, reason: setup.stderr);
      expect(setup.stdout, contains('Generate the Dart code now?'));
      expect((await envflare(['validate'])).exitCode, 0);

      // Set a value > PORT > prod
      await envflare(['wizard'], input: '4\n2\n2\n3\nn\n');
      expect(File('.envs/dev.env').readAsStringSync(), 'A=a1\nPORT=1\n');
      expect(File('.envs/prod.env').readAsStringSync(), 'A=a2\nPORT=3\n');
    }),
  );

  test(
    'errors name the next step',
    () => inSandbox((dir) async {
      Future<String> error(List<String> args) async {
        final r = await envflare(args);
        expect(r.exitCode, isNot(0), reason: '$args');
        return r.stderr;
      }

      expect(await error(['validate']), contains('envflare init'));
      await envflare(['init']);
      expect(await error(['validate']), contains('envflare flavor add'));
      await envflare(['flavor', 'add', 'dev']);
      expect(await error(['set', 'A', '1']), contains('envflare add A'));
      await envflare(['add', 'A']);
      expect(
        await error(['set', 'A', '1', '-f', 'x']),
        contains('Flavors: dev'),
      );
      // Checked before the slow build.
      expect(await error(['generate']), contains('envflare set <KEY>'));

      final root = Directory.current;
      Directory.current = Directory('lib')..createSync();
      expect(await error(['list']), contains('run envflare from there'));
      expect(await error(['init']), contains('run envflare from there'));
      expect(Directory.current.listSync(), isEmpty);
      // A package of its own, as in a monorepo.
      File('pubspec.yaml').writeAsStringSync('name: sub\n');
      expect((await envflare(['init'])).exitCode, 0);
      Directory.current = root;
    }),
  );
}
