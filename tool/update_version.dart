import 'dart:io';

/// Copies the version in `pubspec.yaml` to `lib/version.dart` and stages the file.
///
/// Run from the package root. `melos version` does so before it commits.
void main() {
  final version = RegExp(
    r'^version:\s*(\S+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);

  final file = File('lib/version.dart');
  file.writeAsStringSync(
    file.readAsStringSync().replaceFirst(
      RegExp("packageVersion = '.*'"),
      "packageVersion = '$version'",
    ),
  );

  final result = Process.runSync('git', ['add', file.path]);
  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    exitCode = 1;
  }
}
