import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

class TitleBar extends StatefulWidget implements PreferredSizeWidget {
  const TitleBar({
    super.key,
    required this.title,
    required this.actions,
    this.loading,
  });

  final String title;
  final Widget? loading;
  final List<Widget> actions;

  @override
  State<TitleBar> createState() => _TitleBarState();

  @override
  Size get preferredSize => const Size.fromHeight(44);
}

class _TitleBarState extends State<TitleBar> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.isMaximized().then(
      (value) => {if (mounted) setState(() => _maximized = value)},
    );
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Row(
        children: [
          const SizedBox(width: 8),
          widget.leading ??
              Icon(Icons.folder_rounded, color: theme.colorScheme.primary),
          Expanded(
            child: DragToMoveArea(
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ...widget.actions,
          const SizedBox(height: 24, child: VerticalDivider(width: 16)),
          _control('Minimise', Icons.remove, () => windowManager.minimize()),
          _control(
            _maximized ? 'Restore' : 'Maximise',
            _maximized ? Icons.filter_none : Icons.crop_square,
            () => _maximized
                ? windowManager.unmaximize()
                : windowManager.maximize(),
          ),
          _control(
            'Close',
            Icons.close,
            () => windowManager.close(),
            danger: true,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _control(
    String tip,
    IconData icon,
    VoidCallback onPressed, {
    bool danger = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: tip,
      onPressed: onPressed,
      iconSize: 18,
      icon: Icon(icon),
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => danger && states.contains(WidgetState.hovered)
              ? colors.error
              : null,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => danger && states.contains(WidgetState.hovered)
              ? colors.onError
              : colors.onSurface,
        ),
      ),
    );
  }
}
