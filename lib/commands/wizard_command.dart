import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/commands/wizard/wizard_init_command.dart';
import 'package:envflare_cli/commands/wizard/wizard_add_flavor_command.dart';
import 'package:envflare_cli/commands/wizard/wizard_add_env_key_command.dart';
import 'package:envflare_cli/commands/wizard/wizard_remove_env_key_command.dart';
import 'package:envflare_cli/commands/wizard/wizard_set_value_command.dart';
import 'package:envflare_cli/core/index.dart';

class WizardCommand extends BaseCommand {
  @override
  String get name => 'wizard';

  @override
  String get description => 'Set up flavors and keys step by step';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    Logger.plain('🧙‍♂️ Welcome to the Envflare Wizard!');
    Logger.plain('');
    Logger.plain('Choose what you want to do:');
    Logger.plain('');

    final options = [
      'Initialize project with flavors and keys',
      'Add a new flavor',
      'Add a new environment variable key',
      'Set a value',
      'Remove an environment variable key',
    ];

    final choice = Interactive.choose('Select an option', options);

    Logger.plain('');

    switch (choice) {
      case 'Initialize project with flavors and keys':
        await WizardInitCommand().execute(args);
        break;
      case 'Add a new flavor':
        await WizardAddFlavorCommand().execute(args);
        break;
      case 'Add a new environment variable key':
        await WizardAddEnvKeyCommand().execute(args);
        break;
      case 'Set a value':
        await WizardSetValueCommand().execute(args);
        break;
      case 'Remove an environment variable key':
        await WizardRemoveEnvKeyCommand().execute(args);
        break;
    }

    Logger.plain('');
    if (EnvFile.flavors().isEmpty || Validator.findProblems().isNotEmpty) {
      Logger.info(
        'Some values are still missing. Run "envflare validate" to see which, and "envflare generate" once they are set.',
      );
      return;
    }

    if (Interactive.confirm('Generate the Dart code now?')) {
      await EnvGenerateCommand().execute(args);
    }
  }
}
