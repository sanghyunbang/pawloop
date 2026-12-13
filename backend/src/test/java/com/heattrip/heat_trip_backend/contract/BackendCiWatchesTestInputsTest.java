package com.heattrip.heat_trip_backend.contract;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import com.heattrip.heat_trip_backend.support.TestProjectPaths;

import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.yaml.snakeyaml.Yaml;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * 서버 테스트가 읽는 {@code backend/} 바깥 파일이 바뀌면 CI 가 서버 테스트를 돌리는지 잠근다
 * — 이슈 #908.
 *
 * <h2>왜</h2>
 * <p>서버 테스트 가운데 {@code backend/} 바깥을 읽는 것이 스물여섯 있다 — 계약 · 구조 문서 ·
 * {@code docs/} 전체(로컬 경로 검사) · 앱 화면 코드 · 약관 · 운영 스크립트. 그런데 CI 의 서버 잡은
 * 경로 필터에 적힌 경로가 바뀐 PR 에서만 켜진다. 필터가 {@code backend/**} 만 보던 동안,
 * 문서 · 앱 코드 · 스크립트만 고친 PR 에서는 그 테스트들이 건너뛰어졌다. 건너뛴 잡은 통과로
 * 치므로 초록으로 머지되고, 깨진 것은 다음 서버 PR 에서야 드러난다. 앱 쪽에서는 같은 구멍으로
 * main 이 실제로 깨졌다(#904).
 *
 * <h2>무엇을 대조하나</h2>
 * <p>바깥 파일을 읽는 테스트는 그 경로를 {@code build.gradle} 의 test 태스크 입력으로 선언한다 —
 * 그래야 그 파일만 바뀌어도 test 가 건너뛰지 않는다({@link SpecTestInputsDeclaredTest}). 이
 * 테스트는 그 선언을 정본으로 삼아, 선언된 바깥 경로가 {@code ci.yml} 의 서버 잡 경로 필터에
 * 모두 들어 있는지 본다. 새 바깥 파일을 읽는 테스트를 더하고 CI 조건을 빠뜨리면 여기서
 * 빨간불이 난다.
 *
 * <p>네트워크를 타지 않는다. 저장소 안의 파일만 읽는다.
 */
class BackendCiWatchesTestInputsTest {

    /** {@code build.gradle} 의 {@code file('../…')} — {@code backend/} 바깥을 가리키는 선언. */
    private static final Pattern OUTSIDE_INPUT = Pattern.compile("file\\('\\.\\./([^']+)'\\)");

    private static List<String> outsideInputs;
    private static List<String> backendFilter;

    @BeforeAll
    static void load() throws IOException {
        String buildGradle = Files.readString(
                TestProjectPaths.requireFile("build.gradle"), StandardCharsets.UTF_8);
        outsideInputs = new ArrayList<>();
        Matcher matcher = OUTSIDE_INPUT.matcher(buildGradle);
        while (matcher.find()) {
            outsideInputs.add(matcher.group(1));
        }

        String workflow = Files.readString(
                TestProjectPaths.requireFile("../.github/workflows/ci.yml"), StandardCharsets.UTF_8);
        backendFilter = backendPathFilter(workflow);
    }

    @Test
    @DisplayName("build.gradle 이 선언한 backend 바깥 경로는 모두 CI 서버 잡의 경로 필터에 들어 있다")
    void everyOutsideTestInput_triggersTheBackendJob() {
        // docs/ 전체가 선언돼 있는지는 SpecTestInputsDeclaredTest 가 본다. 여기서는 찾는 규칙이
        // 살아 있는지만 본다.
        assertThat(outsideInputs)
                .as("바깥 경로 선언을 하나도 못 찾았다면 찾는 규칙이 낡은 것이다 — 이 검사가 아무것도 안 지킨다")
                .isNotEmpty();

        List<String> uncovered = outsideInputs.stream()
                .filter(input -> backendFilter.stream().noneMatch(pattern -> covers(pattern, input)))
                .toList();

        assertThat(uncovered)
                .as("""
                        서버 테스트가 읽는 이 경로들이 바뀌어도 CI 의 서버 잡이 켜지지 않는다 — 그 PR 에서 \
                        테스트가 건너뛰어지고 초록으로 머지된다(#908). .github/workflows/ci.yml 의 \
                        changes 잡 filters 에서 backend 목록에 '<경로>/**' 를 더하라. 지금 목록: %s""",
                        backendFilter)
                .isEmpty();
    }

    @Test
    @DisplayName("읽어 낸 서버 잡 경로 필터가 진짜 그 목록이다 — backend/** 가 들어 있다")
    void parsedFilter_isTheBackendOne() {
        // 이 단언이 없으면 ci.yml 의 모양이 바뀌어 엉뚱한 목록(또는 빈 목록)을 읽어도
        // 위의 대조가 엉뚱한 기준으로 돈다.
        assertThat(backendFilter).contains("backend/**");
    }

    /**
     * {@code ci.yml} 의 {@code changes} 잡에서 {@code dorny/paths-filter} 에 넘기는 {@code filters}
     * 문자열을 꺼내 그 안의 {@code backend} 목록을 돌려준다. {@code filters} 는 YAML 안에 든
     * YAML 문자열이라 두 번 읽는다.
     */
    @SuppressWarnings("unchecked")
    private static List<String> backendPathFilter(String workflowText) {
        Map<String, Object> workflow = new Yaml().load(workflowText);
        Map<String, Object> jobs = (Map<String, Object>) workflow.get("jobs");
        Map<String, Object> changes = (Map<String, Object>) jobs.get("changes");
        assertThat(changes).as("ci.yml 에 changes 잡이 없다 — 경로 판별을 어디서 하는지 다시 찾아라").isNotNull();

        List<Map<String, Object>> steps = (List<Map<String, Object>>) changes.get("steps");
        String filters = steps.stream()
                .filter(step -> "filter".equals(step.get("id")))
                .map(step -> (Map<String, Object>) step.get("with"))
                .map(with -> (String) with.get("filters"))
                .findFirst()
                .orElseThrow(() -> new IllegalStateException(
                        "changes 잡에 id 가 filter 인 단계가 없다 — 경로 필터가 옮겨졌다면 이 테스트도 고쳐라"));

        Map<String, List<String>> lists = new Yaml().load(filters);
        List<String> backend = lists.get("backend");
        assertThat(backend).as("filters 에 backend 목록이 없다").isNotNull();
        return backend;
    }

    /**
     * 필터 패턴 하나가 선언된 경로를 덮는가. 같은 경로이거나, {@code X/**} 꼴이고 경로가 X 이거나
     * X 아래에 있으면 덮는다. 그 밖의 글롭은 덮지 않는 것으로 본다 — 모르는 모양을 통과시키면
     * 빠진 것을 놓친다.
     */
    private static boolean covers(String pattern, String path) {
        if (pattern.equals(path)) {
            return true;
        }
        if (pattern.endsWith("/**")) {
            String base = pattern.substring(0, pattern.length() - "/**".length());
            return path.equals(base) || path.startsWith(base + "/");
        }
        return false;
    }
}
