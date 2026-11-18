import '../enums/method.dart';
import '../exceptions/exception.dart';
import '../request.dart';
import '../response.dart';
import '../types.dart';
import '../libs/log.dart';

void _printRequestLog({
  required Method method,
  required int statusCode,
  required String path,
  required Duration elapsed,
}) {
  final message =
      '[$method] $path $statusCode took ${elapsed.inMilliseconds}ms';
  if (statusCode >= 500) {
    return Log.error(message);
  }

  Log.log(message);
}

Future requestLogger(Request request, Next next) async {
  final watch = Stopwatch()..start();

  try {
    final response = await next();
    var statusCode = 200;

    if (response is Response) {
      statusCode = response.statusCode;
    }

    _printRequestLog(
      method: request.method,
      path: request.path,
      elapsed: watch.elapsed,
      statusCode: statusCode,
    );

    return response;
  } on LunartException catch (e) {
    _printRequestLog(
      method: request.method,
      path: request.path,
      elapsed: watch.elapsed,
      statusCode: e.statusCode,
    );

    rethrow;
  } catch (e) {
    _printRequestLog(
      method: request.method,
      path: request.path,
      elapsed: watch.elapsed,
      statusCode: 500,
    );
    rethrow;
  } finally {
    watch.stop();
  }
}
