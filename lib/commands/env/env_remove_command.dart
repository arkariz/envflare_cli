import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvRemoveCommand extends BaseCommand {
  @override
  String get name => 'remove';

  @override
  String get description => 'Remove a key from the schema and every flavor';

  @override
  String get arguments => '<KEY>';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    Schema.load();

    if (args.rest.length != 1) {
      throw CliException('Usage: envflare remove <KEY>');
    }

    final key = args.rest.single;
    Schema.removeKey(key);
    EnvFile.removeVariable(key);

    Logger.success('Removed key: $key');
  }
}
