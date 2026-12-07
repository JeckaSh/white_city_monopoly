import 'package:flutter/foundation.dart';

import 'pwa_install_bridge_stub.dart'
    if (dart.library.js_interop) 'pwa_install_bridge_web.dart';

class PwaInstallService extends ChangeNotifier {
  PwaInstallService() {
    _bridge = createPwaInstallBridge(notifyListeners);
  }

  late final PwaInstallBridge _bridge;

  bool get isInstalled => _bridge.isInstalled;
  bool get canPromptInstall => _bridge.canPromptInstall;
  bool get isIosInstallable => _bridge.isIosInstallable;
  bool get showInstallAction =>
      !isInstalled && (canPromptInstall || isIosInstallable);

  Future<bool> promptInstall() => _bridge.promptInstall();
}
