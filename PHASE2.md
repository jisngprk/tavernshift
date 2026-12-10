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
