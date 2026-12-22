import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class FlavorRemoveCommand extends BaseCommand {
  @override
  String get name => 'flavor:remove';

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
    if (args.rest.length != 1) {
      throw CliException('Usage: envflare flavor remove <NAME>');
    }

    final name = args.rest.single;
    EnvFile.checkFlavor(name);

    final keys = EnvFile.getEnvKeyPair(name).entries
        .where((entry) => entry.value.trim().isNotEmpty)
        .map((entry) => entry.key);
    if (keys.isNotEmpty) {
      Interactive.confirmLoss(
        'This deletes the values in $name of: ${keys.join(', ')}',
        yes: args['yes'],
      );
    }

    Config.removeFlavor(name);
    EnvFile.deleteEnvFile(name);

    Logger.success('Flavor removed: $name');
  }
}
