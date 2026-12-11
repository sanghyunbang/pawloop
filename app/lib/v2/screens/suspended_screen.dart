// lib/v2/screens/suspended_screen.dart
//
// 정지 안내 — 이슈 #831. 명세: docs/specs/account-suspension.md
//
// ## 왜 만들었나
//
// 운영자가 신고를 보고 사람을 정지하면(#718), 서버는 그 사람의 요청을 403 `ACCOUNT_SUSPENDED` 로
// 막는다. 이 화면이 없을 때 앱은 그 403 을 네트워크 오류로 읽어 홈을 띄웠고, 그 뒤 화면마다 일반
// 오류가 났다. 사용자는 왜 안 되는지 알 길이 없었다.
//
// ## 무엇을 보여 주나
//
// - 서버 문구를 **그대로**. 기간 정지면 풀리는 한국 시각이 문구 안에 있다 — 앱이 다시 쓰지 않는다.
// - 할 수 있는 두 가지: 로그아웃과 계정 삭제. 서버가 정지된 사람에게 여는 것이 이 둘뿐이다.
// - 운영자 연락처. 잘못 정지됐다고 생각하는 사람이 갈 곳이다. 설정 맨 아래의 것과 같은 위젯이라
//   주소가 두 곳에서 갈리지 않는다.
//
// ## 여기로 오고 나가는 것은 라우터가 정한다
//
// 상태가 [AuthStatus.suspended] 면 `authRedirect` 가 어느 경로든 여기로 보낸다. 로그아웃·탈퇴로
// 상태가 바뀌면 같은 규칙이 로그인 화면으로 보낸다. 이 화면은 버튼만 누른다.
import 'package:flutter/material.dart';

import '../data/auth_state.dart';
import '../theme/app_tokens.dart';
import '../widgets/aurora.dart';
import 'settings/account_delete_screen.dart';
import 'settings_screen.dart' show OperatorContact;

class SuspendedScreen extends StatefulWidget {
  const SuspendedScreen({super.key, required this.message});

  /// 서버의 정지 문구([AuthState.suspensionMessage]). 비어 있으면 [fallbackMessage] 를 보인다.
  final String? message;

  /// 서버 문구가 비어 왔을 때의 문구. 서버의 기본 문구(`AccountSuspensionFilter.messageFor`)와
  /// 같은 말이다 — 기한은 서버만 알므로 여기에는 없다.
  static const String fallbackMessage =
      '운영 정책 위반으로 이용이 정지된 계정입니다. 계정 삭제와 로그아웃만 할 수 있습니다.';

  @override
  State<SuspendedScreen> createState() => _SuspendedScreenState();
}

class _SuspendedScreenState extends State<SuspendedScreen> {
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    // 정지를 알린 요청의 화면이 사라지기 직전에 띄운 알림이 이 화면 위에 남는다. 그 화면은 403 을
    // 자기 식으로 읽었다 — 산책 저장은 "연결이 불안정해요 · 나중에 다시 보낼게요" 를 띄웠다(시뮬레이터
    // 확인). 정지된 사람에게는 틀린 말이라, 처음 그려진 뒤 한 번 걷는다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    });
  }

  String get _message {
    final given = widget.message?.trim() ?? '';
    return given.isEmpty ? SuspendedScreen.fallbackMessage : given;
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    // 서버 로그아웃이 실패해도 기기의 토큰은 지운다(`AuthState.logout` 의 규칙). 상태가 바뀌면
    // 라우터가 이 화면을 로그인 화면으로 갈아 끼운다.
    await AuthState.logout();
    if (mounted) setState(() => _loggingOut = false);
  }

  void _openAccountDelete() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AccountDeleteScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgTop,
      body: AuroraBackground(
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 12),
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: T.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.block_rounded, color: T.accent, size: 32),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '이용이 정지된 계정이에요',
                    style: TextStyle(
                        fontSize: 22,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                        color: T.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  // 서버 문구 그대로다(명세 FR-12). 다듬거나 자르지 않는다 — 풀리는 시각이 그 안에 있다.
                  Text(
                    _message,
                    key: const ValueKey('suspension-message'),
                    style: const TextStyle(
                        fontSize: 14.5, height: 1.6, color: T.textSecondary),
                  ),
                  const SizedBox(height: 28),
                  const OperatorContact(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: GestureDetector(
                onTap: _loggingOut ? null : _logout,
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _loggingOut
                        ? null
                        : const LinearGradient(
                            begin: Alignment(-0.8, -1),
                            end: Alignment(0.8, 1),
                            colors: [T.warmStart, T.warmEnd],
                          ),
                    color: _loggingOut ? const Color(0x33463C64) : null,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: _loggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Text(
                          '로그아웃',
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: TextButton(
                onPressed: _loggingOut ? null : _openAccountDelete,
                style: TextButton.styleFrom(
                  foregroundColor: T.textSecondary,
                  minimumSize: const Size.fromHeight(44),
                ),
                child: const Text(
                  '계정 삭제',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
