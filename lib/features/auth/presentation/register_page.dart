import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/auth_notifier.dart';
import '../data/auth_repository.dart';

/// 注册页（对齐 Web RegisterPage）。
///
/// 必填：email、password、password_confirm、real_name、nickname、high_school、high_school_class；
/// 选填：extra_info。必须勾选社区公约方可提交。注册不直接登录，需等待审核。
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  final _realName = TextEditingController();
  final _nickname = TextEditingController();
  final _highSchool = TextEditingController();
  final _highSchoolClass = TextEditingController();
  final _extraInfo = TextEditingController();

  bool _agreed = false;
  bool _submitting = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    _realName.dispose();
    _nickname.dispose();
    _highSchool.dispose();
    _highSchoolClass.dispose();
    _extraInfo.dispose();
    super.dispose();
  }

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return '请填写邮箱';
    final re = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!re.hasMatch(v.trim())) return '邮箱格式不正确';
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return '请填写密码';
    if (v.length < 8) return '密码至少 8 位';
    return null;
  }

  String? _validatePasswordConfirm(String? v) {
    if (v == null || v.isEmpty) return '请再次输入密码';
    if (v != _password.text) return '两次输入的密码不一致';
    return null;
  }

  String? _required(String? v, String msg) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  Future<void> _submit() async {
    if (!_agreed) {
      AppSnackbar.warning(context, '请先勾选同意社区公约');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.register(
        RegisterPayload(
          email: _email.text.trim(),
          password: _password.text,
          passwordConfirm: _passwordConfirm.text,
          realName: _realName.text.trim(),
          nickname: _nickname.text.trim(),
          highSchool: _highSchool.text.trim(),
          highSchoolClass: _highSchoolClass.text.trim(),
          extraInfo: _extraInfo.text.trim().isEmpty ? null : _extraInfo.text.trim(),
        ),
      );
      if (!mounted) return;
      AppSnackbar.success(context, '注册申请已提交，请等待管理员审核');
      context.go(AppRoutes.login);
    } catch (e) {
      if (!mounted) return;
      final api = asApiException(e);
      // 字段级错误优先提示，否则统一提示。
      final allFieldMsgs = api.fieldErrors?.values.expand((l) => l).toList();
      final fieldMsg = (allFieldMsgs != null && allFieldMsgs.isNotEmpty) ? allFieldMsgs.first : null;
      AppSnackbar.error(context, fieldMsg ?? '注册失败，请检查填写信息');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('注册账号')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '请使用邮箱注册，并填写真实身份资料。管理员审核通过后，才能进入班级社区。',
                  style: TextStyle(color: AppColors.textSecondary, height: 1.6),
                ),
                const SizedBox(height: 20),
                _field('邮箱', _email,
                    validator: _validateEmail,
                    keyboardType: TextInputType.emailAddress,
                    hint: 'name@example.com'),
                _field('密码', _password, validator: _validatePassword, obscure: true),
                _field('确认密码', _passwordConfirm,
                    validator: _validatePasswordConfirm, obscure: true),
                _field('真实姓名', _realName,
                    validator: (v) => _required(v, '请填写真实姓名'),
                    tip: '用于身份审核和活动实名，不会默认公开。可在个人资料中设置是否展示。'),
                _field('昵称', _nickname,
                    validator: (v) => _required(v, '请填写昵称'),
                    hint: '同学之间怎么称呼你',
                    tip: '发动态、评论时默认显示的名称。可随时在个人资料中修改。'),
                _field('高三所在学校', _highSchool,
                    validator: (v) => _required(v, '请填写高三所在学校')),
                _field('高三所在班级', _highSchoolClass,
                    validator: (v) => _required(v, '请填写高三所在班级'),
                    hint: '例如：高三一班'),
                _field('其它信息（选填）', _extraInfo,
                    maxLines: 3,
                    hint: '可填写班主任、座位、寝室、毕业后所在城市等辅助说明'),
                const SizedBox(height: 8),
                _infoBanner('注册后需等待管理员审核，审核通过后才算正式注册成功。'),
                const SizedBox(height: 12),
                _agreementCheckbox(),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_submitting || !_agreed) ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('提交注册'),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: const Text('已有账号，去登录'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    bool obscure = false,
    String? hint,
    String? tip,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            obscureText: obscure,
            maxLines: obscure ? 1 : maxLines,
            keyboardType: keyboardType,
            validator: validator,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: InputDecoration(hintText: hint),
          ),
          if (tip != null) ...[
            const SizedBox(height: 4),
            Text(tip, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
          ],
        ],
      ),
    );
  }

  Widget _agreementCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _agreed,
          onChanged: (v) => setState(() => _agreed = v ?? false),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('我已阅读并同意', style: TextStyle(color: AppColors.textContent)),
                GestureDetector(
                  onTap: () => context.push(AppRoutes.communityConvention),
                  child: const Text('《社区公约》',
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
                ),
                const Text('，理解本网站仅面向同班同学开放，注册信息将用于身份审核和社区治理。',
                    style: TextStyle(color: AppColors.textContent)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoBanner(String text) {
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
            child: Text(text,
                style: const TextStyle(fontSize: 13.5, color: AppColors.textContent, height: 1.6)),
          ),
        ],
      ),
    );
  }
}
