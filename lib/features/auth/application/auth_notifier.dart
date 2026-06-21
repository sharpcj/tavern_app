import 'dart:convert';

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
  ///
  /// 离线/弱网友好：有 token 时先用本地缓存的用户快照恢复登录态（让无网络也能进入内容页），
  /// 再后台调 /auth/me/ 刷新；刷新失败若是网络错误则保留缓存登录态，不强制登出。
  ///
  /// 注意：此方法会 await 网络请求 loadCurrentUser()，仅供需要同步完成鉴权的场景使用。
  /// 冷启动首帧应改用 bootstrapLocal() + 后台 refreshCurrentUser()，避免网络阻塞首帧渲染。
  Future<void> bootstrap() async {
    await bootstrapLocal();
    if (state.isAuthenticated) {
      await loadCurrentUser();
    }
  }

  /// 冷启动用：仅做本地恢复（读 token + 缓存用户快照），不发起任何网络请求。
  ///
  /// 纯本地操作（毫秒级），适合在 runApp 前 await，保证首帧立即渲染 splash，
  /// 同时让 _enterApp 依赖的 isAuthenticated / canAccessInternal 已就绪。
  Future<void> bootstrapLocal() async {
    final hasAccess = await _tokenStorage.hasAccess;
    state = state.copyWith(isAuthenticated: hasAccess);
    if (hasAccess) {
      await _restoreCachedUser();
    }
  }

  /// 后台刷新当前用户（不阻塞首帧）。仅在已认证时发起 /auth/me/。
  Future<void> refreshCurrentUser() async {
    if (await _tokenStorage.hasAccess) {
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

  /// 加载当前用户。容错逻辑（复刻 Web + 离线增强）：
  /// 先调 /auth/me/；成功则刷新状态并缓存用户快照。
  /// 失败时区分错误类型：
  ///   - 网络错误（断网/超时，无后端响应）：保留 token 与已缓存的用户快照，不强制登出，
  ///     允许用户基于本地缓存继续使用，待恢复网络后自然刷新。
  ///   - 认证失效（token 已被拦截器清空 / 非网络类错误且无 token）：clearAuth。
  Future<void> loadCurrentUser() async {
    try {
      final user = await _repository.me();
      state = state.copyWith(currentUser: user, userLoaded: true, isAuthenticated: true);
      await _persistUser(user);
    } catch (err) {
      Object lastError = err;
      // 二次兜底：若仍持有 token 再试一次（拦截器刷新过 access 的场景）。
      try {
        final hasAccess = await _tokenStorage.hasAccess;
        if (hasAccess) {
          final user = await _repository.me();
          state = state.copyWith(currentUser: user, userLoaded: true, isAuthenticated: true);
          await _persistUser(user);
          return;
        }
      } catch (e2) {
        // 二次仍失败，落到下面的统一处理。
        lastError = e2;
      }
      // 网络错误：保留登录态与缓存用户，不强制登出。
      // me() 失败抛出的是 DioException（ApiException 包在其 error 字段），
      // 用 asApiException 统一提取后判断是否网络层错误。
      final stillHasAccess = await _tokenStorage.hasAccess;
      if (stillHasAccess && asApiException(lastError).isNetworkError) {
        // 若状态里还没有用户（缓存恢复也可能失败），再尝试一次从缓存恢复。
        if (state.currentUser == null) {
          await _restoreCachedUser();
        }
        // 标记已加载完成，避免路由一直停在「加载中」放行态。
        state = state.copyWith(userLoaded: true);
        return;
      }
      // 真正的认证失效：清空登录态。
      await clearAuth();
    }
  }

  /// 缓存当前用户快照到安全存储（含 PII，必须走 secure_storage）。
  Future<void> _persistUser(CurrentUser user) async {
    try {
      await _tokenStorage.saveUser(jsonEncode(user.toJson()));
    } catch (_) {
      // 缓存失败不应影响主流程。
    }
  }

  /// 从安全存储恢复缓存的用户快照填充状态（离线启动用）。
  Future<void> _restoreCachedUser() async {
    try {
      final raw = await _tokenStorage.readUser();
      if (raw == null || raw.isEmpty) return;
      final user = CurrentUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      state = state.copyWith(currentUser: user, userLoaded: true, isAuthenticated: true);
    } catch (_) {
      // 解析失败忽略，等待在线加载。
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
