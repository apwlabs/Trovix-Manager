import 'package:file_manager/widgets/title_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/commands/app_commands.dart';
import '../../core/theme/app_theme.dart';
import 'pane_view.dart';
import 'workspace_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceProvider);
    final ws = ref.read(workspaceProvider.notifier);
    final theme = ref.read(themeProvider.notifier);
    final width = MediaQuery.sizeOf(context).width;
    final places = [
      ('Home', Icons.home_outlined, ref.watch(homeProvider)),
      ('File system', Icons.storage_outlined, '/'),
      ('Temporary', Icons.timelapse, '/tmp'),
    ];
    final found = places.indexWhere((e) => e.$3 == state.pane.tab.path);
    final selected = found < 0 ? null : found;

    return CallbackShortcuts(
      bindings: appShortcuts(ws),
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: TitleBar(
            title: '${p.posix.basename(state.pane.tab.path)} · Files',
            leading: width >= 640
                ? null
                : Builder(
                    builder: (context) => IconButton(
                      tooltip: 'Places',
                      onPressed: () => Scaffold.of(context).openDrawer(),
                      icon: Icon(Icons.menu),
                    ),
                  ),
            actions: [
              IconButton(
                tooltip: 'Dual pane (F3)',
                isSelected: state.dual,
                onPressed: ws.toggleDual,
                icon: const Icon(Icons.vertical_split_outlined),
              ),
              IconButton(
                tooltip: 'Theme: ${ref.watch(themeProvider).mode.name}',
                onPressed: theme.cycleMode,
                icon: const Icon(Icons.brightness_6_outlined),
              ),
              IconButton(
                tooltip: 'High contrast',
                isSelected: ref.watch(themeProvider).highContrast,
                onPressed: theme.toggleContrast,
                icon: const Icon(Icons.contrast),
              ),
            ],
          ),
          drawer: width >= 640
              ? null
              : Builder(
                  builder: (context) => NavigationDrawer(
                    selectedIndex: selected,
                    onDestinationSelected: (i) {
                      Navigator.pop(context);
                      ws.navigate(places[i].$3);
                    },
                    children: [
                      for (final e in places)
                        NavigationDrawerDestination(
                          icon: Icon(e.$2),
                          label: Text(e.$1),
                        ),
                    ],
                  ),
                ),
          body: Row(
            children: [
              if (width >= 640) ...[
                NavigationRail(
                  extended: width >= 1200,
                  selectedIndex: selected,
                  onDestinationSelected: (i) => ws.navigate(places[i].$3),
                  destinations: [
                    for (final e in places)
                      NavigationRailDestination(
                        icon: Icon(e.$2),
                        label: Text(e.$1),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    if (!state.dual) return const PaneView(index: 0);
                    if (box.maxWidth < 700) {
                      return PaneView(
                        key: ValueKey(state.active),
                        index: state.active,
                      );
                    }
                    final usable = box.maxWidth - 8;
                    return Row(
                      children: [
                        SizedBox(
                          width: usable * _split,
                          child: const PaneView(index: 0),
                        ),
                        MouseRegion(
                          cursor: SystemMouseCursors.resizeColumn,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onHorizontalDragUpdate: (d) => setState(
                              () => _split = (_split + d.delta.dx / usable)
                                  .clamp(0.25, 0.75),
                            ),
                            child: const VerticalDivider(width: 8),
                          ),
                        ),
                        const Expanded(child: PaneView(index: 1)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
