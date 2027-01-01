import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

final Provider<String> homeProvider = Provider<String>((_) => Platform.environment['HOME'] ?? '/');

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

class WorkspaceController extends Notifier<WorkspaceState> {
  @override
  WorkspaceState build() {
    final home = ref.watch(homeProvider);
    final pane = PaneState([
      TabState([home]),
    ]);
    return WorkspaceState([pane, pane]);
  }

  void _setPane(PaneState pane) {
    final panes = [...state.panes];
    panes[state.active] = pane;
    state = state.copyWith(panes: panes, editing: false);
  }

  void _setTab(TabState tab) {
    final tabs = [...state.pane.tabs];
    tabs[state.pane.active] = tab;
    _setPane(PaneState(tabs, state.pane.active));
  }

  void activate(int pane) {
    if (pane != state.active) {
      state = state.copyWith(active: pane, editing: false);
    }
  }

  void navigate(String input) {
    var target = input.trim();
    if (target.isEmpty) return setEditing(false);
    final home = ref.read(homeProvider);
    if (target == '~' || target.startsWith('~/')) {
      target = '$home${target.substring(1)}';
    }

    _setTab(
      state.pane.tab.go(
        p.posix.normalize(p.posix.join(state.pane.tab.path, target)),
      ),
    );
  }

  void back() => _setTab(state.pane.tab.step(-1));
  void forward() => _setTab(state.pane.tab.step(1));
  void up() => navigate(p.posix.dirname(state.pane.tab.path));
  void setEditing(bool value) => state = state.copyWith(editing: value);
  void toggleDual() =>
      state = state.copyWith(dual: !state.dual, active: 0, editing: false);
  void switchPane() {
    if (state.dual) activate(1 - state.active);
  }

  void newTab() => _setPane(
    PaneState([
      ...state.pane.tabs,
      TabState([state.pane.tab.path]),
    ], state.pane.tabs.length),
  );

  void selectTab(int i) => _setPane(PaneState(state.pane.tabs, i));

  void nextTab() => selectTab((state.pane.active + 1) % state.pane.tabs.length);

  void closeTab([int? i]) {
    final pane = state.pane;
    if (pane.tabs.length == 1) return;
    final index = i ?? pane.active;
    final tabs = [...pane.tabs]..removeAt(index);
    final active = index < pane.active ? pane.active - 1 : pane.active;
    _setPane(PaneState(tabs, active.clamp(0, tabs.length - 1)));
  }
}

final workspaceProvider = NotifierProvider<WorkspaceController, WorkspaceState>(
  WorkspaceController.new,
);
