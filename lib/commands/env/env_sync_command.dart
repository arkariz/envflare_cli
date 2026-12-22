import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvSyncCommand extends BaseCommand {
  @override
  String get name => 'sync';

  @override
  String get description => 'Add missing keys to every flavor';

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
        if (env.containsKey(field.key) || shared.containsKey(field.key)) {
          continue;
        }

        EnvFile.addVariable(flavor: flavor, key: field.key);
      }
    }

    Logger.success('Synced');
  }
}
