import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class InitCommand extends BaseCommand {
  @override
  String get name => 'init';

  @override
  String get description =>
      'Create the schema and config files in this project';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    Project.checkCanInit();
    Config.init();
    Schema.init();
    final ignored = Gitignore.init();

    Logger.success('Initialized');
    if (ignored.isNotEmpty) {
      Logger.info('Added to .gitignore: ${ignored.join(', ')}');
    }
    if (EnvFile.flavors().isEmpty) {
      Logger.info('Next: envflare flavor add <NAME>, then envflare add <KEY>');
    }
  }
}
