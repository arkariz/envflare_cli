import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvSetCommand extends BaseCommand {
  @override
  String get name => 'set';

  @override
  String get description =>
      'Set a value for one flavor, all flavors, or as shared';

  @override
  String get arguments => '<KEY> <VALUE>';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
    parser.addOption('flavor', abbr: 'f', help: 'Select flavor to update');
    parser.addFlag(
      'shared',
      abbr: 's',
      negatable: false,
      help: 'Set one value that every flavor inherits',
    );
    parser.addFlag(
      'yes',
      abbr: 'y',
      negatable: false,
      help: 'Overwrite different values without asking',
    );
  }

  @override
  Future<void> execute(args) async {
    if (args.rest.length != 2) {
      throw CliException(
        'Usage: envflare set <KEY> <VALUE> [--flavor <NAME> | --shared]\n'
        'Quote a value that contains spaces, and put -- before one that starts with "-".',
      );
    }

    final key = args.rest[0];
    final value = args.rest[1];
    final flavor = args['flavor'];

    final field = Schema.load().where((field) => field.key == key).firstOrNull;
    if (field == null) {
      throw CliException(
        'Key "$key" not found in schema. Add it with "envflare add $key".',
      );
    }
    field.checkValue(value);

    if (args['shared']) {
      if (flavor != null) {
        throw CliException('Use either --shared or --flavor, not both');
      }

      final overriding = EnvFile.setShared(key: key, value: value);
      Logger.success('Updated shared $key');
      if (overriding.isNotEmpty) {
        Logger.info('Still overridden in: ${overriding.join(', ')}');
      }
      return;
    }

    if (flavor != null) EnvFile.checkFlavor(flavor);
    final targets = flavor != null
        ? <String>[flavor]
        : EnvFile.requireFlavors();

    // With --flavor the user named the value to replace.
    if (flavor == null) {
      final overwritten = EnvFile.flavorsWithValue(
        key,
      ).where((name) => EnvFile.getEnvKeyPair(name)[key] != value);
      if (overwritten.isNotEmpty) {
        Interactive.confirmLoss(
          'This replaces a different value of $key in: ${overwritten.join(', ')}\n'
          'Use --flavor <NAME> to change only one flavor.',
          yes: args['yes'],
        );
      }
    }

    for (final target in targets) {
      EnvFile.addVariable(flavor: target, key: key, value: value);
    }

    Logger.success('Updated $key in: ${targets.join(', ')}');
    if (EnvFile.sharedVariables().containsKey(key)) {
      Logger.info(
        'The shared value of $key no longer applies there. Use --shared to change it for every flavor.',
      );
    }
  }
}
