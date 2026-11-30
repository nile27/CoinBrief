#!/usr/bin/env bash
# PreToolUse(Bash) 가드: 프로젝트 규칙을 문서가 아니라 실행 단계에서 강제한다.
#  1) 배포된 AWS 중계서버(duckdns 도메인)로 요청 금지 → 로컬 :4000 중계서버를 쓴다
#  2) .env 파일 내용 출력 금지 (.env.example 은 허용, --env-file 로 경로만 넘기는 건 허용)
cmd=$(jq -r '.tool_input.command // empty')

deny() {
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

# URL 형태일 때만 막는다 (문서·커밋 메시지에 도메인 이름이 나오는 건 허용)
if grep -qiE '(https?|wss?)://[^[:space:]"'"'"']*duckdns\.org' <<<"$cmd"; then
  deny "배포된 중계서버는 테스트에 쓰지 않는다. 로컬 중계서버(server/, :4000)를 사용할 것. (CLAUDE.md 참고)"
fi

if grep -qE '(^|[;&|[:space:]])(cat|less|more|head|tail|bat|grep|rg|sed|awk|nl|strings|xxd|od|cp|base64)[[:space:]][^;&|]*\.env(\.[A-Za-z]+)*([[:space:]]|$)' <<<"$cmd" \
  && ! grep -qE '\.env\.example' <<<"$cmd"; then
  deny ".env 파일 값은 읽거나 출력하지 않는다. 변수 이름이 필요하면 사용자에게 물을 것."
fi

exit 0
