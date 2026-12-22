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
    parser.addFlag(
      'yes',
      abbr: 'y',
      negatable: false,
      help: 'Remove values without asking',
    );
  }

  @override
  Future<void> execute(args) async {
    Schema.load();

    if (args.rest.length != 1) {
      throw CliException('Usage: envflare remove <KEY>');
    }

    final key = args.rest.single;
    if (!Schema.load().any((field) => field.key == key)) {
      throw CliException('Key "$key" not found in schema');
    }

    final places = [
      if (EnvFile.sharedVariables()[key]?.trim().isNotEmpty ?? false) 'shared',
      ...EnvFile.flavorsWithValue(key),
    ];
    if (places.isNotEmpty) {
      Interactive.confirmLoss(
        'This deletes the value of $key in: ${places.join(', ')}',
        yes: args['yes'],
      );
    }

    Schema.removeKey(key);
    EnvFile.removeVariable(key);

    Logger.success('Removed key: $key');
  }
}
