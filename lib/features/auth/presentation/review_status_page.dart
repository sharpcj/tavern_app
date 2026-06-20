import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../application/auth_notifier.dart';

/// 审核状态页（对齐 Web ReviewStatusPage）。
///
/// 展示账号标识/邮箱/真实姓名/学校/班级/审核状态/审核说明，提供刷新与退出登录。
class ReviewStatusPage extends ConsumerStatefulWidget {
  const ReviewStatusPage({super.key});

  @override
  ConsumerState<ReviewStatusPage> createState() => _ReviewStatusPageState();
}

class _ReviewStatusPageState extends ConsumerState<ReviewStatusPage> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      if (mounted) context.go(AppRoutes.login);
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).loadCurrentUser();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go(AppRoutes.login);
  }

  Color _tagColor(ReviewStatus s) {
    switch (s) {
      case ReviewStatus.approved:
        return AppColors.success;
      case ReviewStatus.rejected:
        return AppColors.danger;
      case ReviewStatus.needMoreInfo:
        return AppColors.warning;
      case ReviewStatus.pending:
        return AppColors.info;
    }
  }

  String _statusTip(ReviewStatus s) {
    switch (s) {
      case ReviewStatus.approved:
        return '账号已审核通过，可进入社区。';
      case ReviewStatus.rejected:
        return '账号审核未通过，如需申诉请联系管理员。';
      case ReviewStatus.needMoreInfo:
        return '管理员需要你补充资料，补充资料入口将在后续模块完善。';
      case ReviewStatus.pending:
        return '账号正在等待管理员审核，请耐心等待。';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('审核状态')),
      body: SafeArea(
        child: _loading && user == null
            ? const Center(child: CircularProgressIndicator())
            : user == null
                ? _emptyLogin()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoCard(user.accountId, user.email, user.realName,
                            user.highSchool, user.highSchoolClass,
                            user.reviewStatusEnum, user.reviewStatusDisplay, user.reviewMessage),
                        const SizedBox(height: 16),
                        _tipBanner(_statusTip(user.reviewStatusEnum)),
                        const SizedBox(height: 20),
                        if (user.canAccessInternal) ...[
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () => context.go(AppRoutes.home),
                              child: const Text('进入社区'),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: _loading ? null : _reload,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('刷新状态'),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _logout,
                              child: const Text('退出登录', style: TextStyle(color: AppColors.danger)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _emptyLogin() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_off_outlined, size: 56, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          const Text('请先登录', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('去登录'),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(
    String accountId,
    String email,
    String realName,
    String highSchool,
    String highSchoolClass,
    ReviewStatus status,
    String statusDisplay,
    String reviewMessage,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _row('账号标识', accountId),
          _row('邮箱', email),
          _row('真实姓名', realName),
          _row('高三所在学校', highSchool),
          _row('高三所在班级', highSchoolClass),
          _rowWidget('审核状态', _tag(statusDisplay.isEmpty ? status.label : statusDisplay, _tagColor(status))),
          if (reviewMessage.isNotEmpty) _row('审核说明', reviewMessage),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => _rowWidget(
        label,
        Text(value, style: const TextStyle(color: AppColors.textPrimary)),
      );

  Widget _rowWidget(String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Expanded(child: value),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500)),
    );
  }

  Widget _tipBanner(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13.5, color: AppColors.textContent, height: 1.6)),
          ),
        ],
      ),
    );
  }
}
