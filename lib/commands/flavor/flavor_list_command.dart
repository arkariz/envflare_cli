import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class FlavorListCommand extends BaseCommand {
  @override
  String get name => 'flavor:list';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    final flavors = Config.getFlavors();

    if (flavors.isEmpty) {
      Logger.info('No flavors yet. Add one with "envflare flavor add <NAME>".');
      return;
    }

    for (final f in flavors) {
      Logger.info(f);
    }
  }
}
