import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/session_store.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/checklists/data/checklist_repository.dart';
import '../features/items/data/item_repository.dart';
import '../features/items/presentation/pages/items_page.dart';
import '../features/me/data/me_repository.dart';
import '../features/me/presentation/pages/me_page.dart';
import '../features/packs/data/pack_repository.dart';
import '../shared/widgets/keyboard_dismiss_region.dart';
import 'theme.dart';

class PicpacApp extends StatefulWidget {
  const PicpacApp({
    super.key,
    AuthRepository? authRepository,
    ChecklistRepository? checklistRepository,
    ItemRepository? itemRepository,
    MeRepository? meRepository,
    PackRepository? packRepository,
    SessionStore? sessionStore,
  }) : _authRepositoryOverride = authRepository,
       _checklistRepositoryOverride = checklistRepository,
       _itemRepositoryOverride = itemRepository,
       _meRepositoryOverride = meRepository,
       _packRepositoryOverride = packRepository,
       _sessionStoreOverride = sessionStore;

  final AuthRepository? _authRepositoryOverride;
  final ChecklistRepository? _checklistRepositoryOverride;
  final ItemRepository? _itemRepositoryOverride;
  final MeRepository? _meRepositoryOverride;
  final PackRepository? _packRepositoryOverride;
  final SessionStore? _sessionStoreOverride;

  @override
  State<PicpacApp> createState() => _PicpacAppState();
}

class _PicpacAppState extends State<PicpacApp> {
  static const _launchDuration = Duration(seconds: 2);
  static const _launchImage = AssetImage('assets/launch-screen.png');
  final _useNativeSplash = defaultTargetPlatform == TargetPlatform.iOS;
  final _navigatorKey = GlobalKey<NavigatorState>();
  AuthSession? _session;
  bool _bootstrapping = true;
  late final ApiClient _apiClient;
  late final AuthRepository _authRepository;
  late final ChecklistRepository _checklistRepository;
  late final ItemRepository _itemRepository;
  late final MeRepository _meRepository;
  late final PackRepository _packRepository;
  late final SessionStore _sessionStore;

  @override
  void initState() {
    super.initState();
    _sessionStore = widget._sessionStoreOverride ?? SharedPrefsSessionStore();
    _apiClient = ApiClient(
      baseUrl: ApiConfig.baseUrl,
      accessTokenProvider: () => _session?.accessToken,
      onUnauthorized: _refreshSession,
      onSessionExpired: _handleSessionExpired,
    );
    _authRepository =
        widget._authRepositoryOverride ?? ApiAuthRepository(_apiClient);
    _checklistRepository =
        widget._checklistRepositoryOverride ??
        ApiChecklistRepository(_apiClient);
    _itemRepository =
        widget._itemRepositoryOverride ?? ApiItemRepository(_apiClient);
    _meRepository = widget._meRepositoryOverride ?? ApiMeRepository(_apiClient);
    _packRepository =
        widget._packRepositoryOverride ?? ApiPackRepository(_apiClient);
    _bootstrapSession();
  }

  Future<void> _bootstrapSession() async {
    // iOS already displays the full illustration. Android needs a Flutter
    // frame because the system splash only supports a masked icon on Android 12+.
    final binding = WidgetsBinding.instance;
    if (_useNativeSplash) binding.deferFirstFrame();
    final displayTime = Future<void>.delayed(_launchDuration);
    try {
      AuthSession? stored;
      try {
        stored = await _sessionStore.read();
      } catch (error) {
        debugPrint('Unable to restore session (${error.runtimeType})');
      }
      await displayTime;
      if (!mounted) return;
      setState(() {
        _session = stored;
        _bootstrapping = false;
      });
    } finally {
      if (_useNativeSplash) binding.allowFirstFrame();
    }
  }

  Future<void> _handleSessionExpired(String? requestToken) async {
    // Ignore late responses from requests belonging to a previous session.
    if (_session == null || _session!.accessToken != requestToken) return;
    await _resetSession();
  }

  Future<bool> _refreshSession() async {
    final previous = _session;
    if (previous == null || previous.refreshToken.isEmpty) return false;
    try {
      final refreshed = await _authRepository.refreshSession(
        refreshToken: previous.refreshToken,
      );
      if (!mounted || !identical(_session, previous)) return false;
      if (refreshed.accessToken.isEmpty) {
        throw ApiException('刷新登录状态失败，请重试');
      }
      final updated = AuthSession(
        accessToken: refreshed.accessToken,
        refreshToken: refreshed.refreshToken,
        user: previous.user,
      );
      _session = updated;
      await _sessionStore.write(updated);
      // A logout may have happened while persistence was in progress.
      if (_session == null) await _sessionStore.clear();
      return identical(_session, updated);
    } on ApiException catch (error) {
      if ([400, 401, 403, 404].contains(error.statusCode)) return false;
      rethrow; // A temporary network/server error must not erase the session.
    }
  }

  Future<void> _handleLoggedIn(AuthSession session) async {
    await _sessionStore.write(session);
    if (!mounted) return;
    setState(() {
      _session = session;
    });
  }

  Future<void> _handleLoggedOut() async {
    final refreshToken = _session?.refreshToken.trim() ?? '';
    if (refreshToken.isNotEmpty) {
      try {
        await _authRepository.logout(refreshToken: refreshToken);
      } catch (_) {}
    }
    await _resetSession();
  }

  Future<void> _resetSession() async {
    if (!mounted) return;
    setState(() {
      _session = null;
    });
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    await _sessionStore.clear();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: '物品',
      debugShowCheckedModeBanner: false,
      theme: PicpacTheme.light(),
      builder: (context, child) {
        // Keep the Navigator subtree stable while the stored session loads.
        // Inserting/removing its wrapper during startup can restart descendants.
        return MeSessionScope(
          authRepository: _authRepository,
          onLogout: _handleLoggedOut,
          onPasswordChanged: _resetSession,
          phone: _session?.user.phone ?? '',
          child: KeyboardDismissRegion(child: child ?? const SizedBox()),
        );
      },
      home: _bootstrapping
          ? _buildLaunchScreen()
          : _session == null
          ? LoginPage(
              authRepository: _authRepository,
              onLogin: (session) => _handleLoggedIn(session),
            )
          : ItemsPage(
              repository: _itemRepository,
              packRepository: _packRepository,
              checklistRepository: _checklistRepository,
              meRepository: _meRepository,
            ),
    );
  }

  Widget _buildLaunchScreen() {
    if (_useNativeSplash) return const SizedBox.shrink();
    return const ColoredBox(
      color: Color(0xFF1EA4AA),
      child: Image(image: _launchImage, fit: BoxFit.cover),
    );
  }
}
