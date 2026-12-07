import 'package:flutter/foundation.dart';

abstract class PwaInstallBridge {
  bool get isInstalled;
  bool get canPromptInstall;
  bool get isIosInstallable;
  Future<bool> promptInstall();
}

class _StubPwaInstallBridge implements PwaInstallBridge {
  @override
  bool get isInstalled => false;

  @override
  bool get canPromptInstall => false;

  @override
  bool get isIosInstallable => false;

  @override
  Future<bool> promptInstall() async => false;
}

PwaInstallBridge createPwaInstallBridge(VoidCallback onStateChanged) {
  return _StubPwaInstallBridge();
}
