import 'package:file_manager/features/browser/file_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'workspace_controller.dart';

class PaneView extends ConsumerWidget {
  const PaneView({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkspaceState state = ref.watch(workspaceProvider);
    final WorkspaceController ws = ref.read(workspaceProvider.notifier);
    final PaneState pane = state.panes[index];
    final bool active = state.active == index;
    final ColorScheme colors = Theme.of(context).colorScheme;

    VoidCallback here(VoidCallback action) => () {
      ws.activate(index);
      action();
    };

    final List<String> parts = p.posix.split(pane.tab.path);

    return Listener(
      onPointerDown: (_) => ws.activate(index),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              width: 3,
              color: active && state.dual ? colors.primary : Colors.transparent,
            ),
          ),
        ),
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, tab) in pane.tabs.indexed)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: InputChip(
                        label: Text(p.posix.basename(tab.path)),
                        tooltip: tab.path,
                        selected: i == pane.active,
                        onPressed: here(() => ws.selectTab(i)),
                        onDeleted: pane.tabs.length > 1
                            ? here(() => ws.closeTab(i))
                            : null,
                      ),
                    ),
                  IconButton(
                    tooltip: 'New tab (Ctrl+T)',
                    onPressed: here(ws.newTab),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Back (Alt+Left)',
                  onPressed: pane.tab.canBack ? here(ws.back) : null,
                  icon: const Icon(Icons.arrow_back),
                ),
                IconButton(
                  tooltip: 'Forward (Alt+Right)',
                  onPressed: pane.tab.canForward ? here(ws.forward) : null,
                  icon: const Icon(Icons.arrow_forward),
                ),
                IconButton(
                  tooltip: 'Up (Alt+Up)',
                  onPressed: here(ws.up),
                  icon: const Icon(Icons.arrow_upward),
                ),
                Expanded(
                  child: active && state.editing
                      ? TextFormField(
                          key: ValueKey(pane.tab.path),
                          initialValue: pane.tab.path,
                          autofocus: true,
                          onFieldSubmitted: ws.navigate,
                          onTapOutside: (_) => ws.setEditing(false),
                          decoration: const InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        )
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            reverse: true,
                            child: Row(
                              children: [
                                for (var i = 0; i < parts.length; i++)
                                  TextButton(
                                    onPressed: here(
                                      () => ws.navigate(
                                        p.posix.joinAll(parts.take(i + 1)),
                                      ),
                                    ),
                                    child: Text(i == 0 ? '/' : parts[i]),
                                  ),
                              ],
                            ),
                          ),
                        ),
                ),
                IconButton(
                  tooltip: 'Edit location (Ctrl+L)',
                  onPressed: here(() => ws.setEditing(true)),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: FileList(
                path: pane.tab.path,
                onOpen: (path) {
                  ws.activate(index);
                  ws.navigate(path);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
