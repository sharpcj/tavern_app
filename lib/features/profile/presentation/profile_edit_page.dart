import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/profile_providers.dart';
import '../data/profile_models.dart';

/// 个人资料编辑页（对齐 Web ProfileEditPage）。
class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});
  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  bool _loading = true;
  bool _submitting = false;

  // 公开资料
  final _realName = TextEditingController();
  final _nickname = TextEditingController();
  final _city = TextEditingController();
  final _occupation = TextEditingController();
  final _bio = TextEditingController();
  bool _realNameVisible = false;
  bool _avatarVisible = true;
  int? _birthdayMonth;
  bool _showBirthday = false;
  String? _avatarUrl;
  String? _avatarPath;

  // 联系方式
  final _phone = TextEditingController();
  final _wechat = TextEditingController();
  ContactVisibility _phoneVis = ContactVisibility.onlyMe;
  ContactVisibility _wechatVis = ContactVisibility.onlyMe;
  ContactVisibility _emailVis = ContactVisibility.onlyMe;
  List<String> _contactVisibleTo = [];
  List<ClassmateListItem> _searchResults = [];
  bool _searchLoading = false;
  Timer? _searchDebounce;

  // ── 本地缓存（个人资料离线查看；PII 加密：phone/wechat/email）──
  static const _entityType = 'my_profile';
  static const _cacheKey = 'me';
  static const _piiKeys = {'phone', 'wechat', 'email'};
  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  /// 将一份 ProfileData 回填到表单状态（缓存命中和网络成功共用）。
  void _applyProfile(ProfileData p) {
    _realName.text = p.realName; _nickname.text = p.nickname; _city.text = p.city;
    _occupation.text = p.occupation; _bio.text = p.bio;
    _realNameVisible = p.realNameVisible; _avatarVisible = p.avatarVisible;
    _birthdayMonth = p.birthdayMonth; _showBirthday = p.showBirthday; _avatarUrl = p.avatarUrl;
    _phone.text = p.phone; _wechat.text = p.wechat;
    _phoneVis = ContactVisibility.fromValue(p.phoneVisibility);
    _wechatVis = ContactVisibility.fromValue(p.wechatVisibility);
    _emailVis = ContactVisibility.fromValue(p.emailVisibility);
    _contactVisibleTo = List.from(p.contactVisibleTo);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _realName.dispose(); _nickname.dispose(); _city.dispose(); _occupation.dispose();
    _bio.dispose(); _phone.dispose(); _wechat.dispose(); _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final accountId = _accountId;
    // SWR 第一步：先读本地缓存回填（离线可看上次资料；PII 解密合并）。
    if (accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedEntity<ProfileData>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              fromJson: ProfileData.fromJson,
            );
        if (cached != null && mounted) {
          setState(() { _applyProfile(cached); _loading = false; });
        }
      } catch (_) {/* 缓存读取失败忽略，走网络 */}
    }

    // SWR 第二步：拉网络覆盖并回写缓存（PII 加密）。
    try {
      final p = await ref.read(profileRepositoryProvider).fetchMyProfile();
      if (!mounted) return;
      setState(() => _applyProfile(p));
      if (accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedEntity<ProfileData>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              item: p,
              toJson: (i) => i.toJson(),
              sensitiveKeys: _piiKeys,
            ));
      }
    } catch (_) {
      // 网络失败时若已读到缓存则保留，无缓存才提示加载失败。
      if (mounted && _realName.text.isEmpty && _nickname.text.isEmpty) {
        AppSnackbar.error(context, '加载资料失败');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  bool get _showContactSelector =>
      _phoneVis == ContactVisibility.selected || _wechatVis == ContactVisibility.selected || _emailVis == ContactVisibility.selected;

  void _searchClassmates(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      if (query.isEmpty) { setState(() => _searchResults = []); return; }
      setState(() => _searchLoading = true);
      try {
        final resp = await ref.read(profileRepositoryProvider).fetchClassmates(search: query);
        if (mounted) setState(() => _searchResults = resp.results);
      } catch (_) {}
      if (mounted) setState(() => _searchLoading = false);
    });
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final ext = picked.name.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png', 'gif', 'webp'}.contains(ext)) { AppSnackbar.warning(context, '请选择 JPG、PNG、GIF 或 WebP 图片'); return; }
      final len = await picked.length();
      if (len > 512 * 1024) { AppSnackbar.warning(context, '头像图片不能超过 512 KB'); return; }
      setState(() => _avatarPath = picked.path);
    } catch (_) { AppSnackbar.error(context, '选择图片失败'); }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final updated = await ref.read(profileRepositoryProvider).updateProfile(
        nickname: _nickname.text.trim(),
        city: _city.text.trim(),
        occupation: _occupation.text.trim(),
        bio: _bio.text.trim(),
        avatarVisible: _avatarVisible,
        realNameVisible: _realNameVisible,
        birthdayMonth: _birthdayMonth,
        showBirthday: _showBirthday,
        phone: _phone.text.trim(),
        phoneVisibility: _phoneVis.value,
        wechat: _wechat.text.trim(),
        wechatVisibility: _wechatVis.value,
        emailVisibility: _emailVis.value,
        contactVisibleTo: _contactVisibleTo,
        avatarPath: _avatarPath,
      );
      if (!mounted) return;
      setState(() { _avatarUrl = updated.avatarUrl; _avatarPath = null; });
      // 编辑成功后回写缓存，保证离线看到的是最新资料（PII 加密）。
      final accountId = _accountId;
      if (accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedEntity<ProfileData>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              item: updated,
              toJson: (i) => i.toJson(),
              sensitiveKeys: _piiKeys,
            ));
      }
      AppSnackbar.success(context, '资料已保存');
    } catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('保存失败，请重试')); }
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('编辑个人资料')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('以下信息将展示在同学通讯录中。联系方式默认仅自己可见。', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            const Text('公开资料', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            _rd('真实姓名', _realName, tip: '真实姓名用于身份审核和活动实名，注册后不可修改。'),
            const SizedBox(height: 14),
            _f('昵称', _nickname, tip: '发动态、评论时默认显示的名称。'),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('真实姓名公开展示'), Switch(value: _realNameVisible, onChanged: (v) => setState(() => _realNameVisible = v)),
            ]),
            const Text('关闭后，生日祝福等偏公开展示位置优先显示昵称。', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            Row(children: [
              UserAvatar(src: _avatarPath != null ? null : _avatarUrl, size: 72),
              const SizedBox(width: 16),
              OutlinedButton.icon(onPressed: _pickAvatar, icon: const Icon(Icons.add_photo_alternate_outlined, size: 18), label: const Text('选择头像')),
            ]),
            const Text('仅支持 JPG、PNG、GIF、WebP，不超过 512 KB', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            _sw('头像公开展示', _avatarVisible, (v) => _avatarVisible = v, tip: '关闭后其他人看到默认头像'),
            _f('当前城市', _city), _f('职业或行业', _occupation), _f('个人简介', _bio, maxLines: 3),
            const SizedBox(height: 8),
            Row(children: [
              const Text('生日月份', style: TextStyle(fontWeight: FontWeight.w500)),
              const Spacer(),
              SizedBox(width: 150, child: DropdownButtonFormField<int?>(
                initialValue: _birthdayMonth,
                items: [const DropdownMenuItem(value: null, child: Text('（选填）')), ...List.generate(12, (i) => i + 1).map((m) => DropdownMenuItem(value: m, child: Text('$m 月')))],
                onChanged: (v) => setState(() => _birthdayMonth = v))),
            ]),
            _sw('生日板块展示', _showBirthday, (v) => _showBirthday = v, tip: '开启后在当月出现在"本月生日同学"列表，绝不展示年份和具体日期'),
            const SizedBox(height: 24),
            const Text('联系方式', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            _info('联系方式默认仅自己可见。所有人可见后所有审核通过的同学都能看到。指定同学可见后只有你选择的同学能看到。'),
            _f('手机号', _phone), _visRadio('手机号可见范围', _phoneVis, (v) => _phoneVis = v),
            _f('微信号', _wechat), _visRadio('微信号可见范围', _wechatVis, (v) => _wechatVis = v),
            _visRadio('邮箱可见范围', _emailVis, (v) => _emailVis = v),
            if (_showContactSelector) ...[
              const SizedBox(height: 14),
              const Text('指定可见的同学', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              TextField(
                decoration: const InputDecoration(hintText: '搜索同学...'),
                onChanged: _searchClassmates,
              ),
              if (_searchLoading) const Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
              ..._searchResults.map((c) => CheckboxListTile(
                    value: _contactVisibleTo.contains(c.accountId),
                    onChanged: (checked) => setState(() {
                      if (checked == true) { _contactVisibleTo.add(c.accountId); } else { _contactVisibleTo.remove(c.accountId); }
                    }),
                    title: Text('${c.realName}${c.nickname.isNotEmpty ? '（${c.nickname}）' : ''}'),
                    dense: true, controlAffinity: ListTileControlAffinity.leading,
                  )),
              if (_contactVisibleTo.isNotEmpty)
                Wrap(spacing: 8, children: _contactVisibleTo.map((id) => Chip(
                      label: Text(id.substring(0, 8)),
                      onDeleted: () => setState(() => _contactVisibleTo.remove(id)),
                    )).toList()),
            ],
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('保存'),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _f(String label, TextEditingController c, {int maxLines = 1, String? tip}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)), const SizedBox(height: 6),
          TextField(controller: c, maxLines: maxLines),
          if (tip != null) Text(tip, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
      );

  Widget _rd(String label, TextEditingController c, {String? tip}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)), const SizedBox(height: 6),
          TextField(controller: c, enabled: false),
          if (tip != null) Text(tip, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
      );

  Widget _sw(String label, bool val, ValueSetter<bool> cb, {String? tip}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.w500)), Switch(value: val, onChanged: (v) => setState(() => cb(v)))]),
          if (tip != null) Text(tip, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
      );

  Widget _visRadio(String label, ContactVisibility val, ValueSetter<ContactVisibility> cb) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ...ContactVisibility.values.map((v) => Row(children: [
                // ignore: deprecated_member_use
                Radio<ContactVisibility>(value: v, groupValue: val, onChanged: (x) { if (x != null) { setState(() => cb(x)); } }),
                Text(v.label),
              ])),
        ]),
      );

  Widget _info(String text) => Container(
        padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
        child: Row(children: [const Icon(Icons.info_outline, size: 16, color: AppColors.primary), const SizedBox(width: 8), Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textContent)))]));
}
