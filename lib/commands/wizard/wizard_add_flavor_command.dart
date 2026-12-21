import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class WizardAddFlavorCommand implements BaseCommand {
  @override
  String get name => 'wizard:add-flavor';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    Config.load();
    final schema = Schema.load();

    Logger.plain('🍦 Add a new flavor');
    Logger.plain('');

    final name = Interactive.ask('Flavor name');
    Config.addFlavor(name);

    // Ask for values for each schema key
    if (schema.isNotEmpty) {
      Logger.plain('');
      Logger.plain('Set values for environment keys:');

      final shared = EnvFile.sharedVariables();
      for (final field in schema) {
        final isShared = shared.containsKey(field.key);
        final hint = isShared ? ' (press Enter to use the shared value)' : '';
        final value = Interactive.ask('  ${field.key}$hint', required: false);
        // An empty entry would override the shared value.
        if (isShared && value.trim().isEmpty) continue;
        EnvFile.addVariable(flavor: name, key: field.key, value: value);
      }
    }

    Logger.success('Flavor "$name" added');
  }
}
