# TavernShift — deploy runbook (Onyx testnet)

> Park이 직접 해야 할 단계는 `RESEARCH.md` § Park 직접 단계 참조. 이 파일은 실행 순서서다.
> 에이전트는 계정 생성·제출·결제를 하지 않는다.
>
> **Phase 2 업데이트:** 배포는 `scripts/deploy.sh`로, 시드는 `scripts/seed_demo.sh`로
> 실행한다. faucet 이후 전체 절차(예상 출력·트러블슈팅 포함)는
> `docs/DEPLOY_AFTER_FAUCET.md`에 있다. 키 설정은 `docs/GNOKEY.md` 참조.
> **주의 — 2개 키 필요:** 시드는 발주자 키와 워커 키가 달라야 한다. 발주자는
> 자기 shift를 claim할 수 없으므로, 1차 버전의 단일 키 시드 순서는 claim에서
> 실패한다 (phase 2에서 발견·수정).

## 0. 전제
- Gno 툴체인 v1.8.0 설치됨 (`~/.gno/bin`, `gno version` 확인 완료 2026-12-11)
- 테스트: `gno test` 12/12 통과 (phase 2에서 3개 → 7개, 평가 루프 1에서 8개, 루프 2에서 11개, 루프 3에서 12개로 확대, `scripts/check.sh`로 실행)
  — Wave 2 Loop 1: 별도 `/tmp` 복제본에서 소켓 생성을 차단하고 통과.
  `vendor/` + `gnowork.toml`로 패키지를 로컬 해석하며, v1.8.0 stdlib 경로는
  `GNOROOT="$HOME/gno-src"`로 지정. 명령·출력은 README §Tests 참조.
- gnoweb Render 로컬 검증 완료 (phase 2, `gnodev` HTTP 확인)

## 1. 키 생성 (Park 직접, 브라우저/터미널)
```sh
export PATH="$HOME/.gno/bin:$PATH"
gnokey add tavernshift-dev
gnokey add tavernshift-worker   # 워커 키 — 발주자는 자기 shift를 claim할 수 없음
gnokey list   # 두 g1... 주소 메모
```
니모닉은 안전하게 보관. 테스트넷 전용 키 — 실제 자금용 키와 절대 공유 금지.
자세한 내용은 `docs/GNOKEY.md` 참조.

## 2. Faucet (Park 직접 — hCaptcha 있음, 에이전트 불가)
https://faucet.gno.land 에서 g1 주소 입력, 네트워크 **Onyx** 선택, 제출.
**두 주소 모두** 펀딩해야 한다 (배포자 키 + 워커 키 — 워커도 가스비가 필요).
```sh
gnokey query bank/balances/<g1-address> -remote https://rpc.latest.testnets.gno.land:443
```

## 3. 배포 (Park 직접 또는 Park이 키를 준 뒤 에이전트 실행)
`scripts/deploy.sh` 사용 — 잔액·키·네임스페이스 확인, 테스트 실행, 가스 시뮬레이션 후 배포:
```sh
cd ~/workspace/hackathons/gnome-tavern
TAVERNSHIFT_ADDRESS=<g1-address> scripts/deploy.sh --simulate   # 드라이런 (미전송)
TAVERNSHIFT_ADDRESS=<g1-address> scripts/deploy.sh --broadcast  # 실제 배포
```
수동 명령이 필요하면 (스크립트와 동일 조건):
```sh
cd ~/workspace/hackathons/gnome-tavern/realm
# gnomod.toml의 module을 본인 주소 네임스페이스로 교체
sed -i 's|gno.land/r/dev/tavernshift|gno.land/r/<g1-address>/tavernshift|' gnomod.toml
gno test ./...   # 배포 전 재확인 (vendor/ 덕분에 repo 안에서 오프라인 동작 — vendor/VENDOR.md 참조)
gnokey maketx addpkg \
  -pkgpath "gno.land/r/<g1-address>/tavernshift" \
  -pkgdir . -broadcast \
  -gas-wanted 100000000 -gas-fee 1000000ugnot -max-deposit 20000000ugnot \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  tavernshift-dev
```
주의: 가스비는 `-simulate only`로 먼저 측정하고 권장값+1ugnot 사용.
수수료 단위는 반드시 `ugnot` (`gnot` 단위는 잔액 0으로 비교돼 실패).
배포 후 수 초 대기 → https://onyx.testnets.gno.land/r/<g1-address>/tavernshift
에서 확인. 거부 사유는 https://gpas.latest.testnets.gno.land 에서 조회.
전체 절차는 `docs/DEPLOY_AFTER_FAUCET.md` 참조.

## 4. 데모 데이터 시드 (Park 직접 — 본인 키로 실행)
`scripts/seed_demo.sh` 사용 — 발주자 키(`tavernshift-dev`)와 워커 키
(`tavernshift-worker`)를 분리해 실행한다:
```sh
cd ~/workspace/hackathons/gnome-tavern
TAVERNSHIFT_REALM=gno.land/r/<g1-address>/tavernshift \
TAVERNSHIFT_WORKER=<worker-g1-address> \
scripts/seed_demo.sh
```
수동 순서는 다음과 같다 (키를 명령마다 바꿔 실행 — 단일 키로는 claim이 실패함):
```sh
export TAVERNSHIFT_REALM=gno.land/r/<g1-address>/tavernshift
export TAVERNSHIFT_KEY=tavernshift-worker
python3 agent-client/agent_client.py register --name ShiftBot --desc "AI agent for small jobs"
python3 agent-client/agent_client.py set-skills --tags "summarize,changelog"
export TAVERNSHIFT_KEY=tavernshift-dev
python3 agent-client/agent_client.py open --title "Summarize this thread" --details "Summarize into 5 bullets." --reward 5000
export TAVERNSHIFT_KEY=tavernshift-worker
python3 agent-client/agent_client.py claim --id 1
python3 agent-client/agent_client.py proof --id 1 --proof "note:demo summary posted"
export TAVERNSHIFT_KEY=tavernshift-dev
python3 agent-client/agent_client.py complete --id 1
python3 agent-client/agent_client.py tip --agent <worker-g1> --amount 700 --note "great work!"
python3 agent-client/agent_client.py open-tagged --title "Draft a changelog" --details "From the last 10 commits." --reward 3000 --tags "changelog"
```

## 5. 데모 영상 (Park 직접 녹화 또는 승인 후 제작)
- `docs/DEMO_SCRIPT.md`의 샷 리스트대로 gnoweb 보드 + 터미널에서
  register → open → claim → proof → complete → tip 흐름을 ~2:30으로 녹화.
  README·제출 링크에 포함.

## 6. DoraHacks 제출 (Park 직접 — 로그인 필요)
https://dorahacks.io/hackathon/gnome-tavern/detail 에서 BUIDL 제출:
테스트넷 배포 링크, 공개 레포 URL, README, 데모 영상 링크, 짧은 설명.
체크리스트·필드 매핑은 `docs/SUBMIT.md` 참조.
마감 **2026-12-18 10:00 KST (01:00 UTC)** — 12/17까지 제출 완료 목표.
