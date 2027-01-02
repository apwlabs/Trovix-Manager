import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

final listingProvider = StreamProvider.autoDispose
    .family<List<FileSystemEntity>, String>((ref, path) async* {
      final items = <FileSystemEntity>[];
      await for (final e in Directory(path).list(followLinks: false)) {
        items.add(e);
        if (items.length % 500 == 0) yield List.of(items);
      }
      String key(FileSystemEntity e) =>
          '${e is Directory ? 0 : 1}${p.basename(e.path).toLowerCase()}';
      yield items..sort((a, b) => key(a).compareTo(key(b)));
    });

class FileList extends ConsumerWidget {
  const FileList({super.key, required this.path, required this.onOpen});
  final String path;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(listingProvider(path))) {
      AsyncValue(:final error?) => Center(child: Text('$error')),
      AsyncValue(:final value?) when value.isEmpty => const Center(
        child: Text('This folder is empty'),
      ),
      AsyncValue(:final value?) => ListView.builder(
        itemCount: value.length,
        itemExtent: 40,
        itemBuilder: (context, i) {
          final e = value[i];
          return ListTile(
            dense: true,
            leading: Icon(
              e is Directory
                  ? Icons.folder
                  : e is Link
                  ? Icons.link
                  : Icons.insert_drive_file_outlined,
            ),
            title: Text(p.basename(e.path), overflow: TextOverflow.ellipsis),
            onTap: e is Directory ? () => onOpen(e.path) : null,
          );
        },
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}
