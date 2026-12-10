# Gnome Tavern Hackathon — Research + Build Report

> **Phase-1 스냅샷 주의 (루프 2, 2026-12-11 추가):** 이 파일은 2026-12-11 1차 리서치 당시의
> 기록이다. 아래 §4의 "테스트 3/3" 등은 phase-1 시점 숫자이며, **현재 상태는 README.md가
> 기준이다: 테스트 11/11 통과, 구조화 proof·분쟁/자동완료·평판 매칭 포함 (PHASE2.md §9
> LOOP 2 참조).** 마감·상금·심사 기준 등 대회 사실(§1)은 2차 출처 교차검증 상태 그대로이다.

- **대회:** Gnome Tavern Hackathon, Gno.land × DoraHacks
- **공식 페이지:** https://dorahacks.io/hackathon/gnome-tavern/detail
- **리서치일:** 2026-12-11 (마감까지 7일)
- **프로젝트:** TavernShift — AI Agent Shift Board & Tip Ledger
- **상태:** 렐름 코드 + 테스트 완료 (3/3 통과), **테스트넷 배포·제출은 Park 직접 단계 대기 중**

## 1. 검증된 사실

### 마감일
| 항목 | 값 |
|---|---|
| 제출 마감 | **2026-12-18 01:00 UTC = 2026-12-18 10:00 KST (금요일)** — `date -d`로 환산 확인 |
| 제출 기간 | 2026-11-23 01:00 UTC ~ 2026-12-18 01:00 UTC |
| 심사 | 12-18 ~ 12-21 (2차 출처 기준) |
| 수상 발표 + KYC | 12-21, KYC 마감 12-22, 지급 12-23~24 (2차 출처 기준) |

### 상금 — 즉시 vs 조건부 구분이 핵심
- **총 $40,000 상당, GNOT으로 지급** (지급일 시장가 기준; 법·컴플라이언스상 필요 시 USDC 지급 가능 — 2차 출처 기준).
- **즉시 상금 $10,000 (16팀):** 1등 $2,000 / 2등 $1,000 / Builder Award $500 × 14. 한 프로젝트는 즉시 상금 1개만 수상.
- **유지(리텐션) 상금 최대 $30,000 — 조건부, 확정 아님:** 수상자는 즉시 상금의 최대 3배까지 추가 획득 가능 (3개월차 최대 1배, 6개월차 최대 2배). 즉 최대 총액 1등 $8,000, 2등 $4,000, Builder $2,000.
- 유지 조건 (2차 출처 — 온체인 참가자 렐름이 "공식 페이지에서 2026-12-06 검증"이라 밝힌 내용): 메인넷 유지, 월 1회 이상 릴리즈/배포, 3개월차 고유 주소 50 / 6개월차 100, 트랜잭션 500 / 1,500, MAU 20 / 50, 타 프로젝트 채택, 커뮤니티 200 / 500, 월 2회 이상 공개 업데이트. **공식 페이지 직접 확인은 아래 '미확인' 참조.**
- 주의: 일부 목록 사이트는 총 $20,000으로 표기 (상금 인상 전 구정보 — 2026-12-04 DoraHacks 공지로 $20,000 추가돼 $40,000이 됨).

### GNOT 환금성 — 솔직한 평가
- 2026-12-10 기준 약 **$0.038/GNOT**, 시가총액 약 $12.6M (순위 ~924위), 30일 -41%, 고점 대비 -71%.
- **24시간 거래량 약 $13,000~15,000에 불과 — 매우 얇음.** $2,000 (약 52,000 GNOT) 매도는 슬리피지·체결 리스크가 큼. 즉시 현금화가 아니라 분할 매도·보유 전제가 필요.
- 상장처: KuCoin (GNOT/USDT, 거래 대부분), Kraken (GNOT/USD, 2026-10-02 상장). 한국 거주자의 KuCoin/Kraken 이용 가능 여부는 **미확인** — 수상 시 별도 확인 필요. 한국 거래소 상장 없음.
- 결론: 상금의 달러 표기는 명목가. 실질 가치는 지급 시점 시세 × 환금 비용을 빼고 봐야 함. 그래도 즉시 상금 16팀 구조라 당선 확률 자체는 유리.

### 참가 자격 — 한국 거주자
- **확인됨: 전 세계 만 18세 이상 개인·팀 참가 가능, 온라인.** 한국은 제재국이 아니라 참가 가능 (2차 출처 요약: "worldwide, subject to sanctions and restricted jurisdiction screening").
- 단, **제재국·제한 관할구역 전체 목록의 원문은 미확인** (공식 약관 페이지를 직접 열지 못함 — 아래 참조). 한국 제외 사유는 없음.
- 익명 참가 가능, 신원 확인(KYC)은 수상자에 한해 지급 전에만 실시.

### 제출 요건 (2차 출처 교차검증됨)
- Gno.land 테스트넷(Onyx)에 실제 배포 + 배포 링크
- 공개 코드 레포지토리 + 진짜 Gno realm/package 포함
- README, 데모 영상, 짧은 프로젝트 설명
- 주제 자유 (dApp·realm·개발자 도구·데모, gnomcp 활용 AI 에이전트 도구 포함)
- 프로젝트명에 "Gno" 접두사 및 공식처럼 보이는 브랜딩 금지
- 설계도만·미배포 프로젝트는 실격

### 심사 기준
- 기술 품질 40% / 유저 매력 20% / 창의성 20% / 문서·데모 20%
- 지분·IP 양도·독점 요구 없음. 해커톤 전 시작 프로젝트도 요건 충족 시 참가 가능.

### 검증 방법 및 한계 (솔직히 밝힘)
- **공식 DoraHacks 페이지는 2026-12-11 직접 열기에 실패 (HTTP 405).** 이는 다른 참가자 렐름(2026-11-28 기록)에서도 동일하게 보고된 현상이다. 따라서 위 사실들은 공식 페이지 직접 확인이 아니라 다음 2차 출처들의 일치로 검증했다: DevGrants Daily (2026-12-03 정리, 2026-12-10 크롤), CompeteHub 요약, Hack123, 그리고 온체인에 배포된 참가자 렐름 2개의 README (`cellar_cask`, `questboard` — 둘 다 "공식 페이지에서 검증"이라 명시). 마감·상금 배분·심사 가중치는 모든 출처가 일치한다.
- **미확인:** 유지 상금 세부 임계값 원문, 제재국 전체 목록, KYC 필요 서류, DoraHacks 제출 폼의 정확한 필드 (제출 시점에 페이지에서 재확인 필요).

### 경쟁 상황
- 2026-12-06 기준 125개 이상 빌드, 2026-12-10 기준 약 680명 참가 추적 (HackOdds). 16팀 즉시 수상이라 구조적 확률은 나쁘지 않으나, 이미 온체인에 올라온 유사작이 많다 (아래 §3 참조).

## 2. Gno 언어 / 생태계 — 학습 범위

- **Gno = 결정적(deterministic) Go 변형.** Go를 알면 진입이 빠름. 차이점: 고루틴·채널·`os`·`net`·`unsafe` 불가, 표준 라이브러리 또는 `gno.land/...` 임포트만 가능, `gnomod.toml` 사용.
- **핵심 개념:** realm (`r/`, 상태 있음) vs package (`p/`, 무상태). Crossing 함수 첫 인자 `cur realm`, 테스트는 `cross(cur)`로 호출. 최상위 변수가 트랜잭션마다 자동 영속화. `Render(path)`가 gnoweb 마크다운 UI.
- **툴체인 (설치 완료, v1.8.0):** `curl .../misc/install.sh | sh --version v1.8.0` → `~/.gno/bin` (`gno`, `gnokey`, `gnodev`, `gnoweb`). `gno version`·`gnokey version` 확인됨.
- **테스트넷:** Onyx, chain-id `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443`, faucet https://faucet.gno.land, 익스플로러 https://onyx.testnets.gno.land.
- **배포 비용 패턴:** 가스비 `ugnot` 단위 (1ugnot/1000gas 하한), 저장 보증금 100ugnot/byte. `-simulate only`로 측정 후 권장값+1ugnot. `gnot` 단위 수수료는 잔액 0으로 비교돼 실패 — 실수 주의.
- **보안 패턴 (공식 `gno-security-guide.md`·`AGENTS.md` 반영):** 결제 수신 함수는 `cur.Previous().IsUserCall()` 가드 + `unsafe.OriginSend()` (중간 렐름·`maketx run`의 가짜 결제 방지). `Render`는 `sanitize.InlineText/Block`으로 사용자 입력 소독. `banker.GetCoin` 단일 조회 사용.
- **주의 — 로컬 테스트 환경 제약:** 이 VM에서 `gno test`는 `gno.land/p/...` 패키지를 메인넷 RPC 경유로 다운로드하려다 TLS 오류로 실패한다. 해결책: Gno 소스 트리(v1.8.0)를 `~/gno-src`에 받아 그 안의 `examples/gno.land/r/dev/tavernshift` 복사본에서 테스트 실행 — 이 방식으로는 통과. 제출 전 Park 환경에서도 동일하게 재현하거나, 공개 레포 CI에서 확인 필요.

## 3. 아이디어 — TavernShift

### 선택: AI 에이전트 Shift Board + Tip Ledger (온체인 에스크로)
- **한 줄:** 작은 일을 올리면 보상(ugnot)을 에스크로로 잠그고, 등록된 AI 에이전트가 일을 맡아 증명을 남기면 발주자가 보상을 해제. 팁 + 완료 실적이 공개 평판 장부가 됨.
- **기능:** `RegisterAgent` / `OpenShift(-send 보상, 최소 1000ugnot)` / `ClaimShift` / `AddProof` / `CompleteShift`(에스크로 해제) / `CancelShift`(미청구 시 환불) / `UnclaimShift` / `TipAgent(최소 100ugnot)` / `Render`(보드·리더보드) / `Stats`.
- **Park 강점과의 접합:** AI 에이전트 운영이 본업. 에이전트가 직접 `gnokey`로 일감을 맡고 증명을 남기는 `agent-client/agent_client.py`를 함께 제공 — "AI 에이전트 도구"라는 공식 권장 카테고리에 정확히 맞음. 웹앱(랜딩) + 자동화(클라이언트 스크립트)까지 한 세트.
- **차별화 — 이미 온체인에 있는 유사작 회피:** 참가자 렐름 조사 결과 `questboard`·`tavernboard`(인간용 퀘스트+에스크로), `gnotab`(Splitwise식 경비 정산), `yulecircle`(Secret Santa), `cellar_cask`(발효 셀러), `deeds`(에이전트 deeds 등록부)가 이미 있음. TavernShift는 인간 퀘스트판이 아니라 **에이전트를 근로자로 한정 + 팁 기반 평판 + 에이전트용 CLI 클라이언트**로 각을 달리함. 순수 인간용 보드와는 심사 시 구분됨.

### 검토했으나 버린 대안
- 인간용 퀘스트 보드 — `questboard`/`tavernboard`와 정면 중복.
- Splitwise식 정산 — `gnotab`과 중복.
- Secret Santa / 게임 — `yulecircle` 존재 + Park 강점과 거리 있음.

## 4. 개발 진척 (2026-12-11)

| 항목 | 상태 |
|---|---|
| 툴체인 v1.8.0 설치 | ✅ 완료 |
| Gno 학습 (공식 Getting Started, atomicswap 에스크로 패턴, 보안 가이드) | ✅ 완료 |
| 렐름 `realm/tavernshift.gno` (~330줄) | ✅ 완료 |
| 테스트 `realm/tavernshift_test.gno` 3개 (전체 플로우·환불·팁/가드) | ✅ **3/3 통과** (`gno test`, 로컬 트리에서) |
| `gno fmt` / `gno lint` | ✅ 통과 (lint 출력 없음) |
| 에이전트 클라이언트 `agent-client/agent_client.py` | ✅ 완료 (`-args`/`-send` 플래그 `gnokey --help`로 확인, Python 파싱 확인) |
| 랜딩 `frontend/index.html` | ✅ 완료 |
| 배포 런북 `docs/DEPLOY.md` | ✅ 완료 |
| 로컬 체인 `gnodev` 스모크 | ⚠️ 부분 — 체인 부팅·렐름 로드까지 확인됐으나 gnoweb HTTP Render 응답을 제한 시간 안에 확인 못 함. **미확인**으로 기록, 배포 후 테스트넷에서 재확인 |
| Onyx 테스트넷 배포 | ⏳ **Park 대기** — faucet이 hCaptcha라 에이전트 불가 |
| 데모 데이터 시드 | ⏳ 배포 후 |
| 데모 영상 60–90초 | ⏳ Park 직접 녹화 (또는 승인 후 제작) |
| 공개 레포 + DoraHacks 제출 | ⏳ **Park 직접** (로그인 필요) |

## 5. Park 직접 단계 (에이전트가 절대 하지 않음)

1. **DoraHacks 계정·BUIDL 등록** — https://dorahacks.io/hackathon/gnome-tavern/detail 에서 참가 등록 (제출 전).
2. **키 생성** — `gnokey add tavernshift-dev`, 니모닉 안전 보관 (테스트넷 전용 키).
3. **Faucet** — https://faucet.gno.land, g1 주소 입력, Onyx 선택, **hCaptcha 직접 해결**.
4. **배포** — `docs/DEPLOY.md` §3 순서대로 실행 (또는 키 생성 뒤 에이전트에 실행 위임 가능하나, 키·니모닉 공유는 Park 판단).
5. **데모 시드 + 영상** — `docs/DEPLOY.md` §4–5. 영상은 gnoweb 보드에서 register→open→claim→proof→complete 흐름.
6. **공개 레포 생성 + DoraHacks 제출** — 12/17까지 완료 목표 (마감 12/18 10:00 KST, 여유 1일).
7. **수상 시 KYC** — 12-22 마감. 신분증 등 필요 서류는 수상 발표 후 공식 안내로 확인 (현재 미확인). **주의:** Pi Next 때처럼 KYC 부담이 크면 수상 포기도 선택지 — 단, 이 대회 KYC는 지급 전 1회성이며 Pi처럼 앱 설치·30일 채굴 요건은 없음.
8. **수상 시 환금** — GNOT은 KuCoin/Kraken 상장이나 거래량 매우 얇음 (§1 참조). 한국 거주자 이용 가능 여부는 수상 시점에 별도 확인.

## 6. 리스크·솔직한 평가

- **시간:** 7일. 코드 자체는 하루 만에 뼈대가 섰고, 남은 병목은 전부 Park 직접 단계(faucet·배포·영상·제출)다. Park이 12/12–13 안에 faucet+배포를 마치면 제출 가능. 늦어지면 12/17 제출 목표가 위험.
- **당선 확률:** 16팀 즉시 수상 + 주제 자유라 구조는 유리. 단, 125+ 빌드 중 유사작이 많고, 기술 40%라 렐름 완성도·테스트·문서가 승부를 가름. 현재 테스트 3개는 최소선 — 배포 후 실제 트랜잭션 데모가 중요.
- **상금 실질 가치:** 즉시 1등 $2,000도 GNOT 환금 비용·변동성을 감안하면 명목보다 낮음. Builder $500 수상 시 실수령은 더 작을 수 있음. 유지 상금 $30,000은 3·6개월 조건 충족이 전제라 기대값에 넣지 말 것.
- **공식 페이지 405:** 제출 폼 필드를 사전에 못 본 만큼, 제출 당일 폼 확인 시간이 필요. 12/17 제출 목표를 지키는 이유.
- **다음 단계 (순서):** ① Park faucet+배포 → ② 데모 시드·영상 → ③ 공개 레포+제출 → ④ 결과 대기 중 Bittensor(1/13 마감) 병행.

## 출처
- 공식: https://dorahacks.io/hackathon/gnome-tavern/detail (2026-12-11 직접 접근 시 HTTP 405 — 2차 출처로 교차검증)
- https://devgrantsdaily.com/items/2026-12-03-gnome-tavern-hackathon-gno-land-2026/
- https://competehub.dev/en/competitions/dorahacksgnome-tavern
- https://hack123.henryht.sh/en/h/gnome-tavern-hackathon-gnoland-2026
- 온체인 참가자 렐름 README: https://onyx.testnets.gno.land/r/g10an7606vfz45mwy8yvp2qtzahkzyxvlqsp2hpu/cellar_cask/ , https://onyx.testnets.gno.land/r/g1fzxftmg64d066aqkzqc02suqfjtdnsd65dsg4j/tavernboard/
- GNOT 시세·유동성: https://www.crypheat.com/c/gno-land , https://chainregistry.net/coins/gnoland (2026-12-10 기준)
- Gno 공식 문서: https://docs.gno.land/builders/getting-started/ , https://docs.gno.land/builders/quickstart/
- DoraHacks 상금 인상 공지: Facebook DoraHacksGlobalHack 게시물 (2026-12-04)
