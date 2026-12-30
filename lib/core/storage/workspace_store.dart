import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_data.dart';
import 'workspace_json.dart';

class WorkspaceStore {
  WorkspaceStore.inMemory() : _file = null, initial = const WorkspaceData();

  WorkspaceStore._(this._file, this.initial);

  final File? _file;
  final WorkspaceData initial;

  static Future<WorkspaceStore> open(Directory directory) async {
    await directory.create(recursive: true);
    final file = File(
      '${directory.path}${Platform.pathSeparator}flexe-workspace.json',
    );
    final data = await file.exists()
        ? decodeWorkspace(await file.readAsString())
        : const WorkspaceData();
    return WorkspaceStore._(file, data);
  }

  Future<void> save(WorkspaceData data) async {
    final file = _file;
    if (file == null) return;
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(encodeWorkspace(data), flush: true);
    await temporary.rename(file.path);
  }
}

final workspaceStoreProvider = Provider<WorkspaceStore>(
  (ref) => WorkspaceStore.inMemory(),
);

class WorkspaceController extends Notifier<WorkspaceData> {
  Future<void> _pending = Future.value();

  @override
  WorkspaceData build() => ref.watch(workspaceStoreProvider).initial;

  /// Compute from the last committed data. Release and history must commit together.
  Future<bool> commit(WorkspaceData Function(WorkspaceData) change) {
    final request = _pending.then((_) async {
      if (!ref.mounted) return false;
      final next = change(state);
      if (identical(next, state)) return true;
      try {
        await ref.read(workspaceStoreProvider).save(next);
      } on FileSystemException {
        return false;
      }
      if (ref.mounted) state = next;
      return true;
    });
    _pending = request.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return request;
  }
}

final workspaceControllerProvider =
    NotifierProvider<WorkspaceController, WorkspaceData>(
      WorkspaceController.new,
    );
