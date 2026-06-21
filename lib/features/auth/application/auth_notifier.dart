import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/providers.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../data/current_user.dart';

/// AuthRepository provider。
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioClientProvider));
});

/// 全局认证状态。
class AuthState {
  const AuthState({
    this.currentUser,
    this.isAuthenticated = false,
    this.userLoaded = false,
    this.isLoading = false,
  });

  /// 当前用户（GET /auth/me/ 返回）。
  final CurrentUser? currentUser;

  /// 是否持有 access token。
  final bool isAuthenticated;

  /// 是否已加载过当前用户。
  final bool userLoaded;

  /// 加载中标志。
  final bool isLoading;

  AuthState copyWith({
    CurrentUser? currentUser,
    bool? isAuthenticated,
    bool? userLoaded,
    bool? isLoading,
    bool clearUser = false,
  }) {
    return AuthState(
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      userLoaded: userLoaded ?? this.userLoaded,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  // 便捷 getters（对齐 Web auth store）。
  String? get role => currentUser?.role;
  String? get roleDisplay => currentUser?.roleDisplay;
  bool get isModeratorOrAbove => currentUser?.isModeratorOrAbove ?? false;
  bool get isReviewApproved => currentUser?.isReviewApproved ?? false;
  bool get isAccountNormal => currentUser?.isAccountNormal ?? false;
  bool get isAccountBanned => currentUser?.isAccountBanned ?? false;
  bool get isAccountRestricted => currentUser?.isAccountRestricted ?? false;

  /// 可进入内部社区。
  bool get canAccessInternal => currentUser?.canAccessInternal ?? false;

  /// 可启用实时刷新（认证 + 审核通过 + 账号正常）。
  bool get canUseRealtime => isAuthenticated && canAccessInternal;
}

/// 认证状态管理。
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required AuthRepository repository,
    required TokenStorage tokenStorage,
    required DioClient dioClient,
    Future<void> Function(String accountId)? onClearUserCache,
  })  : _repository = repository,
        _tokenStorage = tokenStorage,
        _dioClient = dioClient,
        _onClearUserCache = onClearUserCache,
        super(const AuthState()) {
    // 注入刷新失败回调：清空登录态。
    _dioClient.onAuthFailure = () {
      clearAuth();
    };
  }

  final AuthRepository _repository;
  final TokenStorage _tokenStorage;
  final DioClient _dioClient;

  /// 登出时清理该用户本地缓存（Drift 实体 + KV）。由 provider 注入，避免 auth 直依赖 cache 层。
  final Future<void> Function(String accountId)? _onClearUserCache;

  /// 应用启动时调用：读取本地 token，决定是否已认证并尝试加载当前用户。
  Future<void> bootstrap() async {
    final hasAccess = await _tokenStorage.hasAccess;
    state = state.copyWith(isAuthenticated: hasAccess);
    if (hasAccess) {
      await loadCurrentUser();
    }
  }

  /// 登录并加载当前用户。
  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true);
    try {
      final tokens = await _repository.login(email: email, password: password);
      await _tokenStorage.saveTokens(access: tokens.access, refresh: tokens.refresh);
      state = state.copyWith(isAuthenticated: true);
      await loadCurrentUser();
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  /// 加载当前用户。容错逻辑（复刻 Web）：
  /// 先调 /auth/me/；失败则尝试 refresh；refresh 成功再调一次 /auth/me/；仍失败则 clearAuth。
  Future<void> loadCurrentUser() async {
    try {
      final user = await _repository.me();
      state = state.copyWith(currentUser: user, userLoaded: true, isAuthenticated: true);
    } catch (_) {
      // dio 拦截器已处理 401 刷新；走到这里说明刷新也失败或其它错误。
      // 二次兜底：若仍持有 token 再试一次（拦截器刷新过 access 的场景）。
      try {
        final hasAccess = await _tokenStorage.hasAccess;
        if (hasAccess) {
          final user = await _repository.me();
          state = state.copyWith(currentUser: user, userLoaded: true, isAuthenticated: true);
          return;
        }
      } catch (_) {
        // 落到清空。
      }
      await clearAuth();
    }
  }

  /// 退出登录：清空 token + 用户 + 标记未认证。
  Future<void> logout() async {
    await clearAuth();
  }

  /// 清空认证态。
  Future<void> clearAuth() async {
    // 先取当前用户 accountId，清理其本地缓存（Drift 实体 + KV），再清 token。
    final accountId = state.currentUser?.accountId;
    if (accountId != null && accountId.isNotEmpty) {
      try {
        await _onClearUserCache?.call(accountId);
      } catch (_) {
        // 缓存清理失败不应阻断登出。
      }
    }
    await _tokenStorage.clear();
    if (mounted) {
      state = const AuthState(userLoaded: true);
    }
  }
}

/// 全局 AuthNotifier provider。
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    repository: ref.watch(authRepositoryProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    dioClient: ref.watch(dioClientProvider),
    onClearUserCache: (accountId) =>
        ref.read(cacheStoreProvider).clearUser(accountId),
  );
});
