#!/usr/bin/env bash
# Checks that a packaged game starts, saves, loads and shows its name and
# version (scripts/ui/smoke_test.gd): a New Game that saves, then a second
# start that loads it. Uses its own save file, never a real one.
#
#   tools/build/smoke.sh path/to/the/game
set -u
game="$1"
failed=0
for mode in new load; do
	log="$(mktemp -d)/smoke_$mode.log"
	arg="$log"
	command -v cygpath > /dev/null && arg="$(cygpath -w "$log")"
	"$game" --headless --log-file "$arg" -- --smoke-test=$mode > /dev/null 2>&1
	code=$?
	grep -E "^(PASS|FAIL|SMOKE)|SCRIPT ERROR|Parse Error" "$log"
	if [ $code -ne 0 ] || ! grep -q "SMOKE $mode: 0 failure" "$log" || grep -q "SCRIPT ERROR" "$log"; then
		echo "smoke test '$mode' failed (exit $code); the log ends:"
		tail -30 "$log"
		failed=1
		break
	fi
done
exit $failed
