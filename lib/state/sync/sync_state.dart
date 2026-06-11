abstract class SyncState {}

class SyncIdle extends SyncState {}

class SyncProcessing extends SyncState {}

class SyncCompleted extends SyncState {
  final List<String> outcomes;
  SyncCompleted(this.outcomes);
}
