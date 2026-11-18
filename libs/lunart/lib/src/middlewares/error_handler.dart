import '../exceptions/exception.dart';
import '../libs/log.dart';
import '../types.dart';
import '../request.dart';
import '../response.dart';

Middleware errorHandler({
  bool logError = true,
  Function(Object, StackTrace)? onError,
}) {
  return (Request request, Next next) async {
    try {
      return await next();
    } on LunartException catch (e, stackTrace) {
      if (e.log && logError) {
        Log.error(e.message ?? 'Error: $e', stackTrace: stackTrace);
      }

      if (onError != null) {
        final res = onError(e, stackTrace);

        if (res != null) return res;
      }

      return _buildErrorResponse(e, request);
    } catch (e, stackTrace) {
      if (logError) {
        Log.error('Error: $e', stackTrace: stackTrace);
      }

      if (onError != null) {
        final res = onError(e, stackTrace);

        if (res != null) return res;
      }

      return _buildErrorResponse(
        LunartException(
          statusCode: 500,
          message: 'There was an unknown error',
          error: e,
          stackTrace: stackTrace,
        ),
        request,
      );
    }
  };
}

Response _buildErrorResponse(LunartException exception, Request request) {
  final acceptHeaders = request.header('Accept') ?? '';
  final message =
      exception.message ?? 'There was an ${exception.statusCode} error!';
  final response = Res.status(exception.statusCode);

  if (acceptHeaders.contains('application/json')) {
    return response.json({
      'message': message,
    });
  }

  if (acceptHeaders.contains('text/html')) {
    return response.html(
      '<h3 style="font-family: sans-serif,serif;">$message</h3>',
    );
  }

  return response.text(message);
}
