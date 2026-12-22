import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class InitCommand implements BaseCommand {
  @override
  String get name => 'init';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    Config.init();
    Schema.init();
    final ignored = Gitignore.init();

    Logger.success('Initialized');
    if (ignored.isNotEmpty) {
      Logger.info('Added to .gitignore: ${ignored.join(', ')}');
    }
  }
}
