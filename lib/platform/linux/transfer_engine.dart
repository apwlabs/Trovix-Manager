import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef _Start = Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, int);
typedef _StartC = Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Int32);
typedef _Int = int Function(Pointer<Void>);
typedef _IntC = Int32 Function(Pointer<Void>);
typedef _U64C = Uint64 Function(Pointer<Void>);
typedef _Void = void Function(Pointer<Void>);
typedef _VoidC = Void Function(Pointer<Void>);

typedef TransferProgress = ({int done, int total, bool cancelled});
typedef TransferJob = ({
  Stream<TransferProgress> progress,
  void Function() cancel,
});

class TransferException implements Exception {
  TransferException(this.code);
  final int code;
  @override
  String toString() => switch (code) {
    2 => 'File not found',
    13 => 'Permission denied',
    17 => 'Destination already exists',
    22 => 'Destination is inside the source',
    28 => 'No space left on device',
    30 => 'Read-only file system',
    95 => 'Unsupported file type',
    107 => 'Drive disconnected',
    _ => 'Transfer failed (errno $code)',
  };
}

class TransferEngine {
  TransferEngine([String? path])
    : _lib = DynamicLibrary.open(
        path ??
            '${File(Platform.resolvedExecutable).parent.path}/lib/libfm_native.so',
      );
  final DynamicLibrary _lib;

  late final _start = _lib.lookupFunction<_StartC, _Start>('fm_start');
  late final _state = _lib.lookupFunction<_IntC, _Int>('fm_state');
  late final _error = _lib.lookupFunction<_IntC, _Int>('fm_error');
  late final _done = _lib.lookupFunction<_U64C, _Int>('fm_done');
  late final _total = _lib.lookupFunction<_U64C, _Int>('fm_total');
  late final _cancel = _lib.lookupFunction<_VoidC, _Void>('fm_cancel');
  late final _free = _lib.lookupFunction<_VoidC, _Void>('fm_free');

  TransferJob start(String from, String to, {bool move = false}) {
    final a = from.toNativeUtf8(), b = to.toNativeUtf8();
    final job = _start(a, b, move ? 1 : 0);
    malloc.free(a);
    malloc.free(b);

    final events = StreamController<TransferProgress>();
    var finished = false;
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      final state = _state(job);
      events.add((done: _done(job), total: _total(job), cancelled: state == 3));
      if (state == 0) return;
      finished = true;
      timer.cancel();
      if (state == 2) events.addError(TransferException(_error(job)));
      _free(job);
      events.close();
    });
    return (
      progress: events.stream,
      cancel: () {
        if (!finished) _cancel(job);
      },
    );
  }
}
