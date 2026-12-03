import 'dart:io';

final _parsedEnvs = <String, String>{};

// Straight up copied from here
// https://github.com/motdotla/dotenv/blob/4c5450405612e4368e0d46d44da01942cf22a707/lib/main.js#L8
final _envLineRegex = RegExp(
  r'''(?:^|^)\s*(?:export\s+)?([\w.-]+)(?:\s*=\s*?|:\s+?)(\s*'(?:\\'|[^'])*'|\s*"(?:\\"|[^"])*"|\s*`(?:\\`|[^`])*`|[^#\r\n]+)?\s*(?:#.*)?(?:$|$)''',
  multiLine: true,
);
final _removeQuotesRegex = RegExp(r'''^(['"`])([\s\S]*)\1$''', multiLine: true);

class Env {
  static void load([String path = '.env']) {
    final envFile = File(path);

    if (!envFile.existsSync()) {
      return;
    }

    _parsedEnvs.addAll(_parseEnvFile(envFile));
  }

  static String? getEnv(String key, [String? defaultValue]) {
    return _parsedEnvs[key] ?? Platform.environment[key] ?? defaultValue;
  }
}

Map<String, String> _parseEnvFile(File envFile) {
  final content = envFile.readAsStringSync().replaceAll(RegExp(r'\r\n?'), '\n');
  final envs = <String, String>{};

  final matches = _envLineRegex.allMatches(content);

  for (final match in matches) {
    final key = match.group(1);

    if (key == null) continue;

    var value = match.group(2)?.trim() ?? '';

    if (value.isEmpty) {
      envs[key] = value;

      continue;
    }

    final hasDoubleQuotes = value[0] == '"';

    value = value.replaceAllMapped(_removeQuotesRegex, (m) => m.group(2)!);

    if (hasDoubleQuotes) {
      value = value.replaceAll(r'\n', '\n');
      value = value.replaceAll(r'\r', '\r');
    }

    envs[key] = value;
  }

  return envs;
}
