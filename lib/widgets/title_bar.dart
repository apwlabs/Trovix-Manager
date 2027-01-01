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
    return Material();
  }
}
