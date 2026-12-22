## 1.5.0

 - **FEAT**: protect values from accidental loss and guide first-time setup. ([0fbfea95](https://github.com/arkariz/envflare_cli/commit/0fbfea95293a03337a59e438289167527bc825f8))

## 1.4.0

 - **FEAT**: add --version, describe commands in help and print errors to stderr. ([a09137cd](https://github.com/arkariz/envflare_cli/commit/a09137cd17ee5bae3f6a68b94ed35f217f397258))

## 1.3.0

 - **FIX**: fail cleanly for a missing schema and an unknown flavor. ([b6974979](https://github.com/arkariz/envflare_cli/commit/b697497971b9a81c96f1988d6f17c476af15f6de))
 - **FEAT**: hide values in list unless --show-values is given. ([b8ef8c1a](https://github.com/arkariz/envflare_cli/commit/b8ef8c1a9c2a671ea6cc5f9a427e9d0c9ed8edf5))
 - **FEAT**: add value types to the schema. ([27434fce](https://github.com/arkariz/envflare_cli/commit/27434fcef2b8ebd9d0283212c6ba704dc773dd76))

## 1.2.0

 - **FIX**: run generate without dart on the PATH and show build errors. ([d514f753](https://github.com/arkariz/envflare_cli/commit/d514f753db482361427724698f43276956a26e18))
 - **FEAT**: reject an unknown FLAVOR and ignore env files in git. ([e3150b2b](https://github.com/arkariz/envflare_cli/commit/e3150b2b6aef572f06bec699be2a7ac24ca0e994))

## 1.1.1

 - **FIX**: keep env values intact and reject invalid input. ([3b03e016](https://github.com/arkariz/envflare_cli/commit/3b03e016282f5cd58081be24e407fecb938f9217))

## 1.1.0

 - **FIX**: generate valid code for a single flavor. ([04c485df](https://github.com/arkariz/envflare_cli/commit/04c485df155a0a61987afb89014c93380599dda4))
 - **FIX**: regenerate code when env values change. ([75f71715](https://github.com/arkariz/envflare_cli/commit/75f71715814a85c1ba2722f60ad129692d029ab8))
 - **FIX**: require Dart 3.9 and update tooling. ([cffea148](https://github.com/arkariz/envflare_cli/commit/cffea1481d43151f93a0355a64fb0300431ee9f9))
 - **FEAT**: add shared values inherited by every flavor. ([265bcaf7](https://github.com/arkariz/envflare_cli/commit/265bcaf7a04a89010d2e541ce125bb106123c91d))

## 1.0.2

 - **DOCS**: add package example and format code. ([79fcb742](https://github.com/arkariz/envflare_cli/commit/79fcb7429f93745ac6947682caf250526e1f0cb1))

## 1.0.1

 - **FIX**: add obfuscation to Envied decorators for flavors. ([0e61ccc1](https://github.com/arkariz/envflare_cli/commit/0e61ccc17deac32136c29c9b81afae3d3da3ef37))
 - **DOCS**: update README for improved clarity and feature presentation. ([76beeaba](https://github.com/arkariz/envflare_cli/commit/76beeaba8e92549a234c3caffe4af83934488108))

## 1.0.0

 - **FIX**: utilize EnvFile to process mutation of env files. ([7f572d82](https://github.com/arkariz/envflare_cli/commit/7f572d82b4fc870d009015da13ae8a9251fa7194))
 - **FIX**: utilize config to process adding and removing flavor. ([538bf2b5](https://github.com/arkariz/envflare_cli/commit/538bf2b578b89b0bf0653b20695569034cc02354))
 - **FIX**: utilize Schema to process adding and removing key. ([16e8f9f0](https://github.com/arkariz/envflare_cli/commit/16e8f9f02d5bd79cb939b17dda150b38bc3c474c))
 - **FEAT**: add wizard command to initialize, add flavor, add, env key, and remove env key. ([19974b44](https://github.com/arkariz/envflare_cli/commit/19974b44bb73da818a6535c69100b2b68aadd4eb))
 - **FEAT**: add help flag to all commands for improved usability. ([a536047c](https://github.com/arkariz/envflare_cli/commit/a536047c66f71f4ac282fa0be2af1b88ac076141))
 - **DOCS**: add contribution guidelines to CONTRIBUTION.md. ([442078ff](https://github.com/arkariz/envflare_cli/commit/442078ff60499247fe1468c47f7d93ac0214dc93))

## 0.1.4

 - **FIX**: correct class name from envflare_clierateCommand to EnvGenerateCommand. ([2dcb1d98](https://github.com/arkariz/envflare_cli/commit/2dcb1d9823d1dda0b4264668082c1136209c7285))
 - **FEAT**: enhance documentation across CLI components and utilities. ([64e0a2e4](https://github.com/arkariz/envflare_cli/commit/64e0a2e46d606c5c3fa1021567c5c550ce340ce0))

## 0.1.3

 - **FEAT**: improve ENV files validation logic to collect and report missing or empty keys. ([c1193616](https://github.com/arkariz/envflare_cli/commit/c1193616eea761d172cdc6f0d036084c4084933e))

---

## 0.1.2

 - **FEAT**: rename envgen to envflare_cli and update related references. ([60037068](https://github.com/arkariz/envflare_cli/commit/600370687350ef8dbd92fc09e20a4ed5f0ba5140))
 - **FEAT**: add help flag and usage information for CLI commands. ([957f7768](https://github.com/arkariz/envflare_cli/commit/957f7768f4f76c02a6f999ade389b3a666a662e1))
 - **FEAT**: add project structure with CLI commands and environment management. ([7ff66ea2](https://github.com/arkariz/envflare_cli/commit/7ff66ea255fca93b7b341cbabe9caa12841750ad))
 - **DOCS**: update README with detailed usage instructions and examples. ([9cc7bf3e](https://github.com/arkariz/envflare_cli/commit/9cc7bf3e5545ba4b94c2699c6997c27b3f12ab97))
 - **DOCS**: add MIT License to the project. ([a406674d](https://github.com/arkariz/envflare_cli/commit/a406674d4b4a2bd1e8eeb1f6e56553a18fb69967))

