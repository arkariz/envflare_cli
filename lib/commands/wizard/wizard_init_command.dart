import 'dart:io';

import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class WizardInitCommand extends BaseCommand {
  @override
  String get name => 'wizard:init';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    if (File(Config.path).existsSync()) {
      throw CliException(
        'Project already initialized. Choose another option to change it.',
      );
    }
    Project.checkCanInit();

    Logger.plain('🚀 Welcome to envflare_cli setup wizard!');
    Logger.plain('');

    // Ask for flavors
    Logger.plain('🍦 Enter your flavors (environments)');
    Logger.plain(
      '   Separate multiple flavors with comma (e.g: dev, staging, production)',
    );
    final flavorList = Interactive.askUntilValid('Flavors', (input) {
      final names = _split(input);
      if (names.isEmpty) throw CliException('At least one flavor is required');
      for (var i = 0; i < names.length; i++) {
        checkFlavorName(names[i], names.take(i));
      }
      return names;
    }, defaultValue: 'development,staging,production');

    // Ask for keys
    Logger.plain('');
    Logger.plain('🔧 Enter environment variable keys');
    Logger.plain(
      '   Separate multiple keys with comma (add :int, :double or :bool for a type, e.g: API_URL, DEBUG:bool)',
    );
    final fields = Interactive.askUntilValid('Keys', (input) {
      final fields = _split(input).map(SchemaField.parse).toList();
      if (fields.isEmpty) throw CliException('At least one key is required');
      final keys = fields.map((field) => field.key).toList();
      for (var i = 0; i < keys.length; i++) {
        checkKeyName(keys[i], keys.take(i));
      }
      return fields;
    });
    final keyList = fields.map((field) => field.key).toList();

    // Write files only once these answers are complete: a half-initialized
    // project could not be passed to this wizard again.
    Config.init();
    Schema.init();
    final ignored = Gitignore.init();
    Logger.success('Project initialized');
    if (ignored.isNotEmpty) {
      Logger.info('Added to .gitignore: ${ignored.join(', ')}');
    }
    Logger.info('Creating flavors: ${flavorList.join(', ')}');
    Config.save(flavorList);
    final existingKeys = Schema.load().map((field) => field.key).toSet();
    for (final field in fields) {
      if (!existingKeys.contains(field.key)) Schema.addKey('$field');
    }
    Logger.info('Created schema with keys: ${keyList.join(', ')}');

    // Create flavor env files
    for (final key in keyList) {
      EnvFile.createVariablesForFlavors(key: key);
    }

    Logger.plain('');
    Logger.plain('Set values for each flavor (press Enter to set one later):');
    for (final flavor in flavorList) {
      Logger.plain('  $flavor');
      for (final field in fields) {
        final value = Interactive.askValue('    ${field.key}', field);
        EnvFile.addAnswer(flavor: flavor, key: field.key, value: value);
      }
    }

    Logger.plain('');
    Logger.success('Setup complete with flavors: ${flavorList.join(', ')}');
    Logger.success('Schema keys: ${keyList.join(', ')}');
  }

  static List<String> _split(String input) => input
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
}
