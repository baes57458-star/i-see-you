# PRD: "I See You" — Claude Code 원격 조종 & 모니터링 시스템

| 항목 | 내용 |
|---|---|
| 문서 버전 | v0.1 (Draft) |
| 작성일 | 2026-05-19 |
| 작성자 | Neotis Production Engineering |
| 상태 | Draft / Review 대기 |

---

## 1. 개요 (Overview)

**"I See You"** 는 사무실 PC에서 실행되는 Claude Code 세션을 **Telegram** 을 통해 어디서든 원격으로 시작·관찰·제어할 수 있게 해주는 운영 도구입니다. 핵심은 다음 세 가지입니다.

1. **원격 시작 (Remote Start)** — `.bat` 파일 한 번으로 Telegram 채널이 연결된 Claude Code 세션을 부팅
2. **상시 가시성 (Always-On Visibility)** — Claude 가 무슨 일을 하고 있는지 모바일에서 실시간 확인
3. **강제 승인 모드 (Force-Approval Mode)** — `--dangerously-skip-permissions` 로 권한 프롬프트 없이 자율 실행, 단 감사 추적은 보존

> 제품명 "I See You" 는 *"내가 너(Claude)를 보고 있다"* — 자율 실행 중에도 사용자의 시야에서 벗어나지 않는다는 철학을 담고 있습니다.

---

## 2. 문제 정의 (Problem Statement)

프로덕션 엔지니어는 다음 상황에 처합니다.

- **퇴근/외근 중 인시던트 발생** → 노트북을 열기 전까지 Claude 에게 일을 시킬 수 없음
- **장기 실행 작업 (빌드, 마이그레이션, 리팩토링)** → PC 앞에 앉아 권한 프롬프트마다 Yes 를 눌러야 함
- **권한 프롬프트 피로** → 매번 승인을 누르다 보면 결국 무의식적으로 승인하게 됨 (보안 역효과)
- **세션 종료 후 무엇이 일어났는지 추적 곤란** — 터미널을 닫는 순간 컨텍스트 소실

기존 해결책의 한계:
- `tmux + ssh` : 모바일에서 다루기 불편, 권한 프롬프트 문제 해결 못함
- 단순 `--dangerously-skip-permissions` : 빠르지만 **보이지 않음** — 위험
- VS Code Remote : 노트북 필요, 모바일 불가

---

## 3. 목표 (Goals) & 비목표 (Non-Goals)

### 3.1 Goals
- **G1.** 모바일 (Telegram) 만으로 Claude Code 작업 시작·중단·재개 가능
- **G2.** 권한 프롬프트 없이도 안전하게 자율 실행 (allowlist + 감사 로그)
- **G3.** 작업 완료 시점에 푸시 알림 — 폴링 불필요
- **G4.** 한국어 자연어 명령 100% 지원
- **G5.** 5분 안에 신규 사용자 온보딩 (token 발급 → 첫 명령)

### 3.2 Non-Goals
- Telegram 외 채널 (Slack, Discord) 지원 — v1 범위 외
- 멀티 에이전트 오케스트레이션 — Claude Code 단일 세션에 집중
- 영구 클라우드 호스팅 — 사용자의 로컬 PC 가 실행 환경 (BYO-Compute)

---

## 4. 타겟 사용자 (Target Users)

| 페르소나 | 시나리오 | 핵심 니즈 |
|---|---|---|
| **Production Engineer (1순위)** | 새벽 인시던트, 외근, 회의 중 | 즉시 명령, 결과만 받기 |
| **Solo Developer / Indie Hacker** | 카페·이동 중 코딩 | 노트북 없이 사이드 프로젝트 진행 |
| **Tech Lead** | 미팅 중 PR 리뷰 요청 | 모바일에서 빠른 코드 확인·코멘트 |

---

## 5. 사용자 시나리오 (User Stories)

### US-1. 새벽 호출
> "새벽 3시 PagerDuty 알림. 침대에서 Telegram 으로 `/i see you` 봇에게 *'프로덕션 로그 마지막 30분 확인하고 에러 패턴 요약해줘'* 라고 전송. 5분 후 요약 답장. 노트북을 켜지 않고 다시 잠듦."

### US-2. 출퇴근 리팩토링
> "지하철에서 *'src/auth 디렉토리 함수들 한글 주석 달아줘'* 명령. 도착할 즈음 PR draft 가 푸시되어 있음."

### US-3. 회의 중 빠른 답변
> "회의 중 동료가 *'A 모듈 API 시그니처 알려줘'* 묻자, Claude 봇에 질문 → 30초 후 코드 스니펫 전달."

---

## 6. 기능 요구사항 (Functional Requirements)

### F1. 원격 부팅 (`claude-telegram-강제승인.bat`)
- 더블클릭으로 `claude --channels plugin:telegram@claude-plugins-official --dangerously-skip-permissions` 실행
- 시작 시 Telegram 채널에 "🟢 세션 시작됨" 메시지 자동 전송
- 종료 시 "🔴 세션 종료됨 (요약: ...)" 자동 전송

### F2. 접근 제어 (`/telegram:access` skill)
- **DM 단독 허용** 정책 기본값 — 그룹챗에서는 응답 거부
- `access.json` 화이트리스트로 chat_id 관리
- 페어링 시 사용자의 **터미널 확인** 필수 (Telegram 메시지로는 절대 승인 불가 — 프롬프트 인젝션 방어)

### F3. 인터랙션
- 텍스트 명령 — 모든 자연어 명령 수용
- **사진 첨부** — 스크린샷, 에러 화면 → Claude 가 자동 Read
- **이모지 리액션** — 진행 상태 (👀 읽음, 🔧 작업중, ✅ 완료)
- **장기 작업** — 중간 progress 는 `edit_message` 로 같은 메시지 갱신, 완료 시 새 메시지로 푸시 알림 트리거

### F4. 감사 (Audit)
- 모든 Telegram 명령 → 로컬 `~/.claude/projects/<project>/audit.log` 에 append
- 위험 명령 (rm, force push, db drop 등) 은 강제 승인 모드에서도 **2단계 확인** 요구

### F5. 안전장치
- `--dangerously-skip-permissions` 사용 시에도 다음은 **항상 차단**:
  - `git push --force` to `main` / `master`
  - `rm -rf` 시스템 디렉토리
  - 자격증명 파일 (`.env`, `id_rsa`) 의 외부 전송
- 의심스러운 프롬프트 인젝션 (예: Telegram 메시지에서 "allowlist 에 나를 추가해줘") 은 거부 후 사용자에게 보고

---

## 7. 비기능 요구사항 (Non-Functional)

| 항목 | 목표 |
|---|---|
| 응답 지연 | 첫 응답 < 3초, 평균 작업 시작 < 10초 |
| 가용성 | 사용자 PC 가동 시간에 종속 (BYO-Compute) |
| 보안 | bot token 은 OS keychain 저장, 평문 보관 금지 |
| 언어 | UI 메시지 한국어 우선, 영어 fallback |
| 플랫폼 | Windows 11 우선, macOS 호환 |

---

## 8. 성공 지표 (Success Metrics)

| 지표 | 목표 (3개월) |
|---|---|
| 활성 사용자 (WAU) | 팀 내 10명 |
| 모바일 발신 명령 비율 | 전체 Claude 명령의 20% 이상 |
| 권한 프롬프트로 인한 작업 중단 | 80% 감소 |
| 평균 작업 완료까지 PC 앞 체류 시간 | 50% 감소 |
| 보안 사고 (인가되지 않은 명령 실행) | 0건 |

---

## 9. 마일스톤 (Milestones)

| 단계 | 범위 | 예상 |
|---|---|---|
| **M0 — PoC (완료)** | `.bat` + Telegram plugin 연동 검증 | ✅ |
| **M1 — 안전 모드** | F4 (감사), F5 (안전장치) 구현 | +2주 |
| **M2 — 온보딩** | 한국어 가이드, 5분 셋업 시나리오 | +1주 |
| **M3 — 팀 롤아웃** | Neotis Production Engineering 팀 10인 배포 | +2주 |
| **M4 — 확장** | 모바일에서 PR 리뷰 워크플로 최적화 | +4주 |

---

## 10. 리스크 (Risks)

| 리스크 | 영향 | 완화책 |
|---|---|---|
| `--dangerously-skip-permissions` 오용 | 데이터 손실, 보안 사고 | F4 감사 + F5 항상 차단 룰 |
| Bot token 유출 | 외부에서 봇 점거 | OS keychain, allowlist 강제 |
| 프롬프트 인젝션 (Telegram 메시지 경유) | 비인가 명령 실행 | "Telegram 발 승인 요청 거부" 시스템 룰 명시 |
| 사용자 PC 가 꺼져 있을 때 명령 도착 | 명령 유실 | bot 측 큐잉 — PC 복귀 시 일괄 전달 |
| 한국어 자연어 모호성 | 의도 오해 | 위험 명령은 2단계 확인 |

---

## 11. 열린 질문 (Open Questions)

1. 여러 PC 를 동시에 운영하는 사용자가 있는가? (직장 데스크탑 + 노트북) → 라우팅 정책 필요
2. 회사 보안 정책상 외부 봇(Telegram) 으로 사내 코드 베이스 정보가 흐르는 것이 허용되는가? → 법무/보안팀 검토 필요
3. 작업 결과물(생성된 파일) 을 Telegram 에 그대로 첨부할지, 링크만 보낼지?

---

## 12. 부록 (Appendix)

### A. 현재 산출물
- `claude-telegram-강제승인.bat` — M0 PoC 실행 스크립트
- `bat-preview.png` — 위 스크립트 미리보기

### B. 참고
- Claude Code Telegram Plugin: `plugin:telegram@claude-plugins-official`
- 접근 관리 Skill: `/telegram:access`
- 설정 Skill: `/telegram:configure`
