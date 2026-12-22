# envflare_cli example

Set up a project with two flavors, `dev` and `prod`, and read the values from
type-safe Dart code.

## 1. Install

```bash
dart pub global activate envflare_cli
```

Add the code generation packages to your project's `pubspec.yaml`, then run
`dart pub get`:

```yaml
dependencies:
  envied: ^1.3.11

dev_dependencies:
  build_runner: ^2.13.1
  envied_generator: ^1.3.11
```

## 2. Create the flavors and keys

Run these from the project root:

```bash
envflare init

envflare flavor add dev
envflare flavor add prod

envflare add API_BASE_URL
envflare add DEBUG_MODE:bool
```

## 3. Set a value for each flavor

```bash
envflare set API_BASE_URL https://dev.api.com --flavor dev
envflare set API_BASE_URL https://api.com --flavor prod

envflare set DEBUG_MODE true --flavor dev
envflare set DEBUG_MODE false --flavor prod
```

The values are stored in `.envs/dev.env` and `.envs/prod.env`. `envflare init`
adds `.envs/` and the generated `lib/env/env.g.dart` to your `.gitignore`.

## 4. Validate and generate

```bash
envflare validate
# ✅ dev valid
# ✅ prod valid

envflare generate
# ✅ Generated successfully
```

`validate` exits with a non-zero code when a flavor has a missing or empty key.

## 5. Use the generated class

`envflare generate` creates `lib/env/env.dart`. Replace `my_app` with your
package name:

```dart
import 'package:my_app/env/env.dart';

void main() {
  print(Env.flavor);
  print(Env().apiBaseUrl);
  print(Env().debugMode); // A bool, because the key was added with :bool.
}
```

Choose the flavor with the `FLAVOR` define. Without it, the first flavor is
used. An unknown name throws an error.

```bash
flutter run --dart-define=FLAVOR=prod

# or, for a plain Dart app:
dart run -DFLAVOR=prod bin/main.dart
```
