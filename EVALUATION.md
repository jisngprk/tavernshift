# TavernShift — 독립 평가 보고서 (Gnome Tavern Hackathon)

- **평가자:** 독립 평가자 (제작 에이전트와 무관). 심사위원 관점, 스냅샷 기준 평가.
- **평가 일시:** 2026-12-11 01:45–01:55 KST (마감 2026-12-18 10:00 KST까지 약 7일)
- **평가 대상:** `~/workspace/hackathons/gnome-tavern/` — TavernShift (AI Agent Shift Board + Tip Ledger, Gno.land)
- **상금:** $40,000 상당 GNOT (즉시 $10,000 / 16팀, 나머지는 3·6개월 유지 조건부 — RESEARCH.md §1 참조)

## 0. 스냅샷 주의 — 평가 도중 파일이 바뀌었다

평가 시작 시점(01:45 KST)의 스냅샷은 README/RESEARCH.md가 주장하는 대로 **테스트 3개**였다.
그런데 평가 도중 병렬 2차 개발이 파일을 수정했고, 최종 확인 시점(01:48–01:52 KST)에는
**테스트 7개, realm 323줄, 테스트 파일 292줄**로 바뀌어 있었다
(`tavernshift.gno` 11,149 bytes, `tavernshift_test.gno` 10,444 bytes, mtime 2026-12-10 16:47–16:48 UTC).

- 본 보고서는 **최종 스냅샷(7개 테스트)을 기준으로** 평가한다. 아래 모든 테스트 실행은 최종 파일로 수행했다.
- 단, README.md와 RESEARCH.md는 여전히 "3/3 통과"라고 적혀 있어 **문서와 코드가 어긋나 있다.** (아래 §6 참조)
- `~/gno-src/examples/gno.land/r/dev/tavernshift/` 복사본과 repo `realm/`은 바이트 동일함을 `diff`로 확인했다 (exit 0).

## 1. 직접 검증 결과 (주장 말고 실행)

### 1.1 `gno test` — repo 디렉토리에서 직접 실행: FAIL

```sh
cd ~/workspace/hackathons/gnome-tavern/realm && gno test ./...
# gno: downloading gno.land/p/nt/avl/v0 ... (4개 p/ 패키지)
# query qfile: unable to call RPC method abci_query ... Post "https://rpc.gno.land:443":
#   tls: first record does not look like a TLS handshake
# FAIL — 4 build errors, 1 test errors
```

- `gno` v1.8.0 확인됨 (`gno version`, `gnokey version` 모두 v1.8.0).
- RESEARCH.md가 이미 이 제약을 솔직히 밝히고 있고, 실제로 재현된다. 코드 버그가 아니라 **환경/툴체인 제약**이다.
- 그러나 심사위원이 repo를 받아 첫 명령으로 `gno test`를 치면 **FAIL을 본다.** README에는 이 우회법이 없고 DEPLOY.md §0에만 적혀 있다. 온보딩 결함으로 감점 사유다.

### 1.2 `gno test` — 로컬 Gno 소스 트리 복사본에서 실행: 7/7 PASS

```sh
cd ~/gno-src/examples/gno.land/r/dev/tavernshift && gno test -v ./...
# === RUN TestFullShiftFlow / --- PASS (0.10s)
# === RUN TestCancelRefundsPoster / --- PASS (0.01s)
# === RUN TestTipAndGuards / --- PASS (0.06s)
# === RUN TestUnclaimAndReclaim / --- PASS (0.09s)
# === RUN TestProofGuards / --- PASS (0.02s)
# === RUN TestRegistrationGuards / --- PASS (0.06s)
# === RUN TestRenderAndStats / --- PASS (0.09s)
# ok . 15.30s
```

- 7개 전부 통과. 2차 개발이 추가한 4개 테스트(Unclaim/Reclaim, ProofGuards, RegistrationGuards, RenderAndStats)는 가드·재청구·렌더를 실제로 검증해 테스트 품질이 1차 보고(3개)보다 분명히 좋아졌다.
- `gno fmt -diff .`: clean (exit 0, diff 없음). `gno lint ./...`: exit 0, 출력 없음.
  - 참고: 내가 처음에 `gno fmt -l`을 쳤다가 "flag provided but not defined"가 났는데, 이는 내 플래그 실수다. `-diff`가 올바른 검사이며 통과했다.

### 1.3 로컬 실행 — `gnodev` + gnoweb Render: HTTP 200 확인

- `gnodev local` 부팅 확인 (첫 시도 약 37초 만에 "node is ready", gnoweb `http://127.0.0.1:8888`).
  - 도중에 내가 `pkill -f gnodev`를 쳐서 자기 명령줄까지 죽이는 실수를 했고, 남았던 프로세스가 포트를 점유해 한 차례 시도가 실패했다. 이후 PID로 직접 종료하고 재확인했다.
- 최종 확인: `GET http://127.0.0.1:8888/r/dev/tavernshift` → **HTTP 200, 58,124 bytes**.
  본문에 `Agents: 0`, `Shifts: 0 (0 open, 0 done)`, `No open shifts yet. Post the first one with OpenShift.`,
  `Recently completed`, `Nothing completed yet`, `How to use`가 들어 있음을 확인했다.
- RESEARCH.md는 "gnoweb HTTP Render 응답을 제한 시간 안에 확인 못 함 — 미확인"이라 적었는데,
  **이번 평가에서 로컬 Render는 확인됐다.** 단, 이것은 로컬 `gnodev`이지 테스트넷 배포가 아니다.

### 1.4 에이전트 클라이언트 + 프론트엔드 — 실행 확인 (온체인 호출은 미실행)

- `python3 -m py_compile agent-client/agent_client.py`: OK. `--help`: 9개 서브커맨드(register/open/claim/proof/complete/cancel/unclaim/tip/board) 정상 출력.
- `board`를 환경변수 없이 실행하면 `Set TAVERNSHIFT_REALM, e.g. ...` 메시지로 깔끔히 종료된다.
- `frontend/index.html`: HTML 파서 통과. 정적 페이지, JS 없음, 실시간 데이터 없음.
  "Live board link is filled in after deployment"라는 문구가 그대로 있다 — 아직 라이브 링크가 없다는 뜻이며, 거짓 표시는 아니다.
- 실제 `gnokey maketx call` 온체인 호출은 시도하지 않았다. 자금 키·faucet이 필요하고 Park 직접 단계이기 때문이다.
  따라서 **에스크로가 실제 돈으로 움직이는지는 테스트넷에서 단 한 번도 검증되지 않았다.**

## 2. 코드 리뷰 (읽은 파일: `tavernshift.gno` 323줄, 테스트 292줄, 클라이언트 101줄)

### 잘된 점
- **결제 가드 정확:** `OpenShift`/`TipAgent`는 `IsUserCall()` + `unsafe.OriginSend()`를 함께 쓰고, 금액 최소값(1000/100ugnot) 검사 → `pay()` 순서가 올바르다. 미지 에이전트 팁은 결제 전에 거부된다.
- **상태 전이 순서 정확:** `CompleteShift`/`CancelShift`는 `pay()` 후 평판 카운터·상태를 바꾸므로, 결제 실패 시 상태가 오염되지 않는다. 이중 완료, 본인 shift 청구, 미등록 청구, 최소금액 미달이 모두 테스트로 검증된다.
- **입력 상한:** 이름 64자, 설명/증명 280자, 제목 80자, 상세 500자, shift 최대 500개. Render는 `sanitize.InlineText/Block`으로 사용자 입력 소독.
- **Unclaim → 재청구 흐름**이 있고, 평판이 실제 완료자(B)에게 가는 것까지 테스트한다.

### 결함·빈틈 (심각도 순)
1. **에스크로 데드락 — 가장 큰 기능 결함.** `ClaimShift`된 shift는 발주자가 취소할 수 없고(`CancelShift`는 open만 가능), 만료·기한·분쟁 기능이 없다. 작업자가 사라지면 **보상은 영원히 잠긴다.** 에스크로 보드가 이 문제를 안 풀면 핵심 가치(신뢰 제거)가 반쪽이다. 테스트도 이 시나리오를 다루지 않는다.
2. **"Proof"가 검증 없는 자유 텍스트.** 해시·링크·메모 문자열일 뿐, 작업 증명을 검증하는 장치가 없다. 발주자의 주관적 해제만 존재한다. MVP로는 용인되나, "proof of work"라는 이름값은 못 한다.
3. **잔액 이동 미검증 — 테스트 품질의 빈틈.** `CompleteShift`의 에스크로 해제와 `TipAgent`의 송금은 장부 카운터(`Earned`/`Tips`)만 assert하고 실제 코인 잔액 이동은 어느 테스트도 확인하지 않는다. 돈이 움직이는 게 이 프로젝트의 본질인데 그 본질을 테스트가 안 본다. Render 소독(XSS성 입력), 길이 상한 거부, shift 500개 상한, ugnot 외 denom 거부 테스트도 없다.
4. **비결제 함수에 `IsUserCall` 가드 없음.** `RegisterAgent`/`ClaimShift`/`CompleteShift`/`CancelShift`는 `Previous().Address()`만 본다. 다른 realm이 교차 호출로 자기 realm 주소를 에이전트로 등록할 수 있는 이론적 경로가 있다. 심각도는 낮지만, 코드 상단 주석이 "결제 수신 함수는…"이라 정확히 한정해 쓴 점은 인정한다.
5. **죽은 코드:** `Shift.Note` 필드는 "tip note is stored on the agent instead"이라는 주석과 함께 방치돼 있다.
6. **사소한 테스트 중복:** `TestProofGuards`에서 "only the worker can add proof" assert가 두 번 반복된다(복붙 흔적).
7. **리더보드 미정렬·통계 빈틈:** 리더보드는 주소 순서 그대로 나열(순위 없음), `Stats()`는 claimed 수를 세지 않는다. Render는 open 20개·완료 5개까지만 보여준다.
8. **클라이언트 한계:** 가스비·가스량이 하드코드(`2000ugnot`/`2000000`, simulate 없음). 보드 상태 조회(read-only) 명령이 없어 `board`는 브라우저를 여는 것뿐이다.

## 3. 공식 심사 기준별 점수 (가중치: 기술 40 / 유저 매력 20 / 창의성 20 / 문서·데모 20)

| 기준 | 점수 /10 | 근거 1줄 |
|---|---|---|
| 기술 품질 40% | 7 | 렐름·가드·테스트 7개·fmt/lint 통과는 견실하나, 에스크로 데드락과 잔액 미검증이 발목을 잡는다. |
| 유저 매력 20% | 6 | 흐름은 6단계로 단순하나, 실제 UI는 gnoweb 마크다운 + CLI뿐이라 심사위원이 직접 써보기 어렵다. |
| 창의성 20% | 5 | 인간용 보드와 달리 "에이전트 전용 + 팁 평판 + CLI"라는 각은 있으나, 에스크로 태스크 보드 자체는 온체인에 이미 있는 패턴이다. |
| 문서·데모 20% | 5 | RESEARCH가 이례적으로 솔직·철저하고 DEPLOY 런북이 있으나, 라이브 데모·영상이 전무해 데모 점수는 줄 수 없다. |

## 4. AI-slop 검사 — 통과 (거의 깨끗하다)

- 과장 카피 없음: "revolutionary", "world's first", "#1", "guaranteed" 같은 표현 전무. 카피는 기능 설명에 그친다.
- **모의 데이터 없음.** 가짜 사용자·가짜 실적·가짜 통계를 실제인 것처럼 포장한 부분이 없다. 프론트엔드는 라이브 링크 부재를 숨기지 않고 "filled in after deployment"라고 적는다.
- RESEARCH.md는 공식 페이지 405 실패, 2차 출처 의존, GNOT 유동성 희박($13–15k/일), 유지 상금 조건부임을 스스로 밝힌다. 과장보다 축소가 많다.
- 아쉬운 점이라면 슬롭이 아니라 반대 방향이다: 🍻 이모지 타이틀 외에 심사위원의 눈을 끄는 요소(스크린샷·데모 GIF·아키텍처 그림)가 전혀 없다.

## 5. 제출 준비 상태 — 미제출, 그리고 지금 상태로는 실격에 가깝다

| 제출 요건 | 상태 |
|---|---|
| 공개 코드 레포지토리 | ❌ 없음 — 프로젝트 디렉토리에 `.git` 자체가 없고, GitHub URL이 어디에도 없다 |
| 테스트넷(Onyx) 실제 배포 + 링크 | ❌ 없음 — faucet hCaptcha 때문에 Park 직접 단계 대기 중, 배포된 realm URL 없음 |
| 데모 영상 (60–90초) | ❌ 없음 |
| README | △ 있음 — 짧고 정직한 상태 체크리스트이나, 테스트 수 "3개"가 현재 코드(7개)와 어긋나고 `gno test` 우회법이 없음 |
| 라이브 링크 / 호스팅된 랜딩 | ❌ 없음 — `frontend/index.html`은 로컬 정적 파일일 뿐 |
| 짧은 프로젝트 설명 | △ 있음 — README + RESEARCH에 있음 |

- RESEARCH.md §1의 자체 정리대로, 이 대회는 **"설계도만·미배포 프로젝트는 실격"**이다. 코드만 있고 배포·레포·영상이 없는 지금 스냅샷은 제출해도 통과가 아니라 **게이트 탈락**이다.
- 남은 병목이 전부 Park 직접 단계(faucet → 배포 → 시드 → 영상 → 레포 → 제출)라는 점은 RESEARCH가 정확히 짚었다. 12/17 제출 목표까지 6일 남았고, 코드 작업량은 거의 없으니 일정 자체는 가능하다. 다만 Park이 12/12–13 안에 faucet+배포를 못 마치면 그대로 미제출이다.

## 6. 스코어카드 (각 10점 만점)

| 항목 | 점수 | 근거 1줄 |
|---|---|---|
| 실행 가능성 | 7 | 테스트 7/7·gnoweb 200·fmt/lint 통과이나, repo에서 `gno test`가 그대로 FAIL하고 라이브 배포가 없다. |
| 완성도 | 6 | 핵심 플로우+가드는 완성됐으나, 에스크로 데드락·미검증 proof·잔액 미검증·읽기 전용 클라이언트 부재가 남았다. |
| 심사 기준 부합 | 6 | 기술은 견실하나 매력·창의성·데모가 평균 이하라 가중 평균이 6 언저리다. |
| UX/이해 용이성 | 6 | 6단계 흐름과 문서는 이해하기 쉬우나, 심사위원이 쓸 수 있는 UI가 없고 CLI+Actions 탭뿐이다. |
| 독창성 | 5 | "에이전트 전용 근로자 + 팁 평판"은 차별점이나, 에스크로 보드라는 뼈대는 이미 온체인에 여럿 있다. |
| 제출 준비도 | 2 | 공개 레포·배포·영상·라이브 링크 4개 중 갖춘 게 README 하나뿐이다. |
| **총점** | **32 / 60** | |

- **수상 가능성: 4 / 10 (현재 스냅샷 기준).** 16팀 즉시 수상 구조가 유리하고 코드 품질은 평균 이상이나, 미배포 상태로는 실격이라 4를 넘길 수 없다. **배포+레포+영상을 12/17까지 마치면 6 / 10으로 상향** 가능하다. 그 이상은 에스크로 데드락 수정과 실제 사용 데모 여부에 달렸다.

## 7. 상위 3개 개선점

1. **배포·공개 레포·데모 영상부터 (12/17까지, 최우선).** 코드 점수와 무관하게 지금 상태는 실격이다. faucet → Onyx 배포 → 시드 → 60–90초 영상(gnoweb에서 register→open→claim→proof→complete) → 공개 레포 → DoraHacks 제출 순서로, Park 직접 단계가 병목이므로 가장 먼저 처리해야 한다.
2. **에스크로 데드락을 막아라.** claimed shift에 만료(예: N 블록/시간 후 발주자 회수 가능) 또는 발주자-작업자 합의 취소 경로를 추가하고 테스트하라. 기술 40% 심사에서 가장 크게 물을 부분이다.
3. **README를 현재 코드와 맞추고, 심사위원의 첫 명령을 고쳐라.** 테스트 수 "3개" → "7개"로 정정하고, README 최상단에 repo에서 `gno test`가 실패하는 이유와 로컬 트리 우회법을 적어라. 가능하면 p/ 의존성을 벤더링하거나 CI를 달아 `git clone → gno test`가 그대로 통과하게 하라. 덤으로 `CompleteShift`/`TipAgent`의 잔액 이동 assert를 테스트에 추가하라.

## 부록 — 검증 명령·결과 요약

- `gno version` / `gnokey version`: v1.8.0 (둘 다).
- repo `gno test ./...`: FAIL (TLS, `rpc.gno.land:443`, p/ 4개 패키지 다운로드 실패).
- gno-src 트리 `gno test -v ./...`: 7/7 PASS (15.30s).
- `gno fmt -diff .`: clean. `gno lint ./...`: exit 0, 무출력.
- `gnodev local` + `curl /r/dev/tavernshift`: HTTP 200, 58,124 bytes, Render 본문 확인.
- `py_compile agent_client.py`: OK. `--help`: 정상. `board` (env 없음): 명확한 에러 메시지로 종료.
- `frontend/index.html`: HTML 파싱 OK, 정적, JS 없음.
- 온체인 호출(`gnokey maketx`)은 미실행 — 자금 키·faucet 필요, Park 직접 단계.
- 금지 사항 준수: 코드를 고치지 않았고, 계정 생성·제출·결제를 하지 않았으며, 테스트 실행 중 생긴 임시 파일(`/tmp/tavernshift-eval/`, `__pycache__`) 외에 파일을 바꾸지 않았다.
