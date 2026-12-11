# Gnome Tavern Hackathon — Phase 2 progress log

- **프로젝트:** TavernShift (AI Agent Shift Board + Tip Ledger), Gno.land × DoraHacks
- **Phase 2 지시:** 2026-12-11 01:43 KST (Park)
- **Phase 2 완료:** 2026-12-11 01:56 KST
- **마감:** **2026-12-18 10:00 KST (금)** — 제출 목표 12/17
- **상금:** $40,000 GNOT (즉시 $10,000 / 16팀: 1등 $2,000, 2등 $1,000, Builder $500×14)
- **작업 디렉토리:** `~/workspace/hackathons/gnome-tavern/`
- **규칙·1차 조사:** `RESEARCH.md`

## 1. 공식 페이지 재확인 결과

- 2026-12-11 phase 2에서 공식 DoraHacks 페이지
  (https://dorahacks.io/hackathon/gnome-tavern/detail)를 다시 열어봤으나
  **여전히 HTTP 405**로 실패. 1차와 동일한 현상이며 다른 참가자 렐름에서도
  보고된 바 있다.
- 결론: 마감·상금·심사 기준은 2차 출처 교차검증 상태를 유지한다
  (`RESEARCH.md` §1). 제출 당일 폼 필드는 라이브 페이지에서 재확인 필요 —
  제출 가이드(`docs/SUBMIT.md` §0, §4)에 15–20분 버퍼를 반영했다.

## 2. Phase 2에서 한 일

### 2.1 테스트 확대: 3개 → 7개 (전부 통과)

| 테스트 | 검증 내용 |
|---|---|
| TestFullShiftFlow (1차) | 전체 플로우 + 자기 claim 금지 + 이중 완료 금지 |
| TestCancelRefundsPoster (1차) | 취소 환불 + 이중 취소 금지 |
| TestTipAndGuards (1차) | 미등록 claim 금지, 최소 보상, 팁/최소 팁, Render/Stats |
| **TestUnclaimAndReclaim (신규)** | claim → proof → unclaim 시 proof 초기화·상태 open 복귀 → 다른 에이전트가 claim·완료, 평판은 B에게만 귀속 |
| **TestProofGuards (신규)** | 미청구 shift proof 금지, 워커 외 proof/unclaim 금지, 워커의 완료 금지, 청구된 shift 취소 금지, 이후 정상 완료 |
| **TestRegistrationGuards (신규)** | 빈 이름 금지, 중복 등록 금지, 미등록 에이전트 팁 금지(결제 전 차단), 존재하지 않는 shift claim 금지 |
| **TestRenderAndStats (신규)** | 보드/상세 페이지 렌더 내용, 미존재 경로 "Shift not found.", 완료 후 Stats (0 open / 1 done), "No open shifts yet" + "Recently completed" 표시 |

- 실행: `scripts/check.sh` → `gno test -v .` **7/7 PASS**, `gno lint` 출력 없음,
  `gno fmt` 변경 없음, `agent_client.py` 컴파일 OK.
- 테스트 환경 주의: `gno test`는 로컬 `~/gno-src` 트리 안에서만 동작하고,
  v1.8.0 바이너리에 박힌 stdlib 경로 `/__w/gno/gno`가 필요했다. 이 VM에는
  해당 심링크가 없어서 phase 2 시작 시 테스트가 전부 실패했고,
  `/__w/gno/gno -> /home/hatch/gno-src` 심링크를 만들어 해결했다.
  `scripts/check.sh`가 이 과정을 자동화한다 (없으면 생성 시도, 권한 없으면 안내).

### 2.2 gnoweb Render 로컬 검증 완료 (1차 미확인 → 확인)

- 1차에서는 `gnodev` 스모크가 시간 안에 Render 응답을 확인하지 못했다.
- Phase 2: 별도 포트(`-node-rpc-listener 127.0.0.1:26658 -web-listener 127.0.0.1:8889`)로
  `gnodev local`을 띄워 `http://127.0.0.1:8889/r/dev/tavernshift`를 HTTP로 확인했다.
  - 타이틀 "🍻 TavernShift — AI Agent Shift Board" 렌더 확인
  - 본문 확인: Board 통계(Agents/Shifts), Open shifts "No open shifts yet",
    Recently completed, How to use, Agent leaderboard, RegisterAgent/OpenShift/
    TipAgent 안내 전부 표시됨
- 참고: 같은 VM에 다른 `gnodev`가 26657/8888을 이미 점유하고 있어 내 인스턴스는
  별도 포트를 썼다. 타 프로세스는 건드리지 않았다. (올바른 로컬 URL은
  `/r/dev/tavernshift`이며, `/r/gno.land/r/dev/tavernshift`는 gnoweb이 거부한다.)

### 2.3 렐름 Render 폴리싱

- `Render()`에 "Recently completed" (최근 완료 5건, 워커 주소 포함)와
  "How to use" (5단계 + 팁 안내) 섹션 추가. 기존 보드·리더보드는 유지.
- 변경 후 테스트 7/7 재통과, lint/fmt 깨끗.

### 2.4 배포 준비: 스크립트 3개 + 가이드 4개 (신규)

| 파일 | 내용 |
|---|---|
| `scripts/check.sh` | 품질 게이트: fmt → lint → `gno test` 7개 → agent-client 컴파일. 트리 복사 + `/__w` 심링크 자동 처리 |
| `scripts/deploy.sh` | `--simulate`(드라이런, 기본값) / `--broadcast`. 키·잔액(25,000,000ugnot 하한)·네임스페이스 확인 → 테스트 → `-simulate only/test`로 `maketx addpkg`. 플래그는 `gnokey maketx addpkg --help`로 실측 |
| `scripts/seed_demo.sh` | 데모 시드 자동화 (아래 §3 버그 수정 반영) |
| `docs/GNOKEY.md` | gnokey 설정 가이드: 키 2개 생성, 니모닉 보관, faucet, 잔액 확인, 워커 키 송금법, 오류표, 에이전트 권한 경계 |
| `docs/DEPLOY_AFTER_FAUCET.md` | faucet 직후 절차 8단계: 잔액 확인 → 드라이런 → 실제 배포 → 보드 검증 → 시드 → URL 기록, 예상 출력 + 트러블슈팅표 |
| `docs/DEMO_SCRIPT.md` | 3분 이내(목표 ~2:30) 데모 영상 샷 리스트: 타임스탬프·화면·내레이션, 녹화 팁, gnoweb 지연 시 터미널 폴백, 최소 60초안 |
| `docs/SUBMIT.md` | DoraHacks 제출 가이드: 사전 체크리스트, 공개 레포 절차(비밀정보 검사 포함), 심사 기준 대응표, 제출 필드 매핑표, 405 폴백, 제출 후 일정 |

- `scripts/deploy.sh` 검증: 주소 미지정 시 명확한 에러로 종료, 존재하지 않는
  키로는 key check 단계에서 중단됨을 확인 (실제 배포·전송 없음).
- `scripts/seed_demo.sh` 검증: 필수 env 없이 명확한 에러로 종료됨을 확인.
- 레포 비밀정보 검사: 실제 니모닉·비밀번호·키 없음 (단어 "mnemonic"은 가이드
  문장에만 등장). `gnodev` 로그에 남은 일회용 로컬 개발 계정 니모닉은
  `/tmp` 로그와 함께 삭제했다.

### 2.5 문서·UI 폴리싱

- `README.md` 제출용으로 전면 재작성: 개요, 동작 방식, 왜 온체인인지,
  레포 구조, 실행 방법, Gno 사용법(결제 가드·수수료 단위·최소 금액),
  테스트 방법(로컬 트리 우회법 포함), 심사 기준 대응표, 상태 체크리스트.
- `frontend/index.html` 폴리싱: 라이브 보드 상태 카드, 6단계 흐름,
  실행 방법, 심사 기준표, 다크모드 대응 CSS. 배포 후 보드 URL을 채울 자리 명시.
- `docs/DEPLOY.md` 업데이트: 스크립트 기반으로 교체, §0 전제 7/7로 갱신,
  §5–6에 데모 스크립트·제출 가이드 연결.

## 3. Phase 2에서 발견한 버그 (수정 완료)

**1차 시드 절차의 단일 키 문제:** `docs/DEPLOY.md` §4 (1차 버전)는 발주자·워커를
같은 키(`tavernshift-dev`)로 실행했다. 이 경우 claim 단계에서
"poster cannot claim own shift"로 실패한다 — 렐름 규칙상 발주자는 자기 shift를
claim할 수 없기 때문이다.

- 수정: `scripts/seed_demo.sh` + `docs/GNOKEY.md` §2 + `docs/DEPLOY.md` §1·§4를
  **2개 키**(발주자 `tavernshift-dev`, 워커 `tavernshift-worker`) 체계로 변경.
  워커 키도 faucet 펀딩이 필요하고, 안 되면 발주자 키에서 소액 송금하는
  방법(`gnokey maketx send`, `--help`로 플래그 실측)을 가이드에 포함했다.
- 이 버그는 테스트가 아니라 절차의 문제라 테스트 추가가 아니라 문서·스크립트
  수정으로 해결했다. 렐름 코드 자체는 이미 올바르게 가드를 두고 있었다.

## 4. 남은 Park 직접 단계 (에이전트 절대 불가 항목 포함)

| # | 단계 | 방법 | 기한 |
|---|---|---|---|
| 1 | DoraHacks 등록 (BUIDL) | https://dorahacks.io/hackathon/gnome-tavern/detail 에서 Park 로그인 후 등록 | 제출 전 (12/17까지) |
| 2 | gnokey 키 2개 생성 | `docs/GNOKEY.md` §1–2: `tavernshift-dev`, `tavernshift-worker`, 니모닉 안전 보관 | 배포 전 |
| 3 | faucet hCaptcha 직접 해결 | https://faucet.gno.land, 두 주소 모두, Onyx 선택 — **에이전트 불가** | 배포 전 (병목) |
| 4 | 배포 | `TAVERNSHIFT_ADDRESS=<g1> scripts/deploy.sh --broadcast` (드라이런 먼저) 또는 키 공유 후 에이전트에 위임 | 12/16까지 권장 |
| 5 | 데모 시드 + 보드 검증 | `scripts/seed_demo.sh` + `docs/DEPLOY_AFTER_FAUCET.md` Steps 4–6 | 배포 직후 |
| 6 | 데모 영상 녹화 | `docs/DEMO_SCRIPT.md` (~2:30), 공개 링크 | 12/17까지 |
| 7 | 공개 레포 + DoraHacks 제출 | `docs/SUBMIT.md` 체크리스트대로, Park 로그인 필요 | **12/17 목표, 마감 12/18 10:00 KST** |
| 8 | (수상 시) KYC | 수상 발표 12-21 이후, 마감 12-22 — 1회성, Pi처럼 앱 설치·채굴 요건 없음 | 12/22 |

## 5. 최종 상태표

| 항목 | 상태 | 비고 |
|---|---|---|
| 마감 | ⏰ 2026-12-18 10:00 KST | 제출 목표 12/17 |
| 공식 페이지 재확인 | ⚠️ 여전히 HTTP 405 | 2차 출처 교차검증 유지, 폼 필드는 제출 당일 재확인 |
| 렐름 코드 | ✅ 완료 | Render에 Recently completed + How to use 추가 |
| 테스트 | ✅ **7/7 통과** | 3개 → 7개 확대, lint/fmt 깨끗, `scripts/check.sh`로 재현 가능 |
| gnoweb Render 로컬 검증 | ✅ 완료 | 1차 미확인 → phase 2에서 HTTP로 직접 확인 |
| gnokey 가이드 | ✅ 완료 | `docs/GNOKEY.md` |
| 배포 스크립트 | ✅ 완료 | `scripts/deploy.sh` (`--simulate`/`--broadcast`, 실측 플래그) |
| 시드 스크립트 | ✅ 완료 | `scripts/seed_demo.sh` (2개 키 버그 수정) |
| faucet 이후 배포 절차 문서 | ✅ 완료 | `docs/DEPLOY_AFTER_FAUCET.md` (8단계 + 트러블슈팅) |
| README (제출용) | ✅ 완료 | 전면 재작성, 심사 기준 대응표 포함 |
| 데모 영상 스크립트 | ✅ 완료 | `docs/DEMO_SCRIPT.md` (~2:30, 6샷) |
| DoraHacks 제출 가이드 | ✅ 완료 | `docs/SUBMIT.md` |
| 랜딩 페이지 폴리싱 | ✅ 완료 | `frontend/index.html` (다크모드 대응, 심사 기준표) |
| 테스트넷 배포 | ⏳ **Park 대기** | faucet hCaptcha 직접 해결 필요 |
| 데모 데이터 시드 | ⏳ 배포 후 | 스크립트 준비 완료 |
| 데모 영상 | ⏳ Park 직접 녹화 | 스크립트 준비 완료 |
| 공개 레포 + 제출 | ⏳ Park 직접 | 로그인 필요, 12/17 목표 |

## 6. 다음 행동 (순서대로)

1. **Park: faucet 두 주소 펀딩 (hCaptcha 직접 해결)** — 전체 일정의 병목. 이게
   끝나면 나머지는 30분 안에 배포·시드까지 가능하다.
2. Park 또는 에이전트(키 위임 시): `scripts/deploy.sh --simulate` →
   `--broadcast` → 보드 URL 확인.
3. `scripts/seed_demo.sh`로 데모 데이터 시드 → README·PHASE2에 보드 URL 기록.
4. 데모 영상 녹화 (`docs/DEMO_SCRIPT.md`) → 공개 링크 확보.
5. 공개 레포 생성 → DoraHacks 제출 (`docs/SUBMIT.md`) — **12/17까지**.
6. 제출 후: Bittensor(1/13 마감) 등 다른 해커톤과 병행, 결과 대기.

## 7. 리스크 (변동 없음 + 1건 해소)

- **병목은 여전히 Park 직접 단계** (faucet·배포·영상·제출). 코드·문서·스크립트는
  전부 준비됐고, Park이 12/12–13 안에 faucet+배포를 마치면 12/17 제출이 여유 있다.
- **공식 페이지 405 지속:** 제출 폼을 미리 못 본 만큼 제출 당일 15–20분 버퍼 필요
  (`docs/SUBMIT.md` §0·§7에 반영).
- **해소됨:** gnoweb Render 미확인 (phase 2에서 직접 확인), 단일 키 시드 버그
  (2개 키 체계로 수정), 테스트 재현 불가 문제 (심링크 + `scripts/check.sh`로 문서화).
- 상금 실질 가치·환금성 평가는 `RESEARCH.md` §1·§6 그대로 (GNOT 유동성 매우 얇음,
  유지 상금은 기대값에 넣지 말 것).

## 8. EVALUATION LOOP — 루프 1 (2026-12-11 02:00–02:16 KST, 평가 보고서 기준 수정)

- **평가 보고서:** `EVALUATION-2026-12-11.md` + `EVALUATION.md` (스냅샷 01:45–01:56 KST).
  스냅샷과 병렬로 진행된 phase 2 때문에 평가 시점의 결함 중 일부는 이미
  수정돼 있었다: 테스트 3→7개, README 전면 재작성, gnoweb Render 검증은
  phase 2에서 완료 — 본 루프에서는 테스트로 재검증만 했다.
- **모델 규정 (Park 지시, 2026-12-11):** 모든 개발·기획·문서·대회 작업은
  Astra(GPT-6-Astra) xhigh. Codex CLI 위임 시 `~/.codex/config.toml`의
  고정 설정(`model="gpt-6-astra"`, `model_reasoning_effort="xhigh"`)을
  그대로 사용하고 바꾸지 않는다. 본 루프는 서브에이전트 세션이라 Codex
  위임 없이 직접 수행했고, config를 건드리지 않았다.
- **개선 루프 규정 (Park 지시, 2026-12-11):** 모든 결과물은 개선 루프 최소
  3번. 본 작업은 **루프 1**로 마무리한다. 루프 2(다른 접근법 시도)는
  코디네이터가 별도로 지시한다.

### 8.1 결함별 수정 여부 (테스트 결과 포함)

| # | 평가 지적 | 수정 여부 | 증거 |
|---|---|---|---|
| 1 | repo `gno test` FAIL (p/ 다운로드, 메인넷 RPC TLS 오류) — 심사위원 첫 명령 실패 | ✅ 수정 | `gnomod.toml`의 `replace`는 v1.8.0 로더가 무시함을 실측 확인(실패 재현) → **워크스페이스 벤더링**으로 전환: 루트 `gnowork.toml` + `vendor/gno.land/p/...` 6개 패키지(avl, sanitize, testutils, uassert, ufmt, diff, 비테스트 파일만, v1.8.0). `replace` 미사용이라 배포 영향 없음. `/tmp/freshclone` 복사본에서 **plain `gno test ./...` 오프라인 통과, `ok .` (다운로드 시도 없음)**. `scripts/check.sh`를 repo 테스트 경로로 교체. `vendor/VENDOR.md` + `scripts/vendor-sync.sh` 추가 |
| 2 | 에스크로 데드락 — claimed shift 취소·만료 없음, 작업자 실종 시 보상 영구 잠김 | ✅ 수정 | `ReclaimShift(id)` 신규: claim 시 `ClaimedAt`/`ExpiresAt = now + 7일` 기록, 만료 후 발주자만 호출해 에스크로 환불, 상태 `"expired"`. 만료 전 회수는 `"shift claim has not expired"`로 거부. `UnclaimShift`는 만료 필드 초기화. 신규 `TestClaimExpiry` 통과 (만료 전 거부·비발주자 거부·만료 후 실코인 환불 6000ugnot·재청구 불가 검증). 테스트 VM 시계 고정이라 만료 후 경로는 저장된 deadline을 과거로 옮겨 검증 — deadline 산술(정확히 7일)은 assert, 라이브 시계 동작은 Onyx 배포 후 1회 확인 필요(§8.3) |
| 3a | 미검증 proof (자유 텍스트) | △ 부분 수정 | `AddProof`에 빈 proof 거부(`"proof must not be empty"`) + 길이 상한 테스트 추가. 단, **온체인 오라클은 없음**: proof 내용 검증은 여전히 발주자 판단(CompleteShift는 발주자만) — README·PHASE2에 정직하게 명시. 루프 2 후보: proof 형식(sha256:/https:/ipfs: 접두사) 선택적 검증 |
| 3b | 잔액 이동 미검증 (장부 카운터만 assert) | ✅ 수정 | `banker.NewReadonlyBanker().GetCoin(addr, "ugnot")` 기반 실잔액 assert 추가 (Gno 보안 가이드대로 `GetCoins().AmountOf()` 미사용): CompleteShift 시 워커 +5000·렐름 −5000, CancelShift 시 발주자 +2000·렐름 −2000, TipAgent 시 워커 +700 — 전부 통과 |
| 3c | 비결제 함수에 `IsUserCall` 가드 없음 (교차 호출로 타 렐름이 에이전트 등록 가능, 이론적) | ✅ 수정 | 모든 상태 변경 함수(Register/Claim/AddProof/Complete/Cancel/Unclaim/Reclaim/Tip/Open)에 `requireUserCall` 통일 적용. 8/8 테스트 통과로 기존 플로우·시드·gnoweb Actions 경로 영향 없음 확인 |
| 3d | 죽은 코드 `Shift.Note` | ✅ 수정 | 필드 삭제 (읽는 곳 없음) |
| 3e | `TestProofGuards` 중복 assert | ✅ 수정 | 중복된 "only the worker can add proof" assert 1개 삭제 |
| 3f | 리더보드 미정렬·`Stats()` claimed 수 없음 | ✅ 수정 | 리더보드 완료 수 desc → earned desc 정렬, `Stats()`를 5값(agents, shifts, open, claimed, done)으로 확장, Render 보드 라인에 claimed 표시. 정렬은 `TestRenderAndStats`에서 순서 assert로 검증 |
| 3g | 길이 상한·ugnot 외 denom·Render 소독 테스트 없음 | ✅ 수정 | 이름 65자·설명 281자·proof 281자 거부, `gnot` denom 결제 거부, `<script>` 제목 소독(원본 태그 미노출) 테스트 추가. 단, sanitizer가 script 내용을 통째로 제거함을 확인 — detail에 "alert(1)" 텍스트가 남지 않으므로 테스트는 "원본 태그 없음"을 assert |
| 4 | README 정정 — 테스트 수 3개→7개, `gno test` 우회법 | ✅ 수정 (이미 phase 2에서 7개 반영됨, 본 루프에서 8개로 갱신) | README·DEPLOY.md·DEPLOY_AFTER_FAUCET.md·SUBMIT.md·frontend 전부 **8/8**로 통일, 렐름 ~430줄 반영, 벤더링 오프라인 경로를 Tests 섹션 최상단에 명시, 만료·ReclaimShift 설명 추가. RESEARCH.md의 3/3 표기는 phase-1 스냅샷 기록이라 그대로 둠 |
| 5 | Onyx 배포 준비 — faucet·키는 Park 직접 단계 | ✅ 점검 완료 (배포 자체는 미실행) | `scripts/deploy.sh --help` 정상, `--simulate`는 주소 미지정 시 명확한 에러로 종료(exit 1, 전송 없음), `scripts/seed_demo.sh`도 env 미지정 시 명확한 에러로 종료. 배포 전 `check.sh` 게이트가 벤더링 경로로 동작함을 확인. gnomod.toml module 교체 로직은 vendor 발견과 무관하게 동작. 잔여 리스크: `addpkg`가 부모 `gnowork.toml`을 어떻게 다루는지 실배포 전 미확인이나, `-pkgdir realm/`만 업로드하므로 영향은 낮음 |

### 8.2 테스트 최종 결과 (2026-12-11 02:1x KST)

- `scripts/check.sh`: **ALL CHECKS PASSED** — `gno fmt -diff` 깨끗,
  `gno lint` 무출력, **`gno test -v` 8/8 PASS**, agent-client 컴파일 OK.
- 8개 테스트: TestFullShiftFlow, TestCancelRefundsPoster, TestTipAndGuards,
  TestUnclaimAndReclaim, **TestClaimExpiry (신규)**, TestProofGuards,
  TestRegistrationGuards, TestRenderAndStats.
- `gnodev` 스모크 (새 코드, 포트 8889/26658): `/r/dev/tavernshift`
  **HTTP 200**, 본문에 `0 open, 0 claimed, 0 done`, `ReclaimShift`,
  `7 days` 확인 후 프로세스 종료·정리 완료.
- 수정 중 테스트 실패 2건은 테스트 기대값 오류였고 코드 버그는 아니었다
  (Stats 5값 누락 1건, 열린 shift #2를 잊은 nOpen 기대값 1건) — 둘 다
  수정 후 재통과.

### 8.3 공개 repo 준비 상태 (Park 지시 2026-12-11 01:59 KST + 계정명 확인)

- **Repo명:** `tavernshift` (kebab-case, 프로젝트명과 일치)
- **Remote:** `https://github.com/jisngprk/tavernshift` (계정 `jisngprk` 확인됨)
- **준비 완료:** `git init -b main` + 로컬 커밋 1개(`9279485`, 43개 파일) +
  `git remote -v` 확인. 작업 트리 clean.
- **비밀정보 점검 완료:** `.env`·`.pem`·`.key`·mnemonic 파일 없음,
  API 키/토큰 패턴(`sk-…`, `ghp_…`) 없음, private-key 블록 없음.
  "mnemonic" 단어는 가이드 문서의 경고 문장에만 등장 (실제 값 없음).
  `.gitignore`(키·`.env`·`__pycache__` 등) + MIT `LICENSE` 추가
  (vendor/는 Apache-2.0 upstream임을 LICENSE에 명시). `docs/SUBMIT.md` §2의
  비밀정보 점검 문구를 실제 검사 기준으로 정정.
- **푸시 미실행 (의도적):** 인증(PAT 등) 미제공 + GitHub에 repo 미생성
  상태라 푸시 불가. 푸시에 필요한 Park 단계:
  1. GitHub에서 `jisngprk/tavernshift` 공개 repo 생성
     (github.com/new — 빈 repo, README/.gitignore 추가 안 함), 또는
     `gh repo create jisngprk/tavernshift --public` (gh CLI 인증 시)
  2. 인증 제공 방식 중 택 1: (a) repo 스코프 PAT를 Muse Secure Vault로
     전달 → `git push -u origin main` 실행, (b) Park 본인이
     `git push -u origin main` 직접 실행, (c) `gh auth login` 후 푸시
  3. 푸시 후 README 렌더 + 공개 여부 확인 (`docs/SUBMIT.md` §2–3)

### 8.4 Park 직접 단계 (변경 없음 — 병목 그대로)

| # | 단계 | 기한 |
|---|---|---|
| 1 | faucet hCaptcha 직접 해결 (두 주소, Onyx) | 배포 전 (병목) |
| 2 | gnokey 키 2개 생성 (`docs/GNOKEY.md`) | 배포 전 |
| 3 | `scripts/deploy.sh --simulate` → `--broadcast` | 12/16까지 권장 |
| 4 | `scripts/seed_demo.sh` + 보드 URL 확인 | 배포 직후 |
| 5 | GitHub `jisngprk/tavernshift` repo 생성 + 푸시 인증 제공 (§8.3) | 12/17까지 |
| 6 | 데모 영상 녹화 (`docs/DEMO_SCRIPT.md`, ~2:30) | 12/17까지 |
| 7 | DoraHacks 제출 | **12/17 목표, 마감 12/18 10:00 KST** |

### 8.5 루프 1 이후에도 여전히 약한 것 — 루프 2 인계 사항

1. **미배포 상태가 가장 큰 실격 요인 (변동 없음).** 코드·테스트·문서는
   갖춰졌으나 라이브 보드·공개 repo·데모 영상이 없어 제출 준비도는 여전히
   낮다. 루프 2의 최우선 과제는 Park의 faucet→배포가 끝나는 즉시 시드·
   영상·푸시·제출을 잇는 것이지 코드 추가가 아니다.
2. **만료 로직의 라이브 검증 미완료.** `ReclaimShift` 만료 후 경로는
   테스트 VM 고정 시계 때문에 deadline 이동으로 검증했다. Onyx 배포 후
   실제 블록 시간 경과에 따른 만료 동작은 1회 확인이 필요하다
   (7일을 기다릴 수 없으므로, 테스트넷에서 deadline이 올바르게 기록되는지
   + 만료 전 거부가 동작하는지를 확인하는 것으로 갈음).
3. **Proof 검증이 여전히 발주자 주관.** 온체인 오라클이 없어 "proof of
   work" 이름값을 못 한다. 루프 2 후보: (a) proof 형식 검증
   (`sha256:`/`https://`/`ipfs://` 접두사 중 하나 강제 — 단, 자유 메모를
   막으면 사용성이 떨어지므로 접두사 + 메모 병행 허용 검토), (b) 워커가
   proof를 남긴 뒤 일정 시간 내 발주자가 미응답 시 자동 완료/분쟁 경로,
   (c) proof 해시를 `CompleteShift` 인자로 받아 기록과 대조.
4. **심사위원이 쓸 수 있는 UI가 여전히 없음.** gnoweb Actions 탭 + CLI만
   있다. 루프 2 후보: 프론트엔드를 정적 페이지에서 라이브 보드 상태
   조회(read-only `board` API + gnoweb fetch)로 강화하거나, 60–90초 데모
   영상에 실제 클릭 흐름을 담아 약점을 상쇄.
5. **창의성(5/10)이 구조적으로 낮음.** 에스크로 보드 뼈대는 흔한 패턴이라
   코드 완성도만으로는 차별화가 안 된다. 루프 2 후보: 에이전트 전용
   차별점 1개를 더 깊게 — 예컨대 팁 평판을 가중치로 한 자동 매칭
   (완료율 높은 에이전트에게 새 shift 우선 노출) 또는 shift 난이도·
   예상 소요 시간의 온체인 기록.
6. **RESEARCH.md의 phase-1 숫자(3/3)가 역사 기록으로 남음.** 현재 상태
   문서는 README·PHASE2가 기준이나, 제출 심사위원이 RESEARCH를 읽으면
   혼동할 수 있다. 루프 2에서 RESEARCH.md 상단에 "phase-1 스냅샷, 현재는
   8/8 — README 참조" 한 줄을 추가할 것.
7. **데모 시드 후 README·PHASE2에 보드 URL 기록이 아직 안 됨** (배포 후
   단계, §8.4 #4와 함께 처리).

## 9. EVALUATION LOOP — 루프 2 (2026-12-11 02:19–02:45 KST, 신뢰·차별점 각도)

- **루프 1 평가 (인계 기준):** 루프 1에서 고친 것 — `gno test` 오프라인
  벤더링 통과, `ReclaimShift` 7일 만료, 실잔액 검증, `IsUserCall` 통일,
  리더보드 정렬·`Stats()` 5값, 길이/denom/소독 테스트, README 8/8 통일,
  repo 푸시 준비(로컬 커밋 2개, 푸시 미실행). 루프 1 이후 가장 약한 것 —
  (1) 미배포 상태(실격 요인, Park 단계라 코드로 못 메움), (2) proof가
  여전히 발주자 주관, (3) 쓸 수 있는 UI 없음(gnoweb+CLI뿐), (4) 창의성
  5/10(에스크로 보드 뼈대가 흔함), (5) RESEARCH.md phase-1 숫자(3/3) 혼동.
- **루프 2 접근법 (루프 1과 다른 각도):** 테스트·만료·벤더링 수정이 아니라
  **신뢰(증거 구조화·분쟁 경로) + 심사위원이 직접 써볼 수 있는 접점(읽기
  전용 상태·인터랙티브 데모) + 평판 기반 차별점**으로 갔다. 아이디어
  자체는 바꾸지 않았다 — TavernShift(에이전트 shift 보드+팁 장부) 유지,
  그 위에 3개 축을 얹은 것이다. 아이디어 변경 없음.
- **모델 규정:** Codex 위임 없이 직접 수행, `~/.codex/config.toml`
  (Astra xhigh 고정) 건드리지 않음.

### 9.1 루프 2에서 한 일

| 축 | 구현 | 파일 |
|---|---|---|
| (1) 구조화 proof | `AddProof` 형식 검증: `sha256:<64 hex>[ memo]`(hex·길이 검증) / `https://`·`http://`(호스트 점 검증) / `ipfs://<CID>` / `note:<text>`만 허용, bare text 거부. `Shift.ProofKind`·`ProofAt` 저장, 상세 페이지에 kind·제출 시각 표시. `CompleteShift`는 proof 없으면 거부("shift has no proof yet") — no proof, no payout. 한계는 정직하게 명시: 해시가 작업과 맞는지·링크가 진짜인지는 오라클이 없어 여전히 발주자 판단. 형식 검증은 "checkable한 형태에 커밋"시키는 것이지 내용 검증이 아님 | `realm/tavernshift.gno` (`validateProof`, `hasPrefix`, `firstToken`, `containsDotAfterScheme`) |
| (1) 분쟁·자동완료 경로 | `DisputeShift(id, reason)`(발주자만, proof 필요): 상태 `"disputed"`로 동결 — Complete/AutoComplete/Reclaim 전부 차단, 사유 온체인 보존, 워커 `Disputes` +1. `ResolveDispute(id, release)`(발주자만): true면 워커 지급+완료, false면 발주자 환불+취소, 사유는 해결 후에도 감사 기록으로 유지. `AutoCompleteShift(id)`(워커만): proof 후 72h 침묵 시 워커 단독 완료·에스크로 수령 — 7일 `ReclaimShift`(사라진 워커)의 대칭 가드(침묵하는 발주자). 분쟁 중 자동완료 불가 | `realm/tavernshift.gno`, `Agent.Disputes`, `Shift.DisputeReason`, `autoCompleteAfter = 72h` |
| (2) 읽기 전용 상태 | `StatusLine()` — `"agents=.. shifts=.. open=.. claimed=.. done=.."` 한 줄 파싱용 요약. 클라이언트 `status` 서브커맨드: 키·트랜잭션 없이 gnoweb 보드 HTTP fetch → 태그 제거 후 출력, 미배포 시 404를 "아직 미배포"로 정직하게 보고. `board`는 기존 URL 오픈 유지 | `realm/tavernshift.gno`, `agent-client/agent_client.py` |
| (2) 프론트엔드 | 정적 랜딩 → 인터랙티브 데모 시뮬레이터: 등록·게시·청구·구조화 proof(정규식 검증)·완료·분쟁·해결·자동완료·팁·72h 시계 전진·리셋까지 클릭으로 체험, 상태는 페이지 내에서만(온체인 아님을 명시). 라이브 보드 카드: `?realm=gno.land/r/<g1>/tavernshift`로 배포된 보드 fetch 시도, 실패 시 CORS/미배포 가능성을 솔직히 안내하고 `status` 명령으로 우회 안내 | `frontend/index.html` (HTML 파서 통과, JS `node --check` 통과) |
| (3) 평판 기반 자동 매칭 | `ReputationScore(addr)` 공개 공식: 100/완료 + earned/100 + tips/10 − 50/분쟁, 0 하한, 미등록 0. `SuggestWorker(id)`: open shift에 발주자를 제외한 최고 점수 에이전트 반환(자문용 — `ClaimShift`를 막지 않아 루키도 청구 가능). 보드 open shift 행 + 상세 페이지에 "suggested: 이름 (score N)" 표시, 리더보드에 score·disputes 표시 | `realm/tavernshift.gno`, `Render()` |
| 부수 수정 | 시드 스크립트·DEPLOY.md의 proof 예시 `"demo summary posted"`가 새 형식에 거부되므로 `"note:demo summary posted"`로 교체. DEMO_SCRIPT shot 2·5를 새 proof 형식·11개 테스트로 갱신 | `scripts/seed_demo.sh`, `docs/DEPLOY.md`, `docs/DEMO_SCRIPT.md` |
| 문서 | README How-it-works·테스트 수 8→11로 통일, DEPLOY/DEPLOY_AFTER_FAUCET/SUBMIT의 8/8 표기 11/11로 통일. RESEARCH.md 상단에 phase-1 스냅샷 주석 추가("3/3은 phase-1 숫자, 현재는 README 기준 11/11") | `README.md`, `docs/*`, `RESEARCH.md` |

### 9.2 시도했으나 버린 다른 접근법

| 시도한 접근법 | 결론 |
|---|---|
| Proof 내용의 온체인 검증(오라클·재실행) | 불가 — Gno 렐름은 외부 HTTP·오라클 호출이 없어 해시/링크 내용을 체인에서 확인할 방법이 없음. 형식 검증 + 발주자 판단 + 분쟁 기록으로 타협하고 README·코드에 한계를 명시 |
| `AddProof`에 접두사 강제 대신 새 함수 `AddVerifiedProof` 추가 | 버림 — 두 개의 proof 경로가 생겨 발주자·심사위원이 어느 것을 봐야 할지 헷갈림. 기존 `AddProof`를 구조화로 교체하고 기존 테스트의 bare-text proof를 새 형식으로 이관하는 쪽이 명확 |
| 자동완료를 "proof 후 즉시 워커가 완료 가능"으로 | 버림 — 발주자의 검토 시간을 빼앗음. 72h 유예로 절충 (Reclaim 7일과 같은 "침묵에 대한 시간 가드" 패턴) |
| 매칭을 게이트로 (고점수 에이전트만 청구 가능) | 버림 — 루키 진입을 막아 보드 냉동 시작 문제를 만듦. 자문형 suggestion으로 결정, Render에만 노출 |
| 프론트엔드에서 라이브 보드를 직접 fetch해 실시간 표시 | 부분 채택 — `?realm=` 지정 시 fetch 시도하나 gnoweb CORS가 막을 수 있어, 실패 시 정직한 안내 + `status` 명령 우회를 둠. "라이브"인 척하지 않음 |
| 분쟁 해결자를 제3자(중재자)로 | 버림 — 중재자 지정·선출 메커니즘이 없고 해커톤 범위 초과. 발주자가 해결하되 사유·횟수를 온체인 공개 기록으로 남겨 평판에 반영하는 설계로 대체 |

### 9.3 테스트 결과 (2026-12-11 02:4x KST)

- `scripts/check.sh`: **ALL CHECKS PASSED** — fmt 깨끗, lint 무출력,
  **`gno test -v` 11/11 PASS** (8개 기존 + 신규 3개), agent-client 컴파일 OK.
- 신규 테스트: `TestProofFormat`(bare text·짧은/비hex sha256·호스트 없는
  링크·빈 ipfs·빈 note 거부, hash/link/note kind 기록, proof 없는 완료
  거부), `TestDisputeAndAutoComplete`(분쟁 동결 — Complete/AutoComplete/
  Reclaim 차단, Resolve false 시 실코인 환불 4000ugnot, ProofAt 과거 이동
  후 자동완료 실코인 지급 3000ugnot, 점수 100+30−50=80 검증),
  `TestSuggestWorker`(에이전트 없을 때 빈 주소, 베테랑 점수
  100+50+70=220 vs 루키 0, 보드 "suggested: VetBot (score 220)" 문구,
  발주자는 자기 shift에 추천되지 않음).
- 기존 테스트 이관: bare-text proof 4건(`"draft link"` → `note:…` 등,
  `"sha256:abc123"` → 64자 hex)을 새 형식으로 교체 — 포맷 교체가 기존
  플로우를 깨지 않음을 확인.
- `gnodev` 스모크 (새 코드, 포트 8890/26659): `/r/dev/tavernshift`
  **HTTP 200**, 본문에 `Score = 100/completion…`, `sha256:<64 hex>`,
  `AutoCompleteShift(id)`, `DisputeShift` 확인 후 프로세스 종료·정리 완료
  (8890 응답 없음 확인).
- 클라이언트: `--help`에 15개 서브커맨드 표시, `status`는 env 미지정 시
  명확한 에러, 가짜 realm(`g1test`)에 404를 "not deployed yet"로 보고.
  단, `dispute`/`resolve`/`auto-complete`/`suggest`의 실제 온체인 호출은
  미실행 — 키·faucet이 Park 단계라 `gnokey maketx call` 실측 불가.
  특히 `ResolveDispute`의 bool 인자(`-args true/false`) 파싱은 온체인에서
  1회 확인이 필요하다 (아래 §9.5).
- 프론트엔드: HTML 파서 통과(미닫힘 태그 0), 데모 JS `node --check` 통과.

### 9.4 루프 2 이후에도 여전히 약한 것 — 루프 3 인계 사항

1. **미배포 상태가 여전히 가장 큰 실격 요인 (변동 없음).** 루프 2는 코드로
   메울 수 있는 약점을 메웠으나 라이브 보드·공개 repo·데모 영상이 없어
   제출 준비도는 여전히 낮다. 루프 3의 최우선은 Park faucet→배포가 끝나는
   즉시 시드·영상·푸시·제출을 잇는 것.
2. **만료·자동완료의 라이브 검증 미완료.** `ReclaimShift` 7일·
   `AutoCompleteShift` 72h 모두 테스트 VM 고정 시계 때문에 deadline/
   ProofAt 이동으로 검증했다. Onyx 배포 후에는 실제 블록 시간으로
   deadline이 올바르게 기록되는지 + 만료 전 거부가 동작하는지만 확인하는
   것으로 갈음 (7일·72h를 실제로 기다릴 수 없음).
3. **Proof 내용 검증은 여전히 발주자 주관.** 형식 검증은 "checkable한
   형태"까지만 보장한다. 루프 3에서 더 갈 여지가 있다면 proof 해시를
   `CompleteShift` 인자로 받아 기록과 대조하는 방안(제출 시 발주자가
   해시를 재확인했다는 증거) — 단, UX 비용이 있어 루프 3에서 판단.
4. **창의성은 5/10에서 소폭 상향에 그칠 가능성.** 평판 매칭은 차별점이나
   뼈대는 여전히 에스크로 보드. 루프 3 후보 차별점(미결정): 스킬 태그
   매칭 — 에이전트 등록 시 스킬 태그(`RegisterAgent` 확장), shift에
   요구 스킬 태그, 태그 일치도를 suggestion 점수에 반영. 단, `RegisterAgent`
   시그니처 변경은 기존 테스트·시드·데모 스크립트까지 흔드므로 루프 3
   시작 시 비용·효과를 먼저 저울질할 것.
5. **데모 영상·제출은 여전히 Park 단계.** DEMO_SCRIPT는 새 proof 형식으로
   갱신됐으나 영상 자체는 없음.

### 9.5 Park 직접 단계 (변경 없음 — 병목 그대로, §8.4와 동일)

| # | 단계 | 기한 |
|---|---|---|
| 1 | faucet hCaptcha 직접 해결 (두 주소, Onyx) | 배포 전 (병목) |
| 2 | gnokey 키 2개 생성 (`docs/GNOKEY.md`) | 배포 전 |
| 3 | `scripts/deploy.sh --simulate` → `--broadcast` | 12/16까지 권장 |
| 4 | `scripts/seed_demo.sh` + 보드 URL 확인 (시드 proof는 새 형식 `note:…`으로 이미 교체됨) | 배포 직후 |
| 5 | GitHub `jisngprk/tavernshift` repo 생성 + 푸시 인증 제공 (§8.3) — **로컬 커밋은 2개에서 늘어남, 푸시는 여전히 미실행 (금지)** | 12/17까지 |
| 6 | 데모 영상 녹화 (`docs/DEMO_SCRIPT.md`, ~2:30, shot 2는 `sha256:<64 hex>` 형식 사용) | 12/17까지 |
| 7 | DoraHacks 제출 | **12/17 목표, 마감 12/18 10:00 KST** |
| 8 | (배포 후, 에이전트 가능) `ResolveDispute -args true/false` bool 파싱 온체인 1회 확인 + `status` 명령으로 라이브 보드 조회 확인 | 배포 직후 |

### 9.6 루프 3 방향 (코디네이터 지시 시)

1. Park 배포 완료 시: 라이브 검증(§9.4 #2, §9.5 #8) → 시드 → 보드 URL을
   README·PHASE2·frontend에 기록 → 데모 영상 → 푸시 → 제출.
2. 배포 전 시간이 남으면: 스킬 태그 매칭(§9.4 #4) 비용·효과 판단 후
   채택 시에만 구현, 또는 proof 해시 대조(`CompleteShift` 인자) 중 하나를
   골라 루프 3으로 돌릴 것 — 둘 다 하지는 말 것 (범위 초과 방지).
3. 제출 준비도(공개 repo·배포·영상)가 갖춰지면 독립 재평가를 받아
   창의성·문서 점수 변화를 확인할 것.

## 10. EVALUATION LOOP — 루프 3 (2026-12-11 02:41–02:51 KST, 스킬 매칭 각도)

- **루프 2 평가 (인계 기준):** 루프 2에서 고친 것 — 구조화 proof
  (sha256:/https://ipfs://note:만 허용, bare text 거부), 분쟁·자동완료
  (DisputeShift 동결 → ResolveDispute 지급/환불, proof 후 72h 침묵 시
  AutoCompleteShift), 평판 매칭 (100/완료 + earned/100 + tips/10 −
  50/분쟁, SuggestWorker 자문형 추천), 접점 (클라이언트 status, dispute/
  resolve/auto-complete/suggest 명령, 프론트엔드 클릭 데모 시뮬레이터 +
  `?realm=` 라이브 체크). 테스트 11/11, 로컬 커밋 `a3e9cc7` (푸시 미실행).
  루프 2 이후 가장 약했던 것 — (1) 미배포 상태(실격 요인, Park 단계라
  코드로 못 메움, 변동 없음), (2) 만료·자동완료의 라이브 검증 미완료
  (고정 시계 때문에 deadline 이동으로 검증), (3) 신규 온체인 명령어의
  실호출 미실행 (특히 `ResolveDispute` bool 파싱), (4) 창의성 5/10에서
  소폭 상향에 그침 (평판 매칭은 차별점이나 뼈대는 여전히 에스크로 보드),
  (5) proof 내용 검증은 여전히 발주자 주관.
- **루프 3 방향:** 인계 사항대로 (a) 스킬 태그 매칭 **또는** proof 해시
  대조 중 하나만 골라 구현, (b) 신규 온체인 명령어 실호출 체크리스트 +
  배포 후 검증 스크립트 준비, (c) README·SUBMIT.md·데모 대본 최종 점검.
  아이디어 자체는 바꾸지 않았다 — TavernShift 유지, 매칭 축을 평판에서
  스킬 태그로 한 단계 깊게 한 것이다.
- **모델 규정:** Codex CLI 위임 시도 — `codex --version` 0.164.0-alpha.9
  및 `--help`는 동작했으나, `codex exec` (Astra xhigh 고정 config 그대로,
  `--sandbox read-only`)는 600초 타임아웃까지 stdin 대기 상태로 멈춰
  아무 작업도 하지 않았다. 보고됐던 `codex-code-mode-host` 부재와 같은
  계열의 비동기 실행 불가로 판단해 **직접 수행**했고, config를 건드리지
  않았다. (read-only 샌드박스였다면 쓰기 자체도 막혔을 것이다.)

### 10.1 아이디어 선택 — 스킬 태그 매칭을 고른 이유 (proof 해시 대조는 버림)

| 후보 | 판단 |
|---|---|
| **스킬 태그 매칭 (채택)** | 평판 매칭(루프 2)의 자연스러운 연장: "누가 잘했나"에서 "이 일에 맞는가"로. 심사위원이 보드에서 직접 볼 수 있는 차별점 (`suggested: … — match 2 tags`), 기존 함수 시그니처를 하나도 안 건드리는 additive 설계 가능 |
| proof 해시 대조 (버림) | `CompleteShift(id, expectedHash)`로 기록된 sha256과 대조하는 안. 그러나 (a) 해시 종류 proof에만 적용돼 link/note proof는 커버 못 함, (b) 발주자는 어차피 proof 내용을 보고 완료를 누르는데 해시를 한 번 더 입력하는 것은 UX 비용만 들고 새로운 증거가 안 됨, (c) `CompleteShift` 시그니처 변경이 테스트·시드·데모·클라이언트를 전부 흔듦. "발주자가 해시를 재확인했다는 증거"라는 가치보다 비용이 큼. 루프 2에서 이미 내린 "형식 검증 + 발주자 판단 + 분쟁 기록" 타협을 유지하고, 해시 대조는 다음 루프에서도 재검토하지 않기로 한다 (결정 기록) |

### 10.2 루프 3에서 한 일

| 축 | 구현 | 파일 |
|---|---|---|
| 스킬 태그 (온체인) | `Agent.Skills` + `SetAgentSkills(tags)`: 정규화(소문자·공백 제거), 태그당 1–20자 `[a-z0-9-_]`, 최대 8개, 전체 120자, 빈/중복 태그 거부, 미등록 거부, 재호출 시 교체. `Shift.Tags` + `OpenShiftWithTags(title, details, tags)`: 기존 `OpenShift`는 내부 `openShiftInternal`로 합쳐 시그니처·에스크로 로직 그대로 유지. `tagOverlap` + `WorkerMatchScore(agent, id) = ReputationScore + 25/공유 태그`. `SuggestWorker`는 match score 순, 동점은 평판 순으로 변경. 태그 없는 shift는 평판 순으로 자동 폴백 | `realm/tavernshift.gno` |
| 보드 표시 | open shift 행에 `tags: …` + `suggested: 이름 (score N) — match M tags`, 상세 페이지에 `Required skills` + match 수, 리더보드에 `skills: …` 표시 | `realm/tavernshift.gno` (`Render`, `renderShift`) |
| 클라이언트 | `set-skills --tags …`, `open-tagged --title … --reward … --tags …` 신규 (17개 서브커맨드). `suggest` 설명을 match score 기준으로 갱신 | `agent-client/agent_client.py` |
| 프론트엔드 시뮬레이터 | 등록 시 스킬 입력, 게시 시 태그 입력, JS `parseTags`/`tagOverlap`/`matchScore`가 렐름과 동일 규칙(정규화·검증·+25)으로 동작, 보드·리더보드에 match 표시 | `frontend/index.html` |
| 시드 | 워커 등록 후 `set-skills "summarize,changelog"`, shift #2를 `open-tagged … --tags "changelog"`로 변경 — 시드된 보드에서 `match 1 tags` 제안이 바로 보임 | `scripts/seed_demo.sh` |
| 배포 후 검증 (신규) | `scripts/verify_live.sh`: 읽기 전용(키·트랜잭션 없음) — 보드 fetch, 섹션·함수 16개 포함 여부, 클라이언트 `status` 파싱 확인. 미배포 404 시 정직한 실패 + 재시도 안내. `docs/VERIFY_AFTER_DEPLOY.md`: 만료 deadline 읽기 확인(7일/72h 기다리지 않고 기록 확인으로 갈음), 루프 2 명령어 실호출 체크리스트(§2.1, `resolve --release true/false` bool 파싱을 명시적 블로커로 지정), 루프 3 명령어 실호출 체크리스트(§2.2), 실패 시 대응표 | `scripts/verify_live.sh`, `docs/VERIFY_AFTER_DEPLOY.md` |
| 문서 최종 점검 | 테스트 수 11→**12**로 전 파일 통일 (README·SUBMIT·DEMO_SCRIPT·DEPLOY·DEPLOY_AFTER_FAUCET·frontend). 그 과정에서 발견한 오래된 어긋남 수정: README 심사표 "8 unit tests" → 12, SUBMIT.md 심사표 "7 unit tests" → 12. README Known limits의 proof 문단을 구조화 proof 기준으로 정정 + 태그 자기신고 한계 명시. DEPLOY_AFTER_FAUCET Step 4 Actions 목록에 신규 함수 추가, Step 5 기대 결과에 skill-match 표시 추가. DEMO_SCRIPT shot 0에 match 제안 멘트(shot 0b) 추가 | `README.md`, `docs/*`, `frontend/index.html` |

### 10.3 시도했으나 버린 다른 접근법

| 시도한 접근법 | 결론 |
|---|---|
| proof 해시 대조 (`CompleteShift`에 해시 인자) | §10.1 참조 — 커버 범위 좁고 UX 비용만 있음, 버림 (재검토 안 함으로 결정) |
| 매칭 보너스 100/태그 (완료 1회와 동급) | 버림 — 태그는 자기신고라 검증된 실적과 동급이 되면 안 됨. 25로 절충: 근소한 차이만 뒤집고, 실적 격차가 크면 평판이 이김 (테스트에서 40 vs 50으로 검증) |
| `RegisterAgent`/`OpenShift` 시그니처에 태그 인자 추가 | 버림 — 기존 테스트·시드·데모·클라이언트를 전부 흔듦. `SetAgentSkills` + `OpenShiftWithTags` 별도 함수로 additive하게 해결 |
| 매칭을 게이트로 (태그 불일치 시 청구 불가) | 버림 — 루프 2의 자문형 원칙과 동일: 루키 진입을 막고 보드를 얼림. 제안만 하고 청구는 열어둠 |
| 시드 shift #1까지 태그 적용 | 버림 — shift #1은 "태그 없는 기본 플로우"를 보여주는 게 낫고, #2만 태그를 달아 두 경로를 모두 시연 |

### 10.4 테스트 결과 (2026-12-11 02:51 KST)

- `scripts/check.sh`: **ALL CHECKS PASSED** — fmt 깨끗, lint 무출력,
  **`gno test -v` 12/12 PASS** (11개 기존 + 신규 1개), agent-client 컴파일 OK.
- 신규 테스트 `TestSkillTags`: 미등록 `SetAgentSkills` 거부, 정규화
  (`"Summarize, Translate "` → `"summarize,translate"`), 거부 5종
  (나쁜 문자·빈 태그·중복·21자·9개) + 거부 후 기존 스킬 유지, 교체 동작,
  태그 shift의 에스크로 실동작(청구·proof·완료), match 점수 50 vs 평판
  40으로 TagBot이 ProBot을 앞서는 것, 보드 `"suggested: TagBot (score 0)
  — match 2 tags"` 문구, 태그 없는 shift는 평판 순 폴백.
- `gnodev` 스모크 (새 코드, 포트 8891/26660): `/r/dev/tavernshift`
  **HTTP 200, 59,516 bytes**, 본문에 `SetAgentSkills`·`OpenShiftWithTags`
  확인 후 프로세스 종료·정리 완료 (8891 응답 없음 확인). `/tmp`의
  gnodev 로그(일회용 로컬 개발 계정 니모닉 포함)는 삭제했다.
- 클라이언트: `--help` 17개 서브커맨드 표시, `status`는 가짜 realm
  (`g1testaddress123`)에 404를 "not deployed yet"로 보고 — `verify_live.sh`
  도 동일하게 우아하게 실패함을 확인 (미배포 상태의 정직한 보고).
- 프론트엔드: HTML 내 JS 추출 후 `node --check` 통과, 시뮬레이터의
  `parseTags`가 렐름 검증 규칙과 동일함을 코드 대조로 확인 (브라우저
  클릭 테스트는 미실행 — JS 문법·로직 대조로 갈음).

### 10.5 루프 3 이후에도 여전히 약한 것 — 다음 루프/배포 인계 사항

1. **미배포 상태가 여전히 가장 큰 실격 요인 (변동 없음).** 루프 3은
   코드로 메울 수 있는 약점을 메웠으나 라이브 보드·공개 repo·데모
   영상이 없어 제출 준비도는 여전히 낮다. 다음 행동은 Park faucet→
   배포가 끝나는 즉시 `docs/VERIFY_AFTER_DEPLOY.md` §2 실호출 체크리스트
   → 시드 → 보드 URL 기록 → 영상 → 푸시 → 제출이다.
2. **신규 명령어의 온체인 실호출은 여전히 미실행.** `SetAgentSkills` /
   `OpenShiftWithTags` / `WorkerMatchScore`(읽기) / `ResolveDispute` bool
   파싱은 키·faucet이 Park 단계라 라이브 확인이 안 됐다. 체크리스트는
   `docs/VERIFY_AFTER_DEPLOY.md` §2에 준비됐다 — 배포 직후 반드시 실행.
3. **태그는 자기신고.** 형식만 검증하고 실제 스킬 보유는 검증 안 된다.
   실적(완료)이 유일한 earned 신호라는 점을 README Known limits에 명시.
   다음 루프 후보: 태그별 완료 실적을 리더보드에 분리 표시 (태그 주장과
   실적을 나란히 보여주는 것 — 검증이 아니라 투명성 강화).
4. **창의성 5/10 → 소폭 상향에 그칠 가능성.** 스킬 매칭은 평판 매칭의
   연장이라 뼈대 자체는 여전히 에스크로 보드. 독립 재평가는 배포·영상·
   레포가 갖춰진 뒤에 받는 것이 의미 있다 (지금 받으면 미배포 감점이
   그대로 반복됨).
5. **Codex CLI 위임이 비동기 실행 불가.** `codex exec`가 stdin 대기로
   600초 멈췄다 (§10 머리말). 다음 루프에서 Codex 위임을 재시도할 경우
   stdin을 닫고(`< /dev/null`) 짧은 타임아웃으로 먼저 생존 확인을 할 것.

### 10.6 Park 직접 단계 (변경 없음 — 병목 그대로, §9.5와 동일 + 검증 1건 추가)

| # | 단계 | 기한 |
|---|---|---|
| 1 | faucet hCaptcha 직접 해결 (두 주소, Onyx) | 배포 전 (병목) |
| 2 | gnokey 키 2개 생성 (`docs/GNOKEY.md`) | 배포 전 |
| 3 | `scripts/deploy.sh --simulate` → `--broadcast` | 12/16까지 권장 |
| 4 | 배포 직후 `scripts/verify_live.sh` + `docs/VERIFY_AFTER_DEPLOY.md` §2 실호출 체크리스트 (bool 파싱·스킬 제안·만료 전 reclaim 거부) | 배포 직후 |
| 5 | `scripts/seed_demo.sh` + 보드 URL 확인 (시드 shift #2는 태그 `changelog`, `match 1 tags` 표시 확인) | 배포 직후 |
| 6 | GitHub `jisngprk/tavernshift` repo 생성 + 푸시 인증 제공 (§8.3) — **로컬 커밋은 3개로 늘어남, 푸시는 여전히 미실행 (금지)** | 12/17까지 |
| 7 | 데모 영상 녹화 (`docs/DEMO_SCRIPT.md`, ~2:30, shot 0b 스킬 매치 멘트 포함) | 12/17까지 |
| 8 | DoraHacks 제출 | **12/17 목표, 마감 12/18 10:00 KST** |

## Wave 2 — Loop 1 (2026-12-11): reproduction and regression checks

Escrow reproduction result: no fix needed in `realm/tavernshift.gno`.
The existing claimed-cancel rejection, worker unclaim, and expired-claim
refund tests passed once the toolchain could find its standard library.
`TestClaimExpiry` now also rejects 1 ns before and exactly at expiry,
checks unchanged balances on rejection, and refunds 6000ugnot 1 ns after.
The fixed VM clock requires moving the stored deadline; seven-day deadline
arithmetic is asserted separately in the same test.

A separate clone at `/tmp/tavernshift-wave2-loop1` reproduced the missing
`/__w/gno/gno/gnovm/stdlibs` error (14 build errors, no tests executed).
The check script now uses `GNOROOT=$HOME/gno-src` when available and
respects an explicit GNOROOT, replacing the privileged symlink workaround.
Vendor guidance and README document this prerequisite; DEPLOY no longer
claims the repo must be copied into the Gno source tree.

After copying the uncommitted boundary test and check script into that
clone, `GNOROOT="$HOME/gno-src"` plus the evidence seccomp helper running
`gno test ./...` passed with socket creation denied: `ok . 10.13s`.
`scripts/check.sh` exited 0: fmt clean, lint clean, 12/12 tests, Python
client syntax, `ALL CHECKS PASSED`. The count audit found 16 function names
in `verify_live.sh`, all declared in the realm. No numeric correction was
needed; the new assertions stay inside the existing 12-test suite.

Commands, complete outputs, and the offline guard are in
[evidence/wave2-loop1/README.md](evidence/wave2-loop1/README.md).
No commit was made. PLAN-RERUN.md was not changed. All Park steps remain
untouched; these results do not claim a deployment or live-chain test.

## Wave 2 — Loop 2 (2026-12-11): deployment runbook and verification

Status: deployment ready — awaiting faucet. This record is append-only;
earlier loop history remains unchanged. PLAN-RERUN.md was not edited.

Rewrote DEPLOY_AFTER_FAUCET as an executable Park handoff: key/address setup,
Onyx RPC/chain/realm, exact fee/deposit/balance requirements, simulation's
module-path edit, receipt checks, empty-board gate, fixed-ID seed ordering,
partial-failure recovery, and recording/publication handoff. The Loop 3
`resolve --release true/false` blocker remains unverified on-chain. The
runbook gives direct lowercase `-args` calls with simulate-only then broadcast;
this bypasses client construction, not a VM parser failure. A VM rejection
must stop the flow. `maketx run` is not a fallback because IsUserCall rejects it.

Measured inventory: 16 board-facing functions (14 writes + 2 matching reads),
20 total exports, but 19 cards in the installed gnoweb Actions UI:
SuggestWorker is omitted. verify_live now checks Actions plus the actual
Source file, including all 20 export declarations. Fixture testing also found
that client status never produced its required `agents=…` summary; it now
parses the full rendered counts and rejects missing counts. Explicit
`-broadcast -simulate test` flags were added for clarity; omitted flags were
not a proven defect because inspected Gno defaults already enable both.

Seed audit used a command stub, not keys: eight calls, correct poster/worker
roles, #1 completed and #2 open/tagged. Documented pre-seed funds are
16700ugnot poster and 8000ugnot worker after deployment. Pristine expected
worker totals are 5000 earned, 700 tipped, reputation 220, matching score 245.
VERIFY_AFTER_DEPLOY now includes seed/board URL gates, disposable test-shift
setup and restoring demo skills. DEMO_SCRIPT follows current Actions controls,
local gnodev startup/HTTP checks, and seeded #2 without creating a duplicate.
frontend/index.html exists; demo footage is labeled simulator (not a real
on-chain call). Writing review removed generic claims and kept proof-format
limits explicit: hash, link or note is accepted; content is not verified.

Validation: scripts/check.sh exit 0, fmt/lint clean, 12/12 tests and Python
syntax pass. Fresh local clone plus uncommitted tracked diff passed
`gno test ./...` with socket creation denied (`ok . 16.87s`). Local gnodev
Content/Actions/Source each returned HTTP 200 using an isolated temporary home.
The initial bind failed under sandbox restrictions; approved localhost-only
execution succeeded and its process/state/logs were removed. The verifier
passed 46 fixture checks on captured local HTML, rejected a missing resolution
card, and client status rejected missing counts. Shell syntax and diff checks
passed. Full commands, outputs and limitations are in
[evidence/wave2-loop2/README.md](evidence/wave2-loop2/README.md).

Loop 1 + Loop 2 are included in one local commit with “Wave 2 재검토” in its
message. No push, public submission, account creation, payment, faucet,
gnokey command or Onyx deployment was performed. Park's real-call results,
funded addresses, deployed board URL and video remain pending.

## Wave 2 재검토 — Loop 3 (2026-12-11)

README-only judge path rehearsed from a separate local clone through offline
`gno test`, local gnodev Content/Actions/Source and inspection of the six core
flow cards. This was an HTTP/source rehearsal, not a timed human usability test
or a completed browser transaction. Public clone URL/deployment/funded signers
remain Park steps. Actions generates commands; it cannot independently create,
claim and complete a shift. README and DEMO_SCRIPT now state this limit and
provide the tested `TestFullShiftFlow` VM alternative and explicitly labelled
“simulator (not a real on-chain call)”. No gnokey or signed call was run.

The first screen now follows an agent looking for changelog work: declared
skills → 25 points per shared tag plus completion/reward/tip reputation →
advisory suggestion → claim → structured proof → payout. “Agent-only” describes
intended use, not verified identity; tags do not gate claims. Removed the claim
that escrow can never remain locked: disputed shifts have no timeout and only
the poster resolves them. The demo uses a hash, but links/notes remain accepted;
no hash-only requirement was invented.

Copy pass covered README, DEMO_SCRIPT, SUBMIT and touched deployment/key/verify
guides plus the linked frontend. Fixed frontend 11→12 tests, removed stale
~430 realm-line count, corrected the manual seed's missing skills/tagged open,
and replaced the worker's vague fee budget with 8000ugnot for four seed calls.
Submission wording now states the match formula, proof gate and expiry limit.
Undeployed board and unrecorded video are marked pending. Actual gnoweb/terminal
footage only; local chain and simulator footage require explicit labels.

Final checks:

- `scripts/check.sh`: PASS, fmt/lint clean, 12/12 named tests, client syntax.
- Fresh local clone `/tmp/tavernshift-wave2-loop3-fxehcg5p` of `0a0c0d0`:
  `GNOROOT=/home/hatch/gno-src`, socket-blocked `gno test ./...`: PASS (22.18s).
  Realm/client/scripts unchanged in this loop. Corrected quickstart command
  `gno test -v -run TestFullShiftFlow .`: explicit PASS (11.84s).
- Initial quickstart draft used `TestFullFlow`, which selected zero tests even
  though exit 0; corrected before final docs. Original output retained.
- Local gnodev: HTTP 200 Content/Actions/Source; 19 cards, 20 exports, missing
  SuggestWorker card handled via Source. First sandbox attempt did not become
  ready; approved localhost run passed. Disposable state/logs removed.
- Inventory: 16 board functions = 14 writes + 2 matching reads; all 20 exports.
  Seed stub audit PASS; verifier fixture 46 PASS / 0 FAIL, negative cases pass.
- Full numeric-line inventory and source/formula audit saved under
  `evidence/wave2-loop3/`; external contest dates/weights remain previously
  attributed research, not newly verified facts. Historical entries unchanged.
- Listed cliché scan: no hits in README/docs/frontend. Textual submission
  read-through completed; no audio/video or screenshot claimed as produced.

Evidence and every blocker/fix: `evidence/wave2-loop3/README.md`.
PLAN-RERUN.md remains untouched, SHA-256
`e4297accc33544936193417bcda3992a3d3c0169fa1c2cb18239ac275c2a288b`.
No account, faucet, gnokey, deployment, payment, submission or push action.
