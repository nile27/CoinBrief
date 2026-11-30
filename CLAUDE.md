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
- **dev 서버가 켜진 상태에서 같은 폴더에서 `vite build` 하지 않는다.**
- **커밋하지 않는 로컬 문서:** `devlog/`, `docs/`, `portfolio/` (`.git/info/exclude`).
- 확인하지 못한 것은 "확인 못함", 추측은 "(추정)" 이라고 적는다.

`.claude/settings.json` 의 훅과 deny 규칙이 위 규칙 일부(비밀값, 배포 중계서버, force push, PR 머지)를 실행 단계에서 막는다.

## 작업 방식

- **역할 분담:** 메인 세션(Opus)은 요구사항 정리, 설계 판단, 리뷰, 검증을 맡는다. 코드 작성은 Sonnet 서브에이전트에게 맡기고, 결과는 메인 세션이 직접 실행해 확인한다.
- **버그 수정 순서:** ① 재현 테스트 커밋(실패 확인) → ② 수정 커밋(통과 확인) → ③ PR 본문에 수정 전후 수치. 예: PR #39, #40, #42.
- **변경은 작게:** 문제를 완전히 푸는 가장 작은 변경을 고른다 (`.claude/skills/ponytail`).
- **방어는 계층별로:** 프론트 방어(버튼 잠금 등)는 UX 용이고, 정합성은 서버(트랜잭션, 일회용 토큰, 409)에서 보장한다.

## 코드 위치 메모

- 세션: Firebase 세션 쿠키(5일, httpOnly). `api/src/middlewares/session.ts`
- 동시성 처리: `api/src/services/otp.ts`(OTP 검사·가입 토큰 트랜잭션), `api/src/services/coins.ts`(코인 추가 트랜잭션)
- 중복 제출 방지 훅: `web/src/hooks/useSingleFlight.ts`
- 실시간 시세 화면: `web/src/pages/mycoin/BoxRealTime.tsx`(연결 끊김·지연 표시)
