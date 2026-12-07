import 'dart:js_interop';

import 'package:flutter/foundation.dart';

import 'pwa_install_bridge_stub.dart';
export 'pwa_install_bridge_stub.dart' show PwaInstallBridge;

@JS('pwaInstallBridge')
external _JsPwaInstallBridge? get _jsBridge;

extension type _JsPwaInstallBridge._(JSObject _) implements JSObject {
  external bool isInstalled();
  external bool canPromptInstall();
  external bool isIosInstallable();
  external JSPromise<JSBoolean> promptInstall();
  external void onStateChanged(JSFunction callback);
}

class _WebPwaInstallBridge implements PwaInstallBridge {
  _WebPwaInstallBridge(VoidCallback onChanged) {
    _jsBridge?.onStateChanged(onChanged.toJS);
  }

  @override
  bool get isInstalled => _jsBridge?.isInstalled() ?? false;

  @override
  bool get canPromptInstall => _jsBridge?.canPromptInstall() ?? false;

  @override
  bool get isIosInstallable => _jsBridge?.isIosInstallable() ?? false;

  @override
  Future<bool> promptInstall() async {
    final bridge = _jsBridge;
    if (bridge == null) return false;
    final result = await bridge.promptInstall().toDart;
    return result.toDart;
  }
}

PwaInstallBridge createPwaInstallBridge(VoidCallback onStateChanged) {
  return _WebPwaInstallBridge(onStateChanged);
}
