enum LogLevelEnum {
  trace(0),
  debug(10),
  info(20),
  notice(25),
  warning(30),
  error(40),
  critical(50),
  fatal(60);

  const LogLevelEnum(this.priority);

  final int priority;

  String get label => name.toUpperCase();

  bool get isError => priority >= LogLevelEnum.error.priority;

  bool isAtLeast(LogLevelEnum minimum) {
    return priority >= minimum.priority;
  }
}
