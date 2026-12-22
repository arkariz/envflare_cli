import 'dart:io';

import 'package:args/args.dart';
import 'package:envflare_cli/cli/index.dart';
import 'package:envflare_cli/commands/index.dart';
import 'package:envflare_cli/core/index.dart';
import 'package:envflare_cli/version.dart';

/// The main CLI runner for envflare_cli.
///
/// This class handles command parsing, execution, and error handling
/// for the envflare CLI tool.
class CliRunner {
  /// The command registry containing all available commands.
  final CommandRegistry registry;

  /// Creates a new CLI runner with the given command registry.
  CliRunner(this.registry);

  /// Runs the CLI with the provided command line arguments.
  ///
  /// Parses arguments, executes the appropriate command, and handles errors.
  /// Shows help information when requested or when no command is provided.
  Future<void> run(List<String> args) async {
    final parser = ArgParser();
    parser.addFlag('help', abbr: 'h', negatable: false, help: 'Show help');
    parser.addFlag('version', negatable: false, help: 'Print the version');

    for (final cmd in registry.all) {
      cmd.configure(parser.addCommand(cmd.name));
    }

    try {
      final result = parser.parse(args);
      final cmdName = result.command?.name;

      // ArgParser doesn't treat an unregistered word as a command: it lands in `rest`.
      if (cmdName == null && result.rest.isNotEmpty) {
        throw CliException('Unknown command: ${result.rest.first}');
      }

      if (result['version']) {
        Logger.plain('envflare_cli $packageVersion');
        return;
      }

      if (cmdName == null) {
        _printHelp(parser);
        return;
      }

      final command = registry.get(cmdName)!;

      // FlavorCommand prints its own help, which covers its subcommands. A
      // leading --help must never run the command, so it is handled here.
      final isHelp =
          result['help'] ||
          (result.command!['help'] && command is! FlavorCommand);
      if (isHelp) {
        _printCommandHelp(command);
        return;
      }

      await command.execute(result.command!);
    } on CliException catch (e) {
      Logger.error(e.message);
      // A failed command must fail the process, so `envflare validate` can gate CI.
      exitCode = 1;
    } on ArgParserException catch (e) {
      Logger.error('${e.message}\nRun "envflare --help" for usage.');
      exitCode = 1;
    } catch (e) {
      Logger.error('Unexpected error: $e');
      exitCode = 1;
    }
  }

  void _printHelp(ArgParser parser) {
    final width = registry.all
        .map((command) => command.name.length)
        .reduce((a, b) => a > b ? a : b);

    Logger.plain(
      'envflare_cli - A CLI tool for managing Flutter environment variables',
    );
    Logger.plain('');
    Logger.plain('Usage: envflare <command> [options]');
    Logger.plain('');
    Logger.plain('Commands:');
    for (final command in registry.all) {
      Logger.plain('  ${command.name.padRight(width)}  ${command.description}');
    }
    Logger.plain('');
    Logger.plain('Options:');
    Logger.plain(parser.usage);
    Logger.plain('');
    Logger.plain(
      'Use "envflare <command> --help" for more information about a command.',
    );
  }

  void _printCommandHelp(BaseCommand command) {
    final parser = ArgParser();
    command.configure(parser);
    final usage = [
      'envflare',
      command.name,
      if (command.arguments.isNotEmpty) command.arguments,
      '[options]',
    ].join(' ');

    Logger.plain(command.description);
    Logger.plain('');
    Logger.plain('Usage: $usage');
    Logger.plain('');
    Logger.plain(parser.usage);
  }
}
