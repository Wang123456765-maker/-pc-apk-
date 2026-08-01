import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'process_runner.dart';

class RealRunningProcess implements RunningProcess {
  RealRunningProcess(this._process)
      : stdoutLines = _process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter()),
        stderrLines = _process.stderr
            .transform(utf8.decoder)
            .transform(const LineSplitter());

  final Process _process;

  @override
  final Stream<String> stdoutLines;

  @override
  final Stream<String> stderrLines;

  @override
  Future<int> get exitCode => _process.exitCode;

  @override
  int get pid => _process.pid;

  @override
  Future<void> kill() async {
    _process.kill();
  }
}

class RealProcessRunner implements ProcessRunner {
  @override
  Future<RunningProcess> start(
    String executable,
    List<String> args, {
    String? workingDirectory,
  }) async {
    final process = await Process.start(
      executable,
      args,
      workingDirectory: workingDirectory,
      runInShell: false,
    );
    return RealRunningProcess(process);
  }
}
