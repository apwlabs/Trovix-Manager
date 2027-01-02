import 'dart:io';

import 'package:file_manager/platform/linux/transfer_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('copies a tree, keeps links and refuses to overwrite', () async {
    final tmp = await Directory.systemTemp.createTemp('fm');
    addTearDown(() => tmp.delete(recursive: true));
    final lib = '${tmp.path}/libfm.so';
    final build = await Process.run('g++', [
      '-shared',
      '-fPIC',
      '-std=c++17',
      '-pthread',
      'linux/native/transfer.cpp',
      '-o',
      lib,
    ]);
    expect(build.exitCode, 0, reason: '${build.stderr}');

    final src = Directory('${tmp.path}/src')..createSync();
    File('${src.path}/a.txt').writeAsStringSync('hello');
    Link('${src.path}/link').createSync('a.txt');
    final dst = '${tmp.path}/dst';
    final engine = TransferEngine(lib);

    await engine.start(src.path, dst).progress.drain<void>();
    expect(File('$dst/a.txt').readAsStringSync(), 'hello');
    expect(Link('$dst/link').targetSync(), 'a.txt');
    await expectLater(
      engine.start(src.path, dst).progress.drain<void>(),
      throwsA(isA<TransferException>()),
    );
  });
}
