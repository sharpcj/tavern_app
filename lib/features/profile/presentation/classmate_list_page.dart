import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../application/profile_providers.dart';
import '../data/profile_models.dart';

/// 同学通讯录列表页（对齐 Web ClassmateListPage）。
class ClassmateListPage extends ConsumerStatefulWidget {
  const ClassmateListPage({super.key});

  @override
  ConsumerState<ClassmateListPage> createState() => _ClassmateListPageState();
}

class _ClassmateListPageState extends ConsumerState<ClassmateListPage> {
  final _search = TextEditingController();
  final _city = TextEditingController();
  final _occupation = TextEditingController();
  List<ClassmateListItem> _items = [];
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() { _search.dispose(); _city.dispose(); _occupation.dispose(); super.dispose(); }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _page = page; _error = null; });
    try {
      final resp = await ref.read(profileRepositoryProvider).fetchClassmates(
        search: _search.text.trim().isEmpty ? null : _search.text.trim(),
        city: _city.text.trim().isEmpty ? null : _city.text.trim(),
        occupation: _occupation.text.trim().isEmpty ? null : _occupation.text.trim(),
        page: page,
      );
      if (!mounted) return;
      setState(() { _items = resp.results; _total = resp.count; });
    } catch (e) {
      if (mounted) setState(() => _error = asApiException(e).message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('同学通讯录')),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(children: [
              Expanded(child: TextField(controller: _search, decoration: const InputDecoration(hintText: '搜索姓名/城市/行业'))),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: () => _load(), child: const Text('搜索')),
            ]),
          ),
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _city, decoration: const InputDecoration(hintText: '城市'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _occupation, decoration: const InputDecoration(hintText: '行业'))),
              const SizedBox(width: 12),
            ],
          ),
          Expanded(
            child: _loading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : (_error != null && _items.isEmpty)
                    ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: () => _load(page: _page))
                    : _items.isEmpty
                    ? const Center(child: Text('暂无同学', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final c = _items[i];
                          return ListTile(
                            leading: UserAvatar(src: c.avatarUrl, size: 40),
                            title: Text(c.realName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text('${c.nickname.isNotEmpty ? '${c.nickname} · ' : ''}${c.city} ${c.occupation}'),
                            trailing: Text(c.birthdayMonth != null ? '${c.birthdayMonth} 月' : '-', style: const TextStyle(color: AppColors.textSecondary)),
                            onTap: () => context.push(AppRoutes.classmateOf(c.accountId)),
                          );
                        },
                      ),
          ),
          if (_total > 20)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (_page > 1) TextButton(onPressed: () => _load(page: _page - 1), child: const Text('上一页')),
                Text('第 $_page 页', style: const TextStyle(color: AppColors.textSecondary)),
                if (_page * 20 < _total) TextButton(onPressed: () => _load(page: _page + 1), child: const Text('下一页')),
              ]),
            ),
        ]),
      ),
    );
  }
}
