enum ANSIColors(final String code) {
  black('\x1b[0;30m'),
  red('\x1b[0;31m'),
  green('\x1b[0;32m'),
  yellow('\x1b[0;33m'),
  blue('\x1b[0;34m'),
  purple('\x1b[0;35m'),
  cyan('\x1b[0;36m'),
  white('\x1b[0;37m'),
}

enum LogType {
  log,
  debug,
  info,
  warn,
  error,
}

void _printLog(
  LogType type,
  String message, {
  Object? context = '',
  StackTrace? stackTrace,
}) {
  final (ANSIColors, String) prefix = switch (type) {
    (.log) => (.green, '  LOG'),
    (.debug) => (.black, 'DEBUG'),
    (.info) => (.blue, ' INFO'),
    (.warn) => (.yellow, ' WARN'),
    (.error) => (.red, 'ERROR'),
  };
  final (color, prefixText) = prefix;

  print(
    '${DateTime.now().toString()} ${color.code}$prefixText\x1b[0m: $message $context',
  );
  if (stackTrace != null) {
    print(stackTrace);
  }
}

typedef LogHandler = void Function(
  LogType type,
  String message, {
  Object? context,
  StackTrace? stackTrace,
});

class Logger({
  final LogHandler logHandler = _printLog,
}) {
  void log(
    String message, {
    Object? context = '',
  }) {
    logHandler(.log, message, context: context);
  }

  void debug(
    String message, {
    Object? context = '',
  }) {
    logHandler(.debug, message, context: context);
  }

  void info(
    String message, {
    Object? context = '',
  }) {
    logHandler(.info, message, context: context);
  }

  void warn(
    String message, {
    Object? context = '',
    StackTrace? stackTrace,
  }) {
    logHandler(
      .warn,
      message,
      context: context,
      stackTrace: stackTrace,
    );
  }

  void error(
    String message, {
    Object? context = '',
    StackTrace? stackTrace,
  }) {
    logHandler(
      .error,
      message,
      context: context,
      stackTrace: stackTrace,
    );
  }
}

class Log {
  static Logger logger = Logger();

  static void log(
    String message, {
    Object? context = '',
  }) {
    logger.log(message, context: context);
  }

  static void debug(
    String message, {
    Object? context = '',
  }) {
    logger.debug(message, context: context);
  }

  static void info(
    String message, {
    Object? context = '',
  }) {
    logger.info(message, context: context);
  }

  static void warn(
    String message, {
    Object? context = '',
    StackTrace? stackTrace,
  }) {
    logger.warn(
      message,
      context: context,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String message, {
    Object? context = '',
    StackTrace? stackTrace,
  }) {
    logger.error(
      message,
      context: context,
      stackTrace: stackTrace,
    );
  }
}
