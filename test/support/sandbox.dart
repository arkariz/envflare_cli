import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The package root. Captured by [inSandbox] before it changes the working directory
/// (a top-level `final` would be initialised lazily, i.e. too late).
late final String _packageRoot;
bool _rootCaptured = false;

/// Runs [body] inside a fresh temporary project directory.
///
/// envflare resolves every path relative to the working directory, so each test
/// gets its own directory and the original one is restored afterwards.
Future<T> inSandbox<T>(Future<T> Function(Directory dir) body) async {
  final original = Directory.current;
  if (!_rootCaptured) {
    _packageRoot = original.path;
    _rootCaptured = true;
  }
  final dir = Directory.systemTemp.createTempSync('envflare_test_');
  Directory.current = dir;
  try {
    return await body(dir);
  } finally {
    Directory.current = original;
    dir.deleteSync(recursive: true);
  }
}

/// The result of running the real CLI as a subprocess.
class CliResult {
  CliResult(this.exitCode, this.stdout, this.stderr);

  final int exitCode;
  final String stdout;
  final String stderr;
}

/// Runs `envflare <args>` as a separate process in the current (sandbox) directory.
///
/// Used by the end-to-end tests: it exercises argument parsing, output and the
/// process exit code exactly as a user or a CI job sees them.
///
/// [input] is typed into the interactive prompts, and [environment] overrides
/// environment variables.
Future<CliResult> envflare(
  List<String> args, {
  String? input,
  Map<String, String>? environment,
}) async {
  final process = await Process.start(
    Platform.resolvedExecutable,
    [p.join(_packageRoot, 'bin', 'envflare.dart'), ...args],
    workingDirectory: Directory.current.path,
    environment: environment,
  );
  if (input != null) process.stdin.write(input);
  await process.stdin.close();
  final errors = process.stderr.transform(utf8.decoder).join();
  final output = await process.stdout.transform(utf8.decoder).join();
  return CliResult(await process.exitCode, output, await errors);
}
