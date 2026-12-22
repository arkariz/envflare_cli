import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class WizardAddFlavorCommand extends BaseCommand {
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

    final name = Interactive.askUntilValid('Flavor name', (input) {
      Config.addFlavor(input);
      return input;
    });

    // Ask for values for each schema key
    if (schema.isNotEmpty) {
      Logger.plain('');
      Logger.plain('Set values for environment keys:');

      final shared = EnvFile.sharedVariables();
      for (final field in schema) {
        final isShared = shared.containsKey(field.key);
        final hint = isShared ? ' (press Enter to use the shared value)' : '';
        final value = Interactive.askValue('  ${field.key}$hint', field);
        EnvFile.addAnswer(flavor: name, key: field.key, value: value);
      }
    }

    Logger.success('Flavor "$name" added');
  }
}
