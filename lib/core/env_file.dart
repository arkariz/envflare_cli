import 'dart:io';

import 'package:envflare_cli/core/index.dart';
import 'package:path/path.dart';

/// Utilities for managing environment files.
///
/// Provides methods to access and manage the .envs directory
/// and individual environment files for different flavors.
class EnvFile {
  /// The path to the file with values that every flavor inherits.
  static const sharedPath = '.envs/_shared.env';

  /// Sets a value that every flavor inherits.
  ///
  /// Empty or identical entries are removed from the flavor files, because even
  /// an empty `KEY=` overrides the shared value. Returns the flavors that keep a
  /// different value of their own.
  static List<String> setShared({required String key, required String value}) {
    _dir();
    updateEnv(File(sharedPath), {key: value});

    final overriding = <String>[];
    for (final flavor in flavors()) {
      final own = getEnvKeyPair(flavor)[key];
      if (own == null) continue;

      if (own.trim().isEmpty || own == value) {
        updateEnv(_getEnvFile(flavor), {key: null});
      } else {
        overriding.add(flavor);
      }
    }
    return overriding;
  }

  /// Gets the values that every flavor inherits.
  static Map<String, String> sharedVariables() => parseEnv(File(sharedPath));

  /// Gets the values a flavor ends up with: shared values, overridden by its own.
  static Map<String, String> getResolvedKeyPair(String flavor) {
    return {...sharedVariables(), ...getEnvKeyPair(flavor)};
  }

  /// Creates an empty variable for the given key in every flavor that lacks it.
  static void createVariablesForFlavors({required String key}) {
    for (final flavor in flavors()) {
      addMissing(flavor: flavor, key: key);
    }
  }

  /// Adds an empty variable, unless the flavor already has or inherits one.
  ///
  /// An existing value must stay, and an empty entry would override a shared one.
  static void addMissing({required String flavor, required String key}) {
    if (getResolvedKeyPair(flavor).containsKey(key)) return;
    addVariable(flavor: flavor, key: key);
  }

  /// Stores an answer from the wizard, where an empty one means "not now".
  static void addAnswer({
    required String flavor,
    required String key,
    required String value,
  }) {
    if (value.isEmpty) return addMissing(flavor: flavor, key: key);
    addVariable(flavor: flavor, key: key, value: value);
  }

  /// Adds or updates a variable in the specified flavor's environment file.
  static void addVariable({
    required String flavor,
    required String key,
    String? value,
  }) {
    updateEnv(_getEnvFile(flavor), {key: value ?? ''});
  }

  /// Removes a variable from the shared file and every flavor's environment file.
  static void removeVariable(String key) {
    if (sharedVariables().containsKey(key)) {
      updateEnv(File(sharedPath), {key: null});
    }

    for (final flavor in flavors()) {
      updateEnv(_getEnvFile(flavor), {key: null});
    }
  }

  /// Gets the key-value pairs from the environment file of a specific flavor.
  static Map<String, String> getEnvKeyPair(String flavor) {
    return parseEnv(_getEnvFile(flavor), inherited: sharedVariables());
  }

  /// Deletes the environment file for a specific flavor.
  static void deleteEnvFile(String flavor) {
    final file = _getEnvFile(flavor);
    if (file.existsSync()) file.deleteSync();
  }

  /// Gets the list of all configured flavors.
  static List<String> flavors() => Config.getFlavors();

  /// Gets the configured flavors, or throws [CliException] if there are none.
  static List<String> requireFlavors() {
    final all = flavors();
    if (all.isEmpty) {
      throw CliException(
        'No flavors yet. Add one with "envflare flavor add <NAME>".',
      );
    }
    return all;
  }

  /// Checks that [flavor] is configured.
  static void checkFlavor(String flavor) {
    final all = requireFlavors();
    if (!all.contains(flavor)) {
      throw CliException(
        'Flavor "$flavor" not found. Flavors: ${all.join(', ')}',
      );
    }
  }

  /// The flavors that have a non-empty value of their own for [key].
  static List<String> flavorsWithValue(String key) => flavors()
      .where((flavor) => getEnvKeyPair(flavor)[key]?.trim().isNotEmpty ?? false)
      .toList();

  /// Gets the environment file for a specific flavor.
  ///
  /// Creates the .envs directory if it doesn't exist.
  static File _getEnvFile(String flavor) {
    _dir();
    return File(join('.envs', '$flavor.env'));
  }

  /// Gets the .envs directory, creating it if it doesn't exist.
  static Directory _dir() {
    final d = Directory('.envs');
    if (!d.existsSync()) d.createSync();
    return d;
  }
}
