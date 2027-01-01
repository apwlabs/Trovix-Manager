import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

final Provider<String> homeProvider = Provider<String>(
  (_) => Platform.environment['HOME'] ?? '/',
);

class TabState {
  const TabState(this.history, [this.index = 0]);
  final List<String> history;
  final int index;

  String get path => history[index];
  bool get canBack => index > 0;
  bool get canForward => index < history.length - 1;

  TabState go(String next) => next == path
      ? this
      : TabState([...history.take(index + 1), next], index + 1);

  TabState step(int delta) =>
      TabState(history, (index + delta).clamp(0, history.length - 1));
}

class PaneState {
  const PaneState(this.tabs, [this.active = 0]);
  final List<TabState> tabs;
  final int active;

  TabState get tab => tabs[active];
}

class WorkspaceState {
  const WorkspaceState(
    this.panes, {
    this.active = 0,
    this.dual = false,
    this.editing = false,
  });

  final List<PaneState> panes;
  final int active;
  final bool dual, editing;

  PaneState get pane => panes[active];

  WorkspaceState copyWith({
    List<PaneState>? panes,
    int? active,
    bool? dual,
    bool? editing,
  }) => WorkspaceState(
    panes ?? this.panes,
    active: active ?? this.active,
    dual: dual ?? this.dual,
    editing: editing ?? this.editing,
  );
}
