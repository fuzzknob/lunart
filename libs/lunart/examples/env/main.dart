import 'package:lunart/lunart.dart';

final envs = (
  env: Env.getEnv('ENV'),
  anotherKey: Env.getEnv('ANOTHER_KEY'),
  optionalKey: Env.getEnv('OPTIONAL_KEY', 'Default value'),
);

void main() {
  // Loads .env file
  Env.load();

  print('KEY=${envs.env}');
  print('ANOTHER_KEY=${envs.anotherKey}');
  print('OPTIONAL_KEY=${envs.optionalKey}');
}
