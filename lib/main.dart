import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/services/multiplayer_service.dart';
import 'data/services/pwa_install_service.dart';
import 'data/services/settings_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/features/game/view_models/game_view_model.dart';
import 'ui/features/game/views/game_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.bgDark,
    ),
  );
  runApp(const BelyMonopolyApp());
}

class BelyMonopolyApp extends StatefulWidget {
  const BelyMonopolyApp({
    super.key,
    this.viewModel,
    this.pwaInstallService,
    this.settingsService,
    this.multiplayerService,
  });

  final GameViewModel? viewModel;
  final PwaInstallService? pwaInstallService;
  final SettingsService? settingsService;
  final MultiplayerService? multiplayerService;

  @override
  State<BelyMonopolyApp> createState() => _BelyMonopolyAppState();
}

class _BelyMonopolyAppState extends State<BelyMonopolyApp> {
  late final GameViewModel _viewModel;
  late final PwaInstallService _pwaService;
  late final SettingsService _settingsService;
  late final MultiplayerService _multiplayerService;
  late final bool _ownsViewModel;
  late final bool _ownsSettings;
  late final bool _ownsMultiplayer;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _ownsSettings = widget.settingsService == null;
    _ownsMultiplayer = widget.multiplayerService == null;

    _viewModel = widget.viewModel ?? GameViewModel();
    _pwaService = widget.pwaInstallService ?? PwaInstallService();
    _settingsService = widget.settingsService ?? SettingsService();
    _multiplayerService = widget.multiplayerService ?? MultiplayerService();

    _multiplayerService.attachViewModel(_viewModel);
    _viewModel.initialize();
    _settingsService.initialize();

    _settingsService.addListener(_syncLobbyNickname);
  }

  void _syncLobbyNickname() {
    _multiplayerService.updateMyNickname(_settingsService.nickname);
  }

  @override
  void dispose() {
    _settingsService.removeListener(_syncLobbyNickname);
    if (_ownsMultiplayer) {
      _multiplayerService.dispose();
    }
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    if (_ownsSettings) {
      _settingsService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Монополия - Белый',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: GameScreen(
        viewModel: _viewModel,
        pwaService: _pwaService,
        settingsService: _settingsService,
        multiplayerService: _multiplayerService,
      ),
    );
  }
}
