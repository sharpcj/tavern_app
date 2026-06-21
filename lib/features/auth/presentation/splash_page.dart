import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../application/auth_notifier.dart';

/// 开屏页（对齐 Web SplashPage，复刻深色渐变 + 校徽浮动 + 逐字淡入 + 入场音频）。
///
/// 每次冷启动展示；默认尝试播放 intro 音频，播放结束自动进入；点击任意位置可跳过。
/// 进入应用时按鉴权规则决定落点（approved+normal → home，已登录未通过 → review-status，未登录 → login）。
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> with TickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  bool _audioStarted = false;
  bool _navigated = false;
  // 手机端可直接自动播放，初始即「跳过」语义；Web 端浏览器禁止未经交互的自动播放，需先点击「开始」。
  String _hint = kIsWeb ? '点击任意位置开始' : '点击任意位置跳过';

  late final AnimationController _iconController;

  @override
  void initState() {
    super.initState();
    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    // 手机端直接自动播放；Web 端浏览器拦截自动播放，等用户首次点击再播放。
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryAutoPlay());
    }
  }

  Future<void> _tryAutoPlay() async {
    try {
      await _player.setAsset('assets/audio/intro.mp3');
      _listenEnded();
      await _player.play();
      if (mounted) {
        setState(() {
          _audioStarted = true;
          _hint = '点击任意位置跳过';
        });
      }
    } catch (_) {
      // 自动播放失败（静音/权限等）：不阻塞，等待用户首次点击再播放。
      _audioStarted = false;
    }
  }

  void _listenEnded() {
    _stateSub?.cancel();
    _stateSub = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _enterApp();
      }
    });
  }

  Future<void> _startAudio() async {
    if (_audioStarted) return;
    setState(() {
      _audioStarted = true;
      _hint = '点击任意位置跳过';
    });
    try {
      await _player.setAsset('assets/audio/intro.mp3');
      _listenEnded();
      await _player.play();
    } catch (_) {
      // 播放失败也不阻塞，用户可再次点击跳过进入。
    }
  }

  Future<void> _skip() async {
    try {
      await _player.stop();
    } catch (_) {}
    _enterApp();
  }

  void _handleTap() {
    // 手机端：点击任意位置直接跳过（音频已在进入时自动播放）。
    if (!kIsWeb) {
      _skip();
      return;
    }
    // Web 端：首次点击开始播放（解除浏览器自动播放限制），再次点击跳过。
    if (!_audioStarted) {
      _startAudio();
    } else {
      _skip();
    }
  }

  /// 按鉴权状态决定落点。
  void _enterApp() {
    if (_navigated || !mounted) return;
    _navigated = true;
    final auth = ref.read(authProvider);
    final String target;
    if (!auth.isAuthenticated) {
      target = AppRoutes.login;
    } else if (auth.canAccessInternal) {
      target = AppRoutes.home;
    } else {
      target = AppRoutes.reviewStatus;
    }
    context.go(target);
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _player.dispose();
    _iconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = AppConfig.splashTitleLines;
    // 逐字淡入延迟跨行连续累加，保持一字一字的入场顺序。
    var charIndex = 0;
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF1A2332), Color(0xFF1E3A5F)],
              stops: [0.0, 0.4, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // 径向高光叠加。
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.4, -0.6),
                      radius: 1.0,
                      colors: [const Color(0x14FFD700), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.4, 0.6),
                      radius: 1.0,
                      colors: [const Color(0x0F6495ED), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 校徽浮动。
                    AnimatedBuilder(
                      animation: _iconController,
                      builder: (context, child) {
                        final dy = -12 * Curves.easeInOut.transform(
                          (1 - (2 * _iconController.value - 1).abs()),
                        );
                        return Transform.translate(offset: Offset(0, dy), child: child);
                      },
                      child: const Text('🏫', style: TextStyle(fontSize: 56)),
                    ),
                    const SizedBox(height: 24),
                    // 标题逐字淡入：按语义分行，每行整体不被打散，跨行延迟连续。
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final line in lines)
                            Wrap(
                              alignment: WrapAlignment.center,
                              children: [
                                for (final ch in line.split(''))
                                  _FadeInChar(char: ch, delayMs: 80 * charIndex++),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      AppConfig.splashSubtitle,
                      style: TextStyle(
                        fontSize: 15,
                        color: Color(0xB3CBD5E1),
                        letterSpacing: 6,
                      ),
                    ),
                    const SizedBox(height: 32),
                    _BreathingHint(text: _hint),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 逐字淡入字符（位移 + 模糊渐入）。
class _FadeInChar extends StatefulWidget {
  const _FadeInChar({required this.char, required this.delayMs});
  final String char;
  final int delayMs;

  @override
  State<_FadeInChar> createState() => _FadeInCharState();
}

class _FadeInCharState extends State<_FadeInChar> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOut.transform(_c.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - t)),
            child: Text(
              widget.char,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF1F5F9),
                letterSpacing: 2,
                shadows: [Shadow(color: Color(0x4DFFD700), blurRadius: 20)],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 底部呼吸提示。
class _BreathingHint extends StatefulWidget {
  const _BreathingHint({required this.text});
  final String text;

  @override
  State<_BreathingHint> createState() => _BreathingHintState();
}

class _BreathingHintState extends State<_BreathingHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 0.8).animate(_c),
      child: Text(
        widget.text,
        style: const TextStyle(fontSize: 13.5, color: Color(0x8094A3B8)),
      ),
    );
  }
}
