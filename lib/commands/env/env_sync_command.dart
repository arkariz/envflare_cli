import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvSyncCommand implements BaseCommand {
  @override
  String get name => 'sync';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    final schema = Schema.load();
    final shared = EnvFile.sharedVariables();

    for (final flavor in EnvFile.flavors()) {
      final env = EnvFile.getEnvKeyPair(flavor);

      for (final field in schema) {
        // An empty entry would override the shared value.
        if (!env.containsKey(field.key) && shared.containsKey(field.key)) {
          continue;
        }

        env.putIfAbsent(field.key, () => '');
        EnvFile.addVariable(
          flavor: flavor,
          key: field.key,
          value: env[field.key],
        );
      }
    }

    Logger.success('Synced');
  }
}
