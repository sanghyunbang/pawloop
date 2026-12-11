// lib/v2/domain/map_pins.dart
//
// 지도를 다시 그리기 전에 **옛 장소 핀을 어떻게 치우나** — 이슈 #760.
//
// ## 왜 필요한가
//
// 탐색 지도는 장소 핀을 `NClusterableMarker` 로 올린다. 가까이 붙은 핀은 클러스터 핀 하나로
// 접힌다 — 장소 수가 적힌 동그라미다(#328). 다시 그릴 때(칩 · 검색 · 지도를 옮긴 뒤 다시
// 찾기)는 옛 핀을 치우고 새 핀을 올린다.
//
// 아이폰에서는 그 "치우기" 가 문제였다. `clearOverlays(type: clusterableMarker)` 를 **한 번만**
// 불러도 그 뒤로 클러스터 핀이 하나도 그려지지 않는다. 혼자 떨어진 핀만 뜨고, 붙어 있는 핀은
// 통째로 지도에서 빠진다. 서울시청 근처 80곳을 올렸는데 지도를 열자마자 보이는 핀이 하나도
// 없었다(iOS 시뮬레이터 실측, 2026-12-11). 첫 그리기에도 치우기를 먼저 부르므로 처음부터 빈다.
//
// 지도 플러그인 1.4.x 와 네이버 지도 iOS SDK 3.22 이상의 알려진 문제다
// (note11g/flutter_naver_map#342 — 만든 사람도 재현했고, 아직 열려 있다). 안드로이드는 같은
// 코드로 멀쩡해서 "아이폰만 장소가 제대로 안 뜬다" 로 보였다.
//
// ## 그래서 아이폰은 id 로 하나씩 지운다
//
// 우리가 올린 핀의 id 를 기억해 두었다가 하나씩 지운다(`deleteOverlay`). 이 길로는 클러스터 핀이
// 다시 그려진다(같은 실측). 하나 지울 때마다 플러그인이 클러스터 핀을 처음부터 다시 짓는데,
// 80곳을 지워도 시뮬레이터에서 0.1초 안에 끝났다.
//
// **안드로이드는 그대로 둔다.** 안드로이드 쪽도 지울 때마다 클러스터 핀을 다시 짓는 것은
// 같다(플러그인 `ClusteringController.kt` 의 `deleteClusterableMarker`). 그것이 안드로이드에서
// 무슨 일을 내는지는 기기로 재 보지 않았다. 잘 되는 길을, 재 보지 않고 바꾸지 않는다.
//
// ## 지도가 바뀌면 지울 것이 없다
//
// 목록 ↔ 지도를 오가면 지도가 새로 만들어진다. 새 지도에는 옛 핀이 없다. 그래서 핀 id 와 함께
// **어느 지도에 올렸는지**를 기억한다. 지도는 무엇이든 될 수 있게 [Object] 로 받는다 — 규칙을
// 지도 없이 재기 위해서다.
library;

import 'package:flutter/foundation.dart';

/// 옛 핀을 치우는 법.
enum PinSweep {
  /// 한꺼번에 지운다 — `clearOverlays(type: clusterableMarker)`. 안드로이드.
  clearAll,

  /// 우리가 올린 핀만 id 로 하나씩 지운다. 아이폰(#760).
  byId,
}

/// 지도에 올린 장소 핀을 기억하고, 다시 그리기 전에 치운다.
class MapPins {
  MapPins(this.sweep);

  /// 플랫폼으로 고른다 — 아이폰만 [PinSweep.byId].
  factory MapPins.forPlatform(TargetPlatform platform) =>
      MapPins(platform == TargetPlatform.iOS ? PinSweep.byId : PinSweep.clearAll);

  final PinSweep sweep;

  Object? _map;
  List<String> _ids = const [];

  /// [map] 에 핀 [ids] 를 올린다 — **올리기 전에** 부른다.
  ///
  /// 올리다 중간에 실패해도 다음 번에 그 id 를 지우러 간다. 없는 id 를 지워도 플러그인은
  /// 두 플랫폼 다 조용히 넘어간다.
  void shown(Object map, Iterable<String> ids) {
    _map = map;
    _ids = List.unmodifiable(ids);
  }

  /// [map] 의 옛 핀을 치운다. 부르고 나면 기억이 빈다.
  ///
  /// [PinSweep.byId] 면 기억한 핀마다 [deleteOne] 을, [PinSweep.clearAll] 이면 [clearAll] 을
  /// 한 번 부른다. 기억한 지도가 [map] 이 아니면(새로 만들어진 지도) [deleteOne] 을 부르지 않는다.
  Future<void> sweepOn(
    Object map, {
    required Future<void> Function(String id) deleteOne,
    required Future<void> Function() clearAll,
  }) async {
    final ids = identical(_map, map) ? _ids : const <String>[];
    _map = null;
    _ids = const [];
    switch (sweep) {
      case PinSweep.byId:
        for (final id in ids) {
          await deleteOne(id);
        }
      case PinSweep.clearAll:
        await clearAll();
    }
  }
}
