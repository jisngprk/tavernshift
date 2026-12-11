# TavernShift (Gnome) — Wave 3 독립 검증 (VERIFY-RERUN)

- 검증자: V-H1 (Wave 2 구현 I-H1과 독립), 2026-12-11 12:xx KST
- 기준: PLAN-RERUN.md §5, Wave 2 주장(PHASE2.md Wave 2 Loop 1–3 + evidence/wave2-loop*)
- 방법: 직접 exec 실행·파일 읽기·grep. 수정 없음.

## 판정: PASS

## 재실행 결과

- `bash scripts/check.sh` (fmt + lint + gno test + agent-client 문법): **ALL CHECKS PASSED**,
  exit 0. 주의: `sh scripts/check.sh`는 dash라 `set -o pipefail`에서 실패하므로 bash로 실행해야 함.
- `gno test -v .` (GNOROOT=$HOME/gno-src, PATH에 $HOME/.gno/bin 추가): **12/12 PASS**
  (TestFullShiftFlow, TestCancelRefundsPoster, TestTipAndGuards, TestUnclaimAndReclaim,
  TestClaimExpiry, TestProofGuards, TestRegistrationGuards, TestRenderAndStats,
  TestProofFormat, TestDisputeAndAutoComplete, TestSuggestWorker, TestSkillTags).
  GNOROOT 미설정 시 vendor 패키지 setup failed가 나므로, 문서의 GNOROOT 지침이 필수 전제임.
- Fresh-clone 오프라인 재실행(본 검증): `/tmp/gs-verify`에 clone 후 socket 차단 가드
  (`evidence/wave2-loop1/offline.py`) 하에 `gno test ./realm/...` → **ok ./realm, 23.49s**.
  Wave 2 기록(fresh-offline.log, `gno test ./...` PASS 22.18s)과 일치.
- 에스크로 만료 경계: `realm/tavernshift_test.gno:250-271` — 만료 1ns 전·정각 거부
  ("shift claim has not expired"), 만료 1ns 후 ReclaimShift로 발주자 +6000ugnot 환불,
  상태 "expired" 확인. 테스트 코드에 명시됨.
- 수량: `evidence/wave2-loop3/audit.txt` — 16 board functions, 14 writes, 20 exports 확인.
  `evidence/wave2-loop3/gnodev.txt:6` — Actions exports 19개 전수 열거,
  SuggestWorker 카드 없음 명시 (20 exports − 1 = 19 카드, 일치).
  `evidence/wave2-loop3/verify-fixture.txt:52` — "46 passed, 0 failed" 확인.
- GNOROOT stdlib 경로 수정: `scripts/check.sh`가 `$HOME/gno-src`를 GNOROOT로 사용하고
  명시적 GNOROOT을 존중함. PHASE2.md:513-514에 기록과 일치.
- 클라이언트 status 파싱 수정: 커밋 0a0c0d0 diff 확인 — `agent-client/agent_client.py`가
  보드 전체를 파싱해 `agents=/shifts=/open=/claimed=/done=`을 출력하고, 카운트 없으면 exit 1.
- Actions 탭 실행 불가 한계: `docs/DEMO_SCRIPT.md:49` — "Actions alone cannot create, claim
  and complete a shift" 정직 기재 확인. PHASE2 Loop 3에도 동일 한계 명시.
- 로컬 커밋: `0a0c0d0` + `7c90171` 존재 확인 (`git log`). 작업 트리 clean
  (PLAN-RERUN.md untracked 제외). 푸시 없음.
- PHASE2.md append-only: Wave 2 Loop 1–3 섹션이 말미에 추가된 형태, PLAN-RERUN.md 미변경.

## 남은 결함

- 없음(검증 범위 내). 단, 주의 2건:
  1. `gno test`는 GNOROOT 없이 실행하면 vendor setup failed로 실패함. README 빠른 시작에
     GNOROOT 전제가 명시돼 있는지 Park 제출 전 최종 확인 권장 (check.sh는 자동 설정함).
  2. `sh scripts/check.sh`는 dash에서 실패함. 문서가 `bash`를 명시하지 않으면 심사위원이
     `sh`로 실행해 실패할 수 있음 — README의 check.sh 호출 명령어 표기 확인 권장.

## 남은 Park 단계

1. faucet hCaptcha (최대 병목): https://faucet.gno.land, Onyx, gnokey 주소 2개 자금 수령.
2. gnokey 2개 + 배포 + `scripts/verify_live.sh` + 실호출 체크리스트.
3. 시드·보드 URL 확인 (`scripts/seed_demo.sh`).
4. GitHub 빈 공개 repo `jisngprk/tavernshift` 생성 + PAT 제공.
5. 데모 영상 + 제출 (마감 2026-12-18 10:00 KST).
