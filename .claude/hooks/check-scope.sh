#!/usr/bin/env bash
# 커밋 전 범위 검사. 관리자가 커밋 직전에 실행한다.
# 사용법: .claude/hooks/check-scope.sh <red|green>
#   red   : 스테이징된 파일이 모두 테스트 경로여야 한다 (재현 테스트 커밋)
#   green : 스테이징된 파일에 테스트 경로가 없어야 한다 (수정 커밋)
# guard-paths.sh 가 막지 못하는 Bash 쓰기까지 여기서 잡는다.
set -uo pipefail
root=$(git rev-parse --show-toplevel)
source "$root/.claude/hooks/test-paths.sh"

mode="${1:-}"
if [[ "$mode" != red && "$mode" != green ]]; then
  echo "사용법: check-scope.sh <red|green>" >&2
  exit 2
fi

files=$(git diff --cached --name-only)
if [ -z "$files" ]; then
  echo "스테이징된 파일이 없다." >&2
  exit 1
fi

bad=0
while IFS= read -r f; do
  if is_test_path "$f"; then
    [ "$mode" = green ] && { echo "green 커밋에 테스트 파일이 있다: $f"; bad=1; }
  else
    [ "$mode" = red ] && { echo "red 커밋에 테스트 밖 파일이 있다: $f"; bad=1; }
  fi
done <<<"$files"

[ $bad -eq 0 ] && echo "범위 검사 통과 ($mode): $(wc -l <<<"$files" | tr -d ' ')개 파일"
exit $bad
