import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class FlavorAddCommand implements BaseCommand {
  @override
  String get name => 'flavor:add';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    if (args.rest.length != 1) {
      throw CliException('Usage: envflare flavor add <NAME>');
    }

    final name = args.rest.single;
    // Load the schema first, so a missing one doesn't leave a half-added flavor.
    final schema = Schema.load();
    Config.addFlavor(name);

    final shared = EnvFile.sharedVariables();
    for (final field in schema) {
      // An empty entry would override the shared value.
      if (shared.containsKey(field.key)) continue;
      EnvFile.addVariable(flavor: name, key: field.key);
    }

    Logger.success('Flavor added: $name');
  }
}
