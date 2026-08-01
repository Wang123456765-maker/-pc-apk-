abstract class RunningProcess {
  Stream<String> get stdoutLines;
  Stream<String> get stderrLines;
  Future<int> get exitCode;
  int get pid;
  Future<void> kill();
}

abstract class ProcessRunner {
  Future<RunningProcess> start(
    String executable,
    List<String> args, {
    String? workingDirectory,
  });
}
