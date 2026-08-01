enum TaskStatus {
  parsing,
  awaitingSelection,
  queued,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

extension TaskStatusX on TaskStatus {
  String get storageName => name;
  static TaskStatus fromStorage(String raw) =>
      TaskStatus.values.firstWhere((e) => e.name == raw, orElse: () => TaskStatus.failed);
}
