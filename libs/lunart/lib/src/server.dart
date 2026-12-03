import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'interfaces/response_thief.dart';
import 'libs/log.dart';
import 'enums/method.dart';
import 'interfaces/request_handler.dart';
import 'exceptions/exception.dart';
import 'response_resolver.dart';
import 'types.dart';
import 'request.dart';
import 'cookie.dart';
import 'response.dart';
import 'utils.dart';

class Server {
  late final RequestHandler router;
  final List<Middleware> globalMiddlewares = [];
  final ResponseTypeResolver resTypeResolver = ResponseTypeResolver();

  Server use(Middleware middleware) {
    globalMiddlewares.add(middleware);

    return this;
  }

  Server registerResponseResolver<T>(ResponseResolver<T> resolver) {
    resTypeResolver.register<T>(resolver);

    return this;
  }

  Future<Server> serve(
    RequestHandler router, {
    int port = 8000,
    String host = '0.0.0.0',
    ServerIsolatesMode isolatesMode = .singleIsolate,
    int isolates = 1,
  }) async {
    this.router = router;

    if (isolatesMode == .coreBounded) {
      isolates = Platform.numberOfProcessors - 1;
    }

    final isMultiIsolate = isolates > 1 && isolatesMode != .singleIsolate;

    if (isMultiIsolate) {
      for (int i = 1; i < isolates; i++) {
        await Isolate.spawn(
          _spawnServer,
          _ServerOptions(
            id: i,
            host: host,
            port: port,
            shared: true,
          ),
        );
      }
    }

    _spawnServer(
      .new(id: 0, host: host, port: port, shared: isMultiIsolate),
    );

    return this;
  }

  Future<Request> makeLunartRequest(HttpRequest httpRequest) async {
    final headers = <String, String>{};

    httpRequest.headers.forEach((name, values) {
      headers[name.toLowerCase()] = values.join(', ');
    });

    final cookies = <String, LunartCookie>{};

    for (final cookie in httpRequest.cookies) {
      cookies[cookie.name.toLowerCase()] = LunartCookie.fromIOCoookie(cookie);
    }

    return Request(
      headers: headers,
      method: Method.fromString(httpRequest.method),
      path: httpRequest.uri.path,
      queries: httpRequest.uri.queryParameters,
      contentType: httpRequest.headers.contentType,
      certificate: httpRequest.certificate,
      connectionInfo: httpRequest.connectionInfo,
      cookies: cookies,
      getRawBody: () async {
        final builder = BytesBuilder(copy: false);

        await for (final byte in httpRequest) {
          builder.add(byte);
        }

        return builder.toBytes();
      },
    );
  }

  void handleRequest(HttpRequest httpRequest) async {
    try {
      final request = await makeLunartRequest(httpRequest);
      final response = await invokeHandler(
        request: request,
        middlewares: globalMiddlewares,
        handler: router.handleRequest,
      );

      final lunartResponse = await resTypeResolver.resolve(response);

      await writeResponse(lunartResponse, httpRequest.response);
    } catch (e, stackTrace) {
      _handleServerError(e, stackTrace, httpRequest.response);
    }
  }

  Stream<List<int>> getStreamedResponse(Stream stream) {
    Stream<List<int>>? resStream;

    if (stream is Stream<List<int>>) {
      resStream = stream;
    } else if (stream is Stream<String>) {
      resStream = stream.map((s) => s.codeUnits);
    } else if (stream is Stream<Uint8List>) {
      resStream = stream.map((s) => s.toList());
    }

    if (resStream == null) {
      throw LunartException(
        message: 'Unsupported stream type: ${stream.runtimeType}',
      );
    }

    return resStream;
  }

  Future<void> writeResponse(
    Response response,
    HttpResponse httpResponse,
  ) async {
    httpResponse.statusCode = response.statusCode;

    for (final entry in response.getHeaders().entries) {
      httpResponse.headers.set(entry.key, entry.value);
    }

    for (final cookie in response.cookies) {
      if (cookie.signed && !cookie.hasSigned) {
        throw Exception(
          'Cookie "${cookie.name}" wasn\'t signed. Have you added the `signedCookie` middleware?',
        );
      }

      final httpCookie = Cookie(cookie.name, cookie.value);

      httpCookie.domain = cookie.domain;
      httpCookie.expires = cookie.expires;
      httpCookie.httpOnly = cookie.httpOnly;
      httpCookie.maxAge = cookie.maxAge?.inSeconds;
      httpCookie.path = cookie.path;
      httpCookie.sameSite = cookie.sameSite;
      httpCookie.secure = cookie.secure;
      httpResponse.cookies.add(httpCookie);
    }

    httpResponse.bufferOutput = response.bufferResponse;

    // Handover the response to [ResponseThief] implementations
    if (response.body is ResponseThief) {
      final rt = response.body as ResponseThief;

      await rt.writeResponse(httpResponse, response);

      return;
    }

    if (response.body is Stream) {
      await httpResponse.addStream(
        getStreamedResponse(response.body as Stream),
      );
    } else {
      httpResponse.write(response.body);
    }

    await httpResponse.close();
  }

  void _spawnServer(_ServerOptions options) async {
    final httpServer = await HttpServer.bind(
      options.host,
      options.port,
      shared: options.shared,
    );

    httpServer.listen(handleRequest);
  }

  void _handleServerError(
    Object? e,
    StackTrace stackTrace,
    HttpResponse httpResponse,
  ) async {
    try {
      Log.error('Error: $e', stackTrace: stackTrace);

      await writeResponse(
        Res.status(500).text('Internal Server Error'),
        httpResponse,
      );
    } catch (e) {
      await httpResponse.close();
    }
  }
}

class _ServerOptions({
  required final int id,
  required final String host,
  required final int port,
  var bool shared = false,
});

enum ServerIsolatesMode {
  singleIsolate,
  multiIsolate,
  coreBounded,
}
