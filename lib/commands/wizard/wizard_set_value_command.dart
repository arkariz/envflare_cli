import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class WizardSetValueCommand extends BaseCommand {
  static const _shared = 'All flavors (shared value)';

  @override
  String get name => 'wizard:set-value';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    final schema = Schema.load();
    final flavors = EnvFile.requireFlavors();
    if (schema.isEmpty) {
      throw CliException('No keys yet. Add one with "envflare add <KEY>".');
    }

    Logger.plain('✏️  Set a value');
    Logger.plain('');

    final key = Interactive.choose(
      'Environment variable key',
      schema.map((field) => field.key).toList(),
    );
    final field = schema.firstWhere((field) => field.key == key);
    final target = Interactive.choose('Flavor', [...flavors, _shared]);
    final value = Interactive.askUntilValid('Value of $key', (input) {
      field.checkValue(input);
      return input;
    });

    if (target != _shared) {
      EnvFile.addVariable(flavor: target, key: key, value: value);
      Logger.success('Updated $key in: $target');
      return;
    }

    final overriding = EnvFile.setShared(key: key, value: value);
    Logger.success('Updated shared $key');
    if (overriding.isNotEmpty) {
      Logger.info('Still overridden in: ${overriding.join(', ')}');
    }
  }
}
