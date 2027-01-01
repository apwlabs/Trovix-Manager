import 'package:file_manager/features/shell/workspace_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('navigation resolves paths and keeps history', () {
    final c = ProviderContainer(
        overrides: [homeProvider.overrideWithValue('/home/t')]);
    addTearDown(c.dispose);
    final ws = c.read(workspaceProvider.notifier);
    String path() => c.read(workspaceProvider).pane.tab.path;

    ws.navigate('docs/../music');
    expect(path(), '/home/t/music');
    ws.back();
    expect(path(), '/home/t');
    ws.forward();
    expect(path(), '/home/t/music');
    ws.navigate('~');
    expect(path(), '/home/t');
    ws.closeTab();
    expect(c.read(workspaceProvider).pane.tabs, hasLength(1));
  });
}