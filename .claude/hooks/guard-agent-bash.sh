#!/usr/bin/env bash
# PreToolUse(Bash) 가드. 서브에이전트(tester, implementer, reviewer) frontmatter 의 hooks 에서 호출한다.
# 커밋·푸시는 관리자만 한다. 범위 검사(check-scope.sh)를 거치지 않은 커밋이 생기지 않게 막는다.
cmd=$(jq -r '.tool_input.command // empty')

deny() {
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

# 따옴표 인자를 토큰 하나(Q)로 바꿔 `git -C "my dir" commit` 같은 공백 포함 인자를 처리한다.
s=$(sed -E "s/\"[^\"]*\"/Q/g; s/'[^']*'/Q/g" <<<"$cmd")

# git [전역 옵션...] <commit|push|merge|rebase|reset|tag>. 앞뒤 경계에 ; & | ( ) ` / 따옴표 포함 (`git commit;`, `/usr/bin/git commit`).
# 원문과 치환본을 둘 다 검사한다. 원문은 `bash -c "git commit"` 처럼 따옴표 안의 명령을 잡는다.
re='(^|[;&|(`[:space:]/"'"'"'])git([[:space:]]+(-[Cc][[:space:]]+[^[:space:];&|)]+|--?[A-Za-z-]+(=[^[:space:];&|)]+)?))*[[:space:]]+(commit|push|merge|rebase|reset|tag)([[:space:];&|)`"'"'"']|$)'
if grep -qE "$re" <<<"$cmd" || grep -qE "$re" <<<"$s"; then
  deny "서브에이전트는 커밋·푸시 등 git 기록을 바꾸지 않는다. 변경은 작업 트리에 두고 관리자에게 보고할 것."
fi
exit 0
