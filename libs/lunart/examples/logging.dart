import 'package:lunart/lunart.dart';

void main() {
  Log.log('Ahoy this is a log', context: {'message': 'Hello'});
  Log.info('This is some information about the log that is being printed.');
  Log.debug('Debug log', context: {'timeStart': DateTime.now()});
  Log.warn('This is your warning!');
  Log.error('Oh no! Something broke again, hope its not critical.');
}
