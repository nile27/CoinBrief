#!/usr/bin/env bash
# PreToolUse(Edit|Write|NotebookEdit) 경로 가드. 서브에이전트 frontmatter 의 hooks 에서 호출한다.
# 사용법: guard-paths.sh <tester|implementer>
#   tester      : 테스트 경로만 수정할 수 있다
#   implementer : 테스트 경로, package.json, lock 파일은 수정할 수 없다
#   공통        : .claude/, .github/, .env* 는 수정할 수 없다 (가드·CI 를 스스로 풀지 못하게)
# 저장소 루트는 CLAUDE_PROJECT_DIR 대신 대상 파일 위치에서 git 으로 구한다 (worktree 에서도 동작).
# 한계: Bash 로 파일을 쓰는 경우(sed -i, echo >)는 막지 못한다. 커밋 전 check-scope.sh 로 다시 확인한다.
source "$(dirname "$0")/test-paths.sh"

role="$1"
path=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')
[ -z "$path" ] && exit 0

deny() {
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

case "$path" in
  *..*) deny "경로에 .. 를 쓰지 않는다: $path" ;;
esac

# 새 파일이면 아직 없으므로, 존재하는 가장 가까운 상위 폴더에서 저장소 루트를 찾는다
dir=$(dirname "$path")
while [ ! -d "$dir" ] && [ "$dir" != "/" ] && [ "$dir" != "." ]; do dir=$(dirname "$dir"); done
root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || deny "저장소 밖 파일은 수정하지 않는다: $path"

# 심볼릭 링크(/tmp → /private/tmp 등)를 풀어 같은 기준으로 비교한다
real_dir=$(cd "$dir" && pwd -P)
rest="${path#"$dir"}"
abs="$real_dir$rest"
root=$(cd "$root" && pwd -P)
rel="${abs#"$root"/}"
[ "$rel" = "$abs" ] && deny "저장소 밖 파일은 수정하지 않는다: $path"

name=$(basename "$rel")
if [[ "$name" == .env || "$name" == .env.* ]] && [[ "$name" != .env.example ]]; then
  deny ".env 파일은 수정하지 않는다."
fi
case "$rel" in
  .claude/*|.github/*) deny "에이전트 설정·훅·CI 는 관리자만 수정한다: $rel. 필요하면 보고할 것." ;;
esac

case "$role" in
  tester)
    is_test_path "$rel" || deny "tester 는 테스트 경로만 수정한다: $rel. 구현 쪽 문제는 보고서에 적을 것."
    ;;
  implementer)
    is_test_path "$rel" && deny "implementer 는 테스트를 수정하지 않는다: $rel. 테스트가 틀렸다고 보면 관리자에게 보고할 것."
    case "$name" in
      package.json|package-lock.json) deny "의존성·스크립트 변경은 관리자 승인이 필요하다: $rel. 필요한 이유를 보고할 것." ;;
    esac
    ;;
  *)
    deny "알 수 없는 역할: $role"
    ;;
esac
exit 0
