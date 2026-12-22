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
    for (final flavor in EnvFile.flavors()) {
      for (final field in schema) {
        EnvFile.addMissing(flavor: flavor, key: field.key);
      }
    }

    Logger.success('Synced');
  }
}
