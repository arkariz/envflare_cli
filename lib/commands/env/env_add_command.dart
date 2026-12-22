import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvAddCommand extends BaseCommand {
  @override
  String get name => 'add';

  @override
  String get description => 'Add a key to the schema and every flavor';

  @override
  String get arguments => '<KEY>[:string|int|double|bool]';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    if (args.rest.length != 1) {
      throw CliException('Usage: envflare add <KEY>[:string|int|double|bool]');
    }
    Schema.load();

    final key = Schema.addKey(args.rest.single).key;
    EnvFile.createVariablesForFlavors(key: key);

    Logger.success('Added key: $key');
  }
}
