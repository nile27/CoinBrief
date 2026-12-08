# CoinBrief

업비트 시세를 보여 주는 코인 대시보드. 한 저장소에 앱 3개가 있다 (npm workspaces 없음, 앱마다 따로 `npm ci`).

| 폴더 | 내용 | 배포 |
|---|---|---|
| `web/` | React 18 + Vite SPA, TanStack Query, zustand, Tailwind | Vercel Services (`web`) |
| `api/` | Express 5 + TypeScript, firebase-admin. routes → controllers → services | Vercel Services (`api`, `/api/*`) |
| `server/` | socket.io 중계서버. 업비트 WebSocket → 브라우저 | AWS (Docker) |

루트에는 `vercel.json`(Services 라우팅), Playwright e2e, Firebase 에뮬레이터 설정만 있다.

## 로컬 실행과 테스트

```bash
cd api && npm run dev        # :4100 (루트 .env, .env.local 을 --env-file 로 읽음)
cd web && npm run dev        # :5173, /api 는 :4100 으로 프록시
cd server && npm start       # :4000 로컬 중계서버

cd api && npm test           # vitest 단위 테스트
npm run test:emu             # Firestore·Auth 에뮬레이터 동시성 테스트 (Java 필요)
cd server && npm test        # 중계서버 재연결 테스트 (node:test)
npm run test:e2e             # Playwright (포그라운드로 실행할 것)
```

CI(`.github/workflows/ci.yml`)의 `web`, `api`, `emulator` 잡은 main 머지 필수 체크다.

## 반드시 지킬 규칙

- **비밀값:** `.env*` 파일의 값은 읽지도 출력하지도 않는다. 변수 이름만 다룬다. 프로세스에 `--env-file` 로 경로를 넘기는 건 괜찮다.
- **배포 환경 금지:** 테스트에 배포된 AWS 중계서버나 프로덕션을 쓰지 않는다. 로컬 api :4100 / web :5173 / 중계서버 :4000 을 쓴다.
- **테스트 계정은 읽기 전용:** 코인 추가·삭제, 비밀번호 변경, 회원가입, OTP 메일 발송, 회원 탈퇴를 실제 계정으로 하지 않는다. 쓰기 동작은 에뮬레이터나 Playwright `page.route` 로 검증한다.
- **랜딩(`/`)은 WebSocket 을 열지 않는다.** 로그인 전 화면은 캐시된 REST(`/api/upbit/popular`)만 쓴다.
- **의존성 추가는 먼저 묻는다.**
- **git:** main 에 직접 커밋하지 않는다(브랜치 보호). PR 은 main 을 대상으로 하고, 다른 PR 위에 쌓지 않는다. 머지는 사람이 한다.
- **PR 본문·커밋 메시지:** 개조식, 명사형 종결(~추가, ~확인, ~차단). 문장형(~합니다, ~한다) 금지. 표와 항목 위주로 쓰고 설명 문장은 최소화.
- **dev 서버가 켜진 상태에서 같은 폴더에서 `vite build` 하지 않는다.**
- **커밋하지 않는 로컬 문서:** `devlog/`, `docs/`, `portfolio/` (`.git/info/exclude`).
- 확인하지 못한 것은 "확인 못함", 추측은 "(추정)" 이라고 적는다.

`.claude/settings.json` 의 훅과 deny 규칙이 위 규칙 일부(비밀값, 배포 중계서버, force push, PR 머지)를 실행 단계에서 막는다.

## 작업 방식

- **버그 수정 순서:** ① 재현 테스트 커밋(실패 확인) → ② 수정 커밋(통과 확인) → ③ PR 본문에 수정 전후 수치. 예: PR #39, #40, #42.
- **변경은 작게:** 문제를 완전히 푸는 가장 작은 변경을 고른다 (`.claude/skills/ponytail`).
- **방어는 계층별로:** 프론트 방어(버튼 잠금 등)는 UX 용이고, 정합성은 서버(트랜잭션, 일회용 토큰, 409)에서 보장한다.

## 에이전트 작업 흐름

메인 세션은 관리자다. 코드와 테스트를 직접 쓰지 않고, 명세·검증·커밋·PR 만 한다.

| 역할 | 정의 | 수정 가능 범위 |
|---|---|---|
| tester | `.claude/agents/tester.md` | 테스트 경로만 (`.claude/hooks/test-paths.sh`) |
| implementer | `.claude/agents/implementer.md` | 테스트 경로 밖. 테스트·`package.json`·lock 파일 수정 불가 |
| reviewer | `.claude/agents/reviewer.md` | 읽기 전용 |

`.claude/hooks/guard-paths.sh` 가 Edit/Write 단계에서 경로를 막는다 (`.claude/`, `.github/`, `.env*` 는 두 역할 모두 불가). `.claude/hooks/guard-agent-bash.sh` 가 서브에이전트의 `git commit`·`git push` 를 막는다. Bash 로 파일을 쓰는 것은 훅이 못 막으므로 커밋 전 `check-scope.sh` 가 다시 잡는다.

### 순서
1. **명세:** `.claude/templates/task-spec.md` 로 작성한다. 빈칸이 있으면 넘기지 않는다. → **사용자 승인**
2. **방법:** 관리자가 방법 2~3개와 장단점을 제시하고 사용자가 고른다. → **사용자 승인**
3. **red:** tester 가 재현 테스트를 쓰고, 명세 위반으로 실패하는지 확인한다.
   관리자가 `.claude/hooks/check-scope.sh red` 통과 후 테스트만 커밋한다.
   테스트 설정 파일(`playwright.config.ts`, `api/vitest*.config.ts` 중 `test-paths.sh` 목록) 수정이 필요하면: tester 보고 → **사용자 승인** → tester 수정 → 테스트·구현과 분리한 별도 커밋(`check-scope.sh red` 로 검사, 커밋 메시지에 승인 사실 기록).
4. **green:** implementer 가 수정한다. tester 가 재실행해 전후 수치를 보고한다.
   관리자가 `check-scope.sh green` 통과 후 수정만 커밋한다.
5. **리뷰:** reviewer 가 명세와 기준 커밋..HEAD diff 를 검토한다 (관리자가 기준 커밋을 함께 넘김). "수정 필요" 면 4 로 돌아간다.
6. **검증·PR:** 관리자가 테스트를 직접 다시 실행해 확인하고, PR 본문에 전후 수치를 적는다. 머지는 사람이 한다.
7. **기록:** `.claude/decisions.md` 에 후보, 고른 것, 고른 사람, 이유, AI 가 틀려서 고친 것을 남긴다.

### 멈추고 사용자에게 묻는 경우
- 의존성 추가, 명세 범위 밖 수정이 필요할 때 (승인 후 `package.json`·lock 변경은 관리자가 별도 커밋. green 커밋에는 섞지 않음)
- tester 나 implementer 가 "테스트가 틀렸다" 고 보고할 때
- 같은 단계가 두 번 연속 실패할 때
- 푸시·PR 생성 전

### 병렬 작업
서로 다른 파일을 건드리는 작업만 git worktree 로 나눠 동시에 돌린다. 같은 파일을 건드리면 순서대로 한다.

## 코드 위치 메모

- 세션: Firebase 세션 쿠키(5일, httpOnly). `api/src/middlewares/session.ts`
- 동시성 처리: `api/src/services/otp.ts`(OTP 검사·가입 토큰 트랜잭션), `api/src/services/coins.ts`(코인 추가 트랜잭션)
- 중복 제출 방지 훅: `web/src/hooks/useSingleFlight.ts`
- 실시간 시세 화면: `web/src/pages/mycoin/BoxRealTime.tsx`(연결 끊김·지연 표시)
