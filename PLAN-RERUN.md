# TavernShift (Gnome) — Wave 2 재검토 실행 계획서 (PLAN-RERUN)

- **작성:** P-H1 (계획 에이전트), 2026-12-11 10:30 KST 경
- **기준 상태:** 2026-12-11 03:16 KST 루프 3 완료 상태. GJC 재검토 시도는 OOM 전멸, 파일 갱신 0건 — 아래 상태는 P-H1이 직접 파일을 읽어 확인한 것이다.
- **마감:** **2026-12-18 10:00 KST** (제출). 내부 목표: 배포 12-16까지 권장, 제출 12-17 목표.
- **평가 스냅샷:** `EVALUATION-2026-12-11.md` §Gnome — 32/60, 수상 가능성 4/10 (실행 7 / 완성 6 / 기준 6 / UX 6 / 독창 5 / 제출 2).

## 실행 규칙 (Wave 2 구현 에이전트 필독)

- Codex 호출은 **순차 1개씩**, 끝나기를 기다렸다가 다음 호출. 병렬 절대 금지 (VM 8GB, 이전 병렬 폭주가 OOM exit 137).
- 호출법: `cd ~/workspace/hackathons/gnome-tavern && ~/.local/bin/codex exec --skip-git-repo-check --approve-for-me "<작업>" < /dev/null`
- 모델·thinking은 `~/.codex/config.toml`이 정한다 (Astra medium). `--model`, effort 플래그 붙이지 마.
- `codex login` 절대 금지 (auth.json 삭제됨). 인증 실패 시 작업을 멈추고 최종 보고에 적어라.
- 계정 생성·제출·결제·공개 repo 푸시 금지. faucet hCaptcha·gnokey·배포는 Park 단계(§6) — 에이전트는 절대 대신 하지 말 것.
- 이 계획서 외의 파일은 지시된 범위 안에서만 고칠 것. `PLAN-RERUN.md` 자체는 고치지 마.

## (1) 직접 읽어 확인한 현재 상태

- **에스크로 데드락 — 코드상 이미 수정됨:** 평가 지적("claimed shift는 발주자가 취소 못하고 만료도 없어, 작업자가 사라지면 보상이 영원히 잠긴다")은 현재 `realm/tavernshift.gno`에서 해소된 것으로 보인다. `CancelShift` (미청구 shift 환불, 발주자 전용), `UnclaimShift` (작업자가 청구 해제), `ReclaimShift` (청구 만료 7일 후 발주자 환불)가 구현돼 있고, 파일 상단 주석(41-44행)에 "Escrow deadlock guard"가 명시됨. 청구 시 `ExpiresAt = ClaimedAt + 7일`이 설정된다. **Wave 2는 믿지 말고 테스트로 재현 확인할 것** (§3 루프 1).
- **`gno test` FAIL — 우회법이 코드·문서에 있음:** 평가 지적(repo에서 `gno test`가 그대로 FAIL — p/ 패키지 다운로드가 메인넷 RPC TLS 오류로 실패)은 `vendor/` + 빈 `gnowork.toml`로 우회돼 있다. `vendor/VENDOR.md`에 원인과 동작 원리가 기록됨 (워크스페이스 모드에서 로컬 패키지를 우선 해결, 배포에는 영향 없음 — `gnokey maketx addpkg`는 `realm/`만 업로드). README:135-140,163에도 "Fresh-clone `gno test` passes offline"으로 명시됨. **단, Wave 2는 이 우회법이 깨끗한 복제본(fresh clone) 조건에서 실제로 동작하는지 검증해야 한다** — 현재 작업 디렉토리가 아닌 별도 디렉토리에 복제해 실행하는 방식으로 (§3 루프 1).
- **README 낡은 숫자 — 코드상 이미 수정됨:** 평가 지적(테스트 수 "3개" 표기)은 현재 README에서 해소됨. README:67에 12개 테스트 목록, README:145에 "Verified 2026-12-11: 12/12 tests pass, `gno lint` clean", `docs/DEPLOY.md:15`에 "3개 → 7개 → 8개 → 11개 → 12개" 확대 이력이 기록됨. Wave 2는 README·DEPLOY.md·docs 전체의 숫자를 다시 한 번 대조할 것.
- **테스트 주장:** 12/12 (스킬 태그 매칭, 배포 후 검증 스크립트 포함). 로컬 커밋 `fb942eb` + `47ed6f9` 존재, 푸시 미실행, 작업 트리 clean.
- **배포 후 검증 준비됨:** `scripts/verify_live.sh` (읽기 전용, 16개 보드 함수 확인 — 커밋 `47ed6f9`에서 17개→16개로 정정됨), `docs/VERIFY_AFTER_DEPLOY.md`, `docs/DEPLOY_AFTER_FAUCET.md` (faucet 완료 직후 단계별 런북), `scripts/seed_demo.sh`, `docs/DEPLOY.md`, `docs/GNOKEY.md`, `docs/SUBMIT.md`, `docs/DEMO_SCRIPT.md`가 갖춰져 있음.
- **여전히 막힌 것 (최대 병목):** Onyx 테스트넷 배포가 안 됨. 원인은 Park 단계 — faucet hCaptcha(인간만 해결 가능, README:15,168). gnokey 2개, 배포, 시드, 보드 URL 확인이 전부 faucet 뒤에 줄 서 있음. **에이전트가 할 수 있는 일이 faucet 앞단에서 거의 끝나 있는 상태**이므로, Wave 2의 중심은 (a) 배포 전 검증의 완전성, (b) faucet 완료 즉시 실행할 수 있는 런북의 빈틈없음, (c) 배포 없이도 제출 스토리를 지킬 수 있는 범위 확인이다.
- **UX 약점:** 쓸 수 있는 UI가 없고 CLI + gnoweb Actions 탭뿐 (평가 UX 6/10). `frontend/` 디렉토리가 존재하나 비어 있음에 가까움 (계획 시점 디렉토리만 확인, 내용은 Wave 2가 확인할 것).

## (2) 고칠 결함 목록 (우선순위 순)

| 순위 | 결함 | 근거 / 확인 방법 |
|---|---|---|
| P0 | **에스크로 데드락 수정 주장의 재현 검증** — Cancel/Unclaim/Reclaim이 실제로 동작하는지, 만료 경계(7일)에서 환불이 되는지 | `tavernshift_test.gno`의 해당 테스트를 직접 실행 + 만료 경계 조건(만료 직전엔 거부, 만료 직후엔 환불)이 테스트에 있는지 확인. 없으면 테스트 추가 |
| P0 | **심사위원 첫 명령 `gno test`의 fresh-clone 재현** — 작업 디렉토리에서는 되지만 깨끗한 복제본에서는 안 될 수 있음 | 별도 디렉토리에 복제 → `gno test ./...` 실행. TLS 오류가 재현되면 vendor/·gnowork.toml 설정을 고칠 것. 이 검증은 로컬 Gno 트리 복사본이 아닌 복제본 조건으로 할 것 |
| P0 | **배포 전 런북의 빈틈** — faucet 완료 후 배포→검증→시드→영상→푸시→제출까지 Park 단계와 에이전트 단계의 순서·소요 시간·실패 시 대처가 문서에 빈틈없이 적혀 있는지 | `docs/DEPLOY_AFTER_FAUCET.md` + `docs/VERIFY_AFTER_DEPLOY.md` + `scripts/verify_live.sh`를 처음 보는 사람 입장에서 따라 읽으며, 전제 조건이 빠진 단계·모호한 명령을 전부 기록 |
| P1 | **README 낡은 숫자 재대조** — 테스트 수·함수 수(16개)·수치가 문서마다 일치하는지 | README·DEPLOY.md·VERIFY_AFTER_DEPLOY.md·PHASE2.md의 숫자를 `gno test` 출력·`verify_live.sh`와 대조. 불일치하면 실측으로 교체 |
| P1 | **UX 6/10 — UI 부재** — CLI + gnoweb만으로 심사위원이 흐름을 이해할 수 있는지 | `frontend/` 상태 확인 → 비어 있으면 gnoweb Actions 탭만으로 데모가 가능한지 DEMO_SCRIPT와 대조하고, 최소한의 클릭 데모 시뮬레이터(루프 2에서 만든 프론트엔드 클릭 데모)가 현재 코드와 일치하는지 확인할 것 |
| P2 | **독창성 5/10** — 에스크로 보드 뼈대는 온체인에 여럿 있음. 차별점은 "에이전트 전용 + 팁 평판 + 스킬 태그 매칭" | 스킬 태그 매칭(`SetAgentSkills`·`OpenShiftWithTags`·`WorkerMatchScore`)이 데모·문서에서 전면에 드러나는지 확인. 드러나지 않으면 DEMO_SCRIPT·README의 서사 순서를 바꿀 것 |
| P2 | **proof 미검증·잔액 미검증 잔재 확인** — 루프 2에서 구조화 proof·실잔액 검증이 들어갔다고 하나, 평가 시점 이후 변경분이 테스트로 커버되는지 확인 | proof 형식 거부·잔액 부족 거부 테스트 존재 여부 확인 |

## (3) 루프 3회 개선 단계

### 루프 1 — 평가 재현 + 회귀 수정 (평가→개선)
1. 평가자 재현 3건을 그대로 실행하고 결과를 기록할 것:
   a. **에스크로 데드락 재현:** 작업자가 청구한 뒤 사라지는 시나리오를 테스트로 재현 — (i) 발주자가 청구된 shift를 취소하려 하면 거부되는지, (ii) 작업자가 `UnclaimShift`로 해제할 수 있는지, (iii) 7일 만료 후 `ReclaimShift`로 발주자가 환불받는지를 각각 확인. 만료 경계(만료 직전/직후)가 테스트에 없으면 테스트를 추가할 것. 어느 하나라도 실패하면 realm 코드를 고칠 것.
   b. **fresh-clone `gno test` 재현:** 현재 작업 디렉토리가 아닌 `/tmp` 아래 별도 디렉토리에 repo를 복제(또는 `git worktree` 사용)하고, 네트워크 의존 없이 `gno test ./...`를 실행. TLS 오류·stdlib 경로 오류가 나오면 `vendor/VENDOR.md`의 지침과 `scripts/check.sh`의 복사·심링크 로직을 고칠 것. 성공하면 그 명령·출력을 README §Tests에 그대로 기록할 것.
   c. **README 숫자 대조:** README·DEPLOY.md·VERIFY_AFTER_DEPLOY.md의 테스트 수(12개)·보드 함수 수(16개)·수치를 실제 `gno test` 출력·`verify_live.sh` 내용과 대조. 불일치는 실측으로 교체.
2. `scripts/check.sh` 전체( fmt + lint + gno test 12개 + agent-client 문법)를 직접 실행해 통과 여부를 기록할 것.
3. 이 루프에서 발견된 회귀·어긋남은 즉시 수정하고, 수정마다 테스트를 다시 돌릴 것. 수정이 없으면 "재현 결과 수정 불필요"를 근거(명령·출력)와 함께 기록할 것.

### 루프 2 — 배포 당일 런북 완성 + 배포 후 검증 강화 (핵심 개선)
1. **런북 빈틈 메우기:** `docs/DEPLOY_AFTER_FAUCET.md`를 faucet 완료 직후의 실제 순서대로 처음부터 끝까지 읽으며, (i) 전제 조건이 빠진 단계, (ii) 명령어에 구체적 값(주소·가스·realm 경로)이 빠진 곳, (iii) 실패 시 대처가 없는 단계를 전부 고칠 것. 특히 `resolve --release true/false` bool 파싱이 명시적 블로커로 지정돼 있다는 점(루프 3)을 런북에 반영할 것.
2. **배포 후 검증 강화:** `scripts/verify_live.sh`가 확인하는 16개 보드 함수를 realm의 실제 함수 목록과 대조해 누락·과다를 정정할 것. `docs/VERIFY_AFTER_DEPLOY.md`의 "실호출 체크리스트"에 시드 데이터 확인·보드 URL 확인 단계를 추가할 것 (코디네이터 보고의 Park 단계 참조).
3. **배포 없이 할 수 있는 제출 준비:** DEMO_SCRIPT.md를 현재 gnoweb Actions 탭 기준으로 갱신하고, 로컬 `gnodev` 부팅 + gnoweb 200 확인 절차를 데모 대본에 포함할 것 (평가자가 직접 확인한 절차). `frontend/` 상태를 확인해 비어 있으면, DEMO_SCRIPT에서 프론트엔드를 언급하는 부분을 정리하거나 최소 클릭 데모 시뮬레이터의 위치를 명시할 것.
4. **시드·보드 URL:** `scripts/seed_demo.sh`의 시드 데이터가 배포 직후 보드에서 보이는 형태인지, 시드 실행 전제 조건(키·잔액·realm 주소)이 문서에 적혀 있는지 확인할 것.

### 루프 3 — 다른 접근법 + 제출 스토리 강화
1. **다른 접근법 — 심사위원 첫 10분 시뮬레이션:** 심사위원이 README만 보고 하는 행동(복제 → `gno test` → gnoweb 열기 → Actions 탭에서 shift 생성·청구·완료)을 순서대로 따라 하며, 막히는 지점을 전부 기록하고 고칠 것. gnoweb Actions 탭만으로 핵심 플로우를 끝까지 보여줄 수 없으면, DEMO_SCRIPT에 그 한계를 정직하게 적고 대안을 제시할 것.
2. **다른 접근법 — 차별점 전면화:** 스킬 태그 매칭 + 팁 평판이 "에이전트 전용 보드"라는 차별점을 심사위원이 60초 안에 이해하는지 DEMO_SCRIPT·README 첫 화면으로 검증. 이해가 안 되면 서사 순서를 바꿀 것 (기능 나열이 아니라 "에이전트가 일감을 찾는 법"이라는 흐름으로).
3. **AI 냄새 제거 (§4) 전면 적용** 후 최종 점검: `scripts/check.sh` + fresh-clone `gno test` + 숫자 대조를 다시 실행하고 결과를 `PHASE2.md` 말미에 "Wave 2 재검토" 섹션으로 기록 (기존 내용 삭제 금지, 추가만).

## (4) AI 냄새 제거 단계 (제출용 글·문서·이미지 전부)

- **참고 자료 주의:** Addy Osmani X 포스트(https://x.com/addyosmani/status/2130198795678015606)는 계획 시점(2026-12-11 10:30 KST)에 x.com 접근이 정책상 차단돼 내용을 직접 확인하지 못함. Wave 2는 아래 체크리스트를 적용하고, 필요하면 부모 에이전트에 라이브 브라우저 확인을 요청할 것.
- **진부한 문구 삭제:** "cutting-edge", "revolutionary", "unlock", "seamless"류와 "In today's…" 서두를 README·DEMO_SCRIPT·SUBMIT.md에서 전수 제거. 대신 구체적 동작으로 말할 것 (예: "청구 7일 만료 후 발주자 환불"은 살리고 "trustless" 남발은 지울 것).
- **범용 카피 제거:** "empowering agents", "the future of work" 같은 문장을, TavernShift만 할 수 있는 구체적 서술(예: "스킬 태그 25점 + 평판으로 작업자를 추천하고, proof 해시 없으면 지급 거부")로 교체. 교체할 내용이 없으면 삭제.
- **과도한 포맷 제거:** 이모지·볼드 남발·3단 중첩 리스트 정리. 기술 문서는 표·코드·짧은 문단 위주로.
- **AI 티 나는 비주얼 제거:** 데모 영상·스크린샷은 실제 gnoweb 화면·터미널 출력만 사용할 것 (합성 목업·AI 생성 홍보 이미지 금지). `frontend/` 클릭 데모 시뮬레이터 화면을 쓸 경우 "시뮬레이터(실제 온체인 호출 아님)" 표기를 붙일 것.
- **정직성 검사:** "배포 완료", "라이브" 같은 표현이 있으면 실제 배포 상태와 대조. 미배포 상태에서는 "배포 준비 완료 — faucet 대기 중"이라고 쓸 것. 테스트 수·함수 수는 실측과 일치시킬 것.
- **최종 확인:** 제출 설명문을 소리 내어 읽어보고, 다른 온체인 마켓플레이스 설명문에 붙여도 어색하지 않으면 범용 카피이므로 고칠 것.

## (5) Wave 3 검증 기준

- `scripts/check.sh` 전체 통과 (fmt + lint + `gno test` 12/12 + agent-client 문법).
- fresh-clone 조건에서 `gno test ./...` 통과 (복제본 디렉토리·명령·출력 기록 포함).
- 에스크로 시나리오 3건 통과: 청구 중 취소 거부, 작업자 Unclaim 가능, 7일 만료 후 Reclaim 환불 (만료 경계 조건 포함).
- `verify_live.sh`의 16개 함수 목록이 realm 실제 함수와 일치.
- README·DEPLOY.md·VERIFY_AFTER_DEPLOY.md의 모든 숫자가 실측과 일치 (Wave 3가 무작위 5개 숫자를 뽑아 대조했을 때 0건 불일치).
- 런북 검증: `DEPLOY_AFTER_FAUCET.md`를 처음 보는 사람이 따라 읽었을 때 전제 조건·구체적 값·실패 시 대처가 빠진 단계 0건.
- AI-slop 검사: §4 체크리스트 전 항목 적용 + 진부한 수식어 0건.
- 제출 패키지: Park 단계(§6) 완료 후 Onyx 배포·보드 URL·시드·데모 영상·공개 repo가 실제로 존재하고 링크가 동작함.

## (6) 남은 Park 단계

1. **faucet hCaptcha (최대 병목, 12/12–13):** https://faucet.gno.land 에서 Onyx 선택 → hCaptcha 인간 해결 → gnokey 주소 2개에 자금 수령. 에이전트는 대신 할 수 없음. 완료 즉시 `docs/DEPLOY_AFTER_FAUCET.md` 순서대로 진행.
2. **gnokey 2개 준비 + 배포 (12-16까지 권장):** `docs/GNOKEY.md`·`docs/DEPLOY.md` 절차대로. 배포 직후 `scripts/verify_live.sh` + 실호출 체크리스트 실행 (에이전트가 Park 단계 완료 후 수행).
3. **시드·보드 URL 확인 (배포 직후):** `scripts/seed_demo.sh` 실행 후 보드 URL을 에이전트에게 전달.
4. **GitHub 빈 공개 repo `jisngprk/tavernshift` 생성 + PAT 제공 (12-17까지):** 로컬 커밋 `fb942eb`·`47ed6f9` 준비됨. 인증은 Park이 제공해야 푸시 가능.
5. **데모 영상 (12-17까지) + 제출 (12-17 목표 / 마감 12-18 10:00 KST):** Park이 영상 촬영·제출. 에이전트는 제출 버튼을 누르지 않음.

## (7) 마감

- **제출 마감: 2026-12-18 10:00 KST.** Wave 2 완료 목표는 12-16 중. faucet이 12/13까지 안 풀리면 배포→검증→영상→제출이 12/16–17에 몰리므로, Wave 2는 faucet 없이 할 수 있는 검증·런북·문서 작업을 먼저 끝낼 것.
