import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../features/shell/workspace_controller.dart';

Map<ShortcutActivator, VoidCallback> appShortcuts(WorkspaceController ws) => {
  const SingleActivator(LogicalKeyboardKey.keyT, control: true): ws.newTab,
  const SingleActivator(LogicalKeyboardKey.keyW, control: true): ws.closeTab,
  const SingleActivator(LogicalKeyboardKey.tab, control: true): ws.nextTab,
  const SingleActivator(LogicalKeyboardKey.keyL, control: true): () =>
      ws.setEditing(true),
  const SingleActivator(LogicalKeyboardKey.arrowLeft, control: true): () =>
      ws.back,
  const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): ws.forward,
  const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): ws.up,
  const SingleActivator(LogicalKeyboardKey.f3): ws.toggleDual,
  const SingleActivator(LogicalKeyboardKey.f6): ws.switchPane,
};
