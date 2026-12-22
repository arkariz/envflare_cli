import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';

class EnvValidateCommand extends BaseCommand {
  @override
  String get name => 'validate';

  @override
  String get description =>
      'Check that every flavor has a valid value for each key';

  @override
  void configure(parser) {
    parser.addFlag('help', abbr: 'h', help: 'Show help');
  }

  @override
  Future<void> execute(args) async {
    Validator.validateAll();
  }
}
