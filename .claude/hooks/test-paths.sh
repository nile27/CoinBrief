#!/usr/bin/env bash
# 테스트 경로 정의. guard-paths.sh 와 check-scope.sh 가 함께 쓴다.
# 테스트 위치가 바뀌면 여기 한 곳만 고친다.
is_test_path() {
  case "$1" in
    api/src/__tests__/*|e2e/*|server/test/*) return 0 ;;
    playwright.config.ts|api/vitest.config.ts|api/vitest.emu.config.ts) return 0 ;;
    *) return 1 ;;
  esac
}
