import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvListCommand extends BaseCommand {
  @override
  String get name => 'list';

  @override
  String get description => 'List keys and whether they have a value';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
    parser.addOption(
      'flavor',
      abbr: 'f',
      help: 'Show variables for a specific flavor',
    );
    parser.addFlag(
      'show-values',
      negatable: false,
      help: 'Print the values instead of hiding them',
    );
  }

  @override
  Future<void> execute(args) async {
    final flavor = args['flavor'];
    final bool showValues = args['show-values'];

    // If flavor is specified, show variables for that flavor only
    if (flavor != null) {
      if (!EnvFile.flavors().contains(flavor)) {
        throw CliException('Flavor "$flavor" not found');
      }

      _printVariables(flavor, showValues: showValues);
      return;
    }

    // Otherwise, show variables for all flavors
    for (final flavor in EnvFile.flavors()) {
      Logger.info('--- $flavor ---');
      _printVariables(flavor, showValues: showValues);
    }
  }

  /// Values may be secrets, so they stay hidden unless [showValues] is set.
  static void _printVariables(String flavor, {required bool showValues}) {
    EnvFile.getResolvedKeyPair(flavor).forEach((key, value) {
      final hidden = value.trim().isEmpty ? '(empty)' : '****';
      Logger.info('$key=${showValues ? value : hidden}');
    });
  }
}
