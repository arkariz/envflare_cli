import 'dart:io';

import 'package:envflare_cli/core/index.dart';
// ignore: implementation_imports
import 'package:envied_generator/src/parser.dart' as envied;
import 'package:test/test.dart';

import 'support/sandbox.dart';

void main() {
  group('parseEnv / updateEnv', () {
    test(
      'parses KEY=VALUE and keeps "=" inside the value',
      () => inSandbox((_) async {
        File('a.env').writeAsStringSync('A=1\nURL=https://x.test/?q=1&r=2\n');

        expect(parseEnv(File('a.env')), {
          'A': '1',
          'URL': 'https://x.test/?q=1&r=2',
        });
      }),
    );

    test(
      'ignores lines without "=" and returns {} for a missing file',
      () => inSandbox((_) async {
        File('a.env').writeAsStringSync('just text\nA=1\n');

        expect(parseEnv(File('a.env')), {'A': '1'});
        expect(parseEnv(File('missing.env')), isEmpty);
      }),
    );

    test(
      'updateEnv output parses back to the same map',
      () => inSandbox((_) async {
        final data = {'A': '1', 'B': 'x=y', 'EMPTY': ''};
        updateEnv(File('a.env'), data);

        expect(parseEnv(File('a.env')), data);
      }),
    );

    // Regression: envied cuts an unquoted value at "#" and replaces "$word", so
    // "abc#123" used to reach the app as "abc".
    test(
      'stores special characters so that envied reads the same value',
      () => inSandbox((_) async {
        final data = {
          'HASH': 'abc#123',
          'COLOR': '#FF0000',
          'DOLLAR': r'pa$word',
          'BRACES': r'${HOME}/x',
          'SINGLE': "it's #1",
          'DOUBLE': 'say "hi" #1',
          'QUOTED': '"a" b',
          'BACKSLASH': r'C:\dir\new',
          'ESCAPED': r"a\'b",
          'SPACES': ' padded ',
          'JSON': r'{"a":"$b","c":[1]}',
          'PLAIN': 'https://x.test/?q=1&r=2',
        };
        final file = File('a.env');
        updateEnv(file, data);

        final byEnvied = envied.Parser.parse(
          file.readAsLinesSync(),
        ).map((k, v) => MapEntry(k, v.interpolated));
        expect(byEnvied, data);
        expect(parseEnv(file), data);
      }),
    );

    test(
      'reads hand-written files the way envied does',
      () => inSandbox((_) async {
        final file = File('a.env')
          ..writeAsStringSync(r'''
# comment
# OLD=1
export HOST=x.test
URL=https://$HOST/v1
LITERAL='$HOST'
DOUBLE="a\nb \"c\" ${HOST}"
ESCAPED=\$HOST
CUT=abc#123
GONE=#FF0000
NOTE=1 # it's a note
SPACED = 2
HOST=duplicate
UNKNOWN=a$NOPE
EMPTY=
QUOTES=""
''');

        final parsed = parseEnv(file);
        expect(
          parsed,
          envied.Parser.parse(
            file.readAsLinesSync(),
          ).map((k, v) => MapEntry(k, v.interpolated)),
        );
        expect(parsed['URL'], 'https://x.test/v1');
        expect(parsed, isNot(contains('# OLD')));
      }),
    );

    // Regression: every write used to drop comments and rewrite the whole file.
    test(
      'updateEnv changes only the given keys',
      () => inSandbox((_) async {
        final file = File('a.env')
          ..writeAsStringSync(
            '# keep\n\nexport A=1\nB="x" # note\n# A=old\nC=3\nA=dup\n',
          );

        updateEnv(file, {'A': '2', 'C': null, 'D': '4'});

        expect(
          file.readAsStringSync(),
          '# keep\n\nexport A=2\nB="x" # note\n# A=old\nD=4\n',
        );
      }),
    );

    test(
      'updateEnv rejects a value it cannot store and leaves the file alone',
      () => inSandbox((_) async {
        final file = File('a.env')..writeAsStringSync('A=1\n');

        for (final value in ['two\nlines', r'#ends with \']) {
          expect(
            () => updateEnv(file, {'A': value}),
            throwsA(isA<CliException>()),
          );
        }
        expect(file.readAsStringSync(), 'A=1\n');
      }),
    );
  });

  group('Config', () {
    test(
      'init creates an empty flavor list and is idempotent',
      () => inSandbox((_) async {
        Config.init();
        Config.addFlavor('dev');
        Config.init(); // must not wipe existing flavors

        expect(Config.getFlavors(), ['dev']);
      }),
    );

    test(
      'rejects duplicate and unknown flavors',
      () => inSandbox((_) async {
        Config.init();
        Config.addFlavor('dev');

        expect(() => Config.addFlavor('dev'), throwsA(isA<CliException>()));
        expect(() => Config.removeFlavor('prod'), throwsA(isA<CliException>()));
      }),
    );

    test(
      'load throws a CliException when the project is not initialized',
      () => inSandbox((_) async {
        expect(Config.load, throwsA(isA<CliException>()));
      }),
    );
  });

  group('Gitignore', () {
    test(
      'is created with every entry and not changed again',
      () => inSandbox((_) async {
        expect(Gitignore.init(), Gitignore.entries);
        final content = File('.gitignore').readAsStringSync();

        expect(Gitignore.init(), isEmpty);
        expect(File('.gitignore').readAsStringSync(), content);
      }),
    );

    test(
      'keeps existing lines and adds only what is missing',
      () => inSandbox((_) async {
        File('.gitignore').writeAsStringSync('build/\n/.envs'); // no newline

        expect(Gitignore.init(), ['lib/env/env.g.dart']);
        expect(
          File('.gitignore').readAsStringSync(),
          'build/\n/.envs\n\n'
          '# Environment values (envflare_cli)\nlib/env/env.g.dart\n',
        );
      }),
    );
  });

  group('Names', () {
    test(
      'invalid or conflicting flavors are rejected and not saved',
      () => inSandbox((_) async {
        Config.init();
        Config.addFlavor('dev');
        Config.addFlavor('qa_2');

        for (final name in ['', 'dev-eu', '../evil', '_shared', '2x', 'Dev']) {
          expect(
            () => Config.addFlavor(name),
            throwsA(isA<CliException>()),
            reason: name,
          );
        }
        expect(Config.getFlavors(), ['dev', 'qa_2']);
      }),
    );

    test(
      'invalid or conflicting keys are rejected and not saved',
      () => inSandbox((_) async {
        Schema.init();
        Schema.addKey('API_URL');
        Schema.addKey('KEY_2');

        for (final key in [
          '', 'my-key', '1ST', 'A B', 'A=B', '_A', 'A__B', 'A_', // characters
          'CLASS', 'FLAVOR', 'HASH_CODE', // not usable as a field
          'api_url', // same field as API_URL
        ]) {
          expect(
            () => Schema.addKey(key),
            throwsA(isA<CliException>()),
            reason: key,
          );
        }
        expect(Schema.load().map((f) => f.key), ['API_URL', 'KEY_2']);
      }),
    );
  });

  group('Schema', () {
    test(
      'adds keys, rejects duplicates, removes keys',
      () => inSandbox((_) async {
        Schema.init();
        Schema.addKey('A');
        Schema.addKey('B');

        expect(Schema.load().map((f) => f.key), ['A', 'B']);
        expect(() => Schema.addKey('A'), throwsA(isA<CliException>()));

        Schema.removeKey('A');
        expect(Schema.load().map((f) => f.key), ['B']);
        expect(() => Schema.removeKey('A'), throwsA(isA<CliException>()));
      }),
    );

    // Regression: removeKey used to drop the trailing newline, so the next addKey
    // glued its key onto the last remaining one ("API_URL" + "TOKEN" = "API_URLTOKEN").
    test(
      'adding a key after removing one keeps every key on its own line',
      () => inSandbox((_) async {
        Schema.init();
        Schema.addKey('API_URL');
        Schema.addKey('DEBUG');

        Schema.removeKey('DEBUG');
        Schema.addKey('TOKEN');

        expect(Schema.load().map((f) => f.key), ['API_URL', 'TOKEN']);
      }),
    );

    test(
      'removing the last key leaves an empty schema that can be added to again',
      () => inSandbox((_) async {
        Schema.init();
        Schema.addKey('ONLY');
        Schema.removeKey('ONLY');
        Schema.addKey('NEXT');

        expect(Schema.load().map((f) => f.key), ['NEXT']);
      }),
    );
  });

  group('Schema types', () {
    test(
      'are stored in the schema and removed with the key',
      () => inSandbox((_) async {
        Schema.init();
        Schema.addKey('NAME:string');
        Schema.addKey('PORT:int');
        Schema.addKey('DEBUG: BOOL');

        expect(
          File('.env.schema').readAsStringSync(),
          'NAME\nPORT:int\nDEBUG:bool\n',
        );
        expect(Schema.load().map((f) => f.type), [
          FieldType.string,
          FieldType.integer,
          FieldType.boolean,
        ]);

        Schema.removeKey('PORT');
        expect(Schema.load().map((f) => f.key), ['NAME', 'DEBUG']);
        expect(() => Schema.addKey('DEBUG:int'), throwsA(isA<CliException>()));
        expect(() => Schema.addKey('X:date'), throwsA(isA<CliException>()));
      }),
    );

    test('accept only values that can be converted', () {
      expect(FieldType.integer.accepts('-5'), isTrue);
      expect(FieldType.integer.accepts('1.5'), isFalse);
      expect(FieldType.decimal.accepts('1.5'), isTrue);
      expect(FieldType.decimal.accepts('5'), isTrue);
      expect(FieldType.decimal.accepts('x'), isFalse);
      expect(FieldType.boolean.accepts('true'), isTrue);
      expect(FieldType.boolean.accepts('yes'), isFalse);
    });

    test(
      'are validated without printing the value, and used in the code',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();
        Config.addFlavor('dev');
        Schema.addKey('PORT:int');
        Schema.addKey('NAME');
        EnvFile.addVariable(flavor: 'dev', key: 'PORT', value: 'hunter2');
        EnvFile.addVariable(flavor: 'dev', key: 'NAME', value: 'x');

        expect(
          Validator.validateAll,
          throwsA(
            isA<CliException>().having(
              (e) => e.message,
              'message',
              allOf(
                contains('wrong type in dev:\n- PORT (expected int)'),
                isNot(contains('hunter2')),
                isNot(contains('Missing')),
              ),
            ),
          ),
        );

        EnviedGenerator.generate();
        final code = File('lib/env/env.dart').readAsStringSync();
        expect(code, contains('final int port = '));
        expect(code, contains('final String name = '));
      }),
    );
  });

  group('EnvFile', () {
    test(
      'creates, sets and removes a variable across every flavor',
      () => inSandbox((_) async {
        Config.init();
        Config.addFlavor('dev');
        Config.addFlavor('prod');

        EnvFile.createVariablesForFlavors(key: 'API_URL');
        EnvFile.addVariable(
          flavor: 'dev',
          key: 'API_URL',
          value: 'https://dev.test',
        );

        expect(EnvFile.getEnvKeyPair('dev'), {'API_URL': 'https://dev.test'});
        expect(EnvFile.getEnvKeyPair('prod'), {'API_URL': ''});

        EnvFile.removeVariable('API_URL');
        expect(EnvFile.getEnvKeyPair('dev'), isEmpty);
        expect(EnvFile.getEnvKeyPair('prod'), isEmpty);
      }),
    );
  });

  group('Shared values', () {
    void setUpProject() {
      Config.init();
      Schema.init();
      Config.addFlavor('dev');
      Config.addFlavor('prod');
      Schema.addKey('A');
    }

    test(
      'are inherited, and drop only empty or identical flavor entries',
      () => inSandbox((_) async {
        setUpProject();
        Config.addFlavor('qa');
        EnvFile.addVariable(flavor: 'dev', key: 'A');
        EnvFile.addVariable(flavor: 'prod', key: 'A', value: 'own');
        EnvFile.addVariable(flavor: 'qa', key: 'A', value: 'common');

        expect(EnvFile.setShared(key: 'A', value: 'common'), ['prod']);

        expect(EnvFile.getEnvKeyPair('dev'), isEmpty);
        expect(EnvFile.getEnvKeyPair('qa'), isEmpty);
        expect(EnvFile.getResolvedKeyPair('dev'), {'A': 'common'});
        expect(EnvFile.getResolvedKeyPair('prod'), {'A': 'own'});
        expect(Validator.validateAll, returnsNormally);
      }),
    );

    test(
      'an empty flavor entry overrides the shared value and fails validation',
      () => inSandbox((_) async {
        setUpProject();
        EnvFile.setShared(key: 'A', value: 'common');
        EnvFile.addVariable(flavor: 'dev', key: 'A');

        expect(Validator.validateAll, throwsA(isA<CliException>()));
      }),
    );

    test(
      'are removed together with the key',
      () => inSandbox((_) async {
        setUpProject();
        EnvFile.setShared(key: 'A', value: 'common');
        EnvFile.removeVariable('A');

        expect(EnvFile.sharedVariables(), isEmpty);
      }),
    );

    test(
      'are passed to envied through inheritFrom',
      () => inSandbox((_) async {
        setUpProject();
        EnvFile.setShared(key: 'A', value: 'common');

        EnviedGenerator.generate();

        expect(
          File('lib/env/env.dart').readAsStringSync(),
          contains(
            "@Envied(path: '.envs/dev.env', inheritFrom: ['.envs/_shared.env'], name: 'EnvDev', obfuscate: true)",
          ),
        );
      }),
    );
  });

  group('Validator', () {
    // Regression: a project without flavors used to pass without checking anything.
    test(
      'fails when there are no flavors',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();

        expect(Validator.validateAll, throwsA(isA<CliException>()));
      }),
    );

    test(
      'treats a value that envied reads as empty as empty',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();
        Config.addFlavor('dev');
        Schema.addKey('COLOR');
        Directory('.envs').createSync();
        File('.envs/dev.env').writeAsStringSync('COLOR=#FF0000\n');

        expect(Validator.validateAll, throwsA(isA<CliException>()));
      }),
    );

    test(
      'passes when every flavor has every schema key',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();
        Config.addFlavor('dev');
        Schema.addKey('A');
        EnvFile.addVariable(flavor: 'dev', key: 'A', value: '1');

        expect(Validator.validateAll, returnsNormally);
      }),
    );

    test(
      'reports missing and empty keys per flavor',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();
        Config.addFlavor('dev');
        Config.addFlavor('prod');
        Schema.addKey('A');
        Schema.addKey('B');
        EnvFile.addVariable(flavor: 'dev', key: 'A', value: '1');
        EnvFile.addVariable(flavor: 'dev', key: 'B', value: '2');
        EnvFile.addVariable(
          flavor: 'prod',
          key: 'A',
          value: '   ',
        ); // blank counts as empty

        expect(
          Validator.validateAll,
          throwsA(
            isA<CliException>().having(
              (e) => e.message,
              'message',
              allOf(
                contains('Missing or empty keys in prod'),
                contains('- A'),
                contains('- B'),
                isNot(contains('in dev')),
              ),
            ),
          ),
        );
      }),
    );
  });

  group('EnviedGenerator', () {
    test(
      'emits one obfuscated @Envied class per flavor and camelCase fields',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();
        Config.addFlavor('dev');
        Config.addFlavor('prod');
        Schema.addKey('API_BASE_URL');

        EnviedGenerator.generate();
        final code = File('lib/env/env.dart').readAsStringSync();

        expect(
          code,
          contains(
            "@Envied(path: '.envs/dev.env', name: 'EnvDev', obfuscate: true)",
          ),
        );
        expect(
          code,
          contains(
            "@Envied(path: '.envs/prod.env', name: 'EnvProd', obfuscate: true)",
          ),
        );
        expect(code, contains("@EnviedField(varName: 'API_BASE_URL')"));
        expect(
          code,
          contains('final String apiBaseUrl = _instance.apiBaseUrl;'),
        );
        // Without a FLAVOR the first flavor is used. An unknown one must throw:
        // it used to fall back too, so a typo could ship the wrong values.
        expect(code, contains("'' || 'dev' => _EnvDev(),"));
        expect(code, contains("'prod' => _EnvProd(),"));
        expect(code, contains('_ => throw StateError('));
        expect(code, contains('Expected one of: dev, prod'));
      }),
    );

    // Regression: envied only makes the generated class implement Env when there
    // are several annotations, so a single flavor used to generate broken code.
    test(
      'reads the static fields envied generates for a single flavor',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();
        Config.addFlavor('dev');
        Schema.addKey('API_URL');

        EnviedGenerator.generate();
        final code = File('lib/env/env.dart').readAsStringSync();

        expect(code, contains("'' || 'dev' => Env._(),"));
        expect(code, contains('_ => throw StateError('));
        expect(code, contains('final String apiUrl = _EnvDev.apiUrl;'));
      }),
    );

    test(
      'refuses to generate without flavors',
      () => inSandbox((_) async {
        Config.init();
        Schema.init();

        expect(EnviedGenerator.generate, throwsA(isA<CliException>()));
      }),
    );
  });
}
