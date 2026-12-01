#!/usr/bin/env bash
# Runs every test in tests/ and prints a summary. Exits non-zero if any fail.
# The headless tests always run; the climbing screen test needs a window, so
# it runs under xvfb-run when that's installed (or with a display) and is
# skipped otherwise.
#
#   tests/run_all.sh                 # uses `godot` on the PATH
#   GODOT=/path/to/godot tests/run_all.sh
#
# CI (.github/workflows/tests.yml) runs this on every pull request.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

# The import step builds .godot/ (a fresh clone has none); tests need it.
if [ ! -d .godot/imported ]; then
	"$GODOT" --headless --path . --import > /dev/null 2>&1
fi

# A test that hangs (a script that fails to compile can leave one waiting
# forever) is stopped after this many seconds, so the rest still run.
TEST_TIMEOUT="${TEST_TIMEOUT:-300}"
# transitions_test walks every exit in the park, so it grows with each new
# area (289 s with 60-odd regions); it gets twice the time. So does the
# climbing screen test: it draws on a software renderer, and on CI it took
# anywhere from 184 s to 293 s, too close to the 300 s limit.
LONG_TEST_TIMEOUT="${LONG_TEST_TIMEOUT:-600}"

failed=()
run() {
	local name="$1"
	shift
	local start=$SECONDS
	local limit="$TEST_TIMEOUT"
	if [ "$name" = "transitions_test" ] || [ "$name" = "climb_screen_test" ]; then
		limit="$LONG_TEST_TIMEOUT"
	fi
	# A script that fails to compile can leave every check passing, so a
	# SCRIPT ERROR anywhere in the log fails the test too.
	if timeout "$limit" "$@" > "/tmp/yosemite_${name}.log" 2>&1 && ! grep -q "SCRIPT ERROR" "/tmp/yosemite_${name}.log"; then
		printf 'PASS  %-16s %4ss\n' "$name" $((SECONDS - start))
	else
		printf 'FAIL  %-16s %4ss  (log: /tmp/yosemite_%s.log)\n' "$name" $((SECONDS - start)) "$name"
		if [ $((SECONDS - start)) -ge "$limit" ]; then
			echo "      timed out; the log ends:"
			tail -15 "/tmp/yosemite_${name}.log" | sed 's/^/      /'
		fi
		grep -E '^FAIL|SCRIPT ERROR|ERROR' "/tmp/yosemite_${name}.log" | head -20 | sed 's/^/      /'
		failed+=("$name")
	fi
}

for scene in tests/*_test.tscn; do
	name="$(basename "$scene" .tscn)"
	if [ "$name" = "climb_screen_test" ]; then
		continue
	fi
	run "$name" "$GODOT" --headless --path . "res://$scene"
done

if [ -n "${DISPLAY:-}" ]; then
	run climb_screen_test "$GODOT" --path . res://tests/climb_screen_test.tscn
elif command -v xvfb-run > /dev/null; then
	run climb_screen_test xvfb-run -a "$GODOT" --path . res://tests/climb_screen_test.tscn
else
	echo "SKIP  climb_screen_test (needs a window: install xvfb)"
fi

# ui_fit_test ran above headless (every screen at its worst); with a window it
# also checks the real window sizes (1280x720, 1366x768, 1920x1080, 2560x1440,
# ultrawide, Steam Deck).
if [ -n "${DISPLAY:-}" ]; then
	run ui_fit_windows "$GODOT" --path . res://tests/ui_fit_test.tscn
elif command -v xvfb-run > /dev/null; then
	run ui_fit_windows xvfb-run -a "$GODOT" --path . res://tests/ui_fit_test.tscn
fi

if [ ${#failed[@]} -gt 0 ]; then
	echo "${#failed[@]} test(s) failed: ${failed[*]}"
	exit 1
fi
echo "All tests passed."
