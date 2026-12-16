#!/usr/bin/env bash
# Runs every test in tests/ and prints a summary. Exits non-zero if any fail.
# The headless tests always run; the climbing screen test needs a window, so
# it runs under xvfb-run when that's installed (or with a display) and is
# skipped otherwise.
#
#   tests/run_all.sh                 # uses `godot` on the PATH
#   GODOT=/path/to/godot tests/run_all.sh
#
# CI (.github/workflows/tests.yml) runs this on every pull request, as 4 shards
# (SHARD=1/4 .. 4/4) on 4 runners at once.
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
# anywhere from 184 s to 293 s, too close to the 300 s limit. And
# walk_everywhere_test, which walks all of every area and room (174 s alone).
LONG_TEST_TIMEOUT="${LONG_TEST_TIMEOUT:-600}"

# Parallel and sharded runs (both optional; the defaults behave as before):
#   JOBS=2 tests/run_all.sh          # two tests at a time on one machine
#   SHARD=1/4 tests/run_all.sh       # only the 1st of 4 slices (CI runs 4)
# Each test gets its own user data folder (XDG_DATA_HOME) so tests running side
# by side never share a save file. Per-test times land in $TIMES_FILE (name,
# seconds, PASS/FAIL), which is how tests/test_weights.txt is refreshed.
JOBS="${JOBS:-1}"
SHARD="${SHARD:-1/1}"
TIMES_FILE="${TIMES_FILE:-/tmp/yosemite_times.csv}"
RESULTS_DIR="$(mktemp -d /tmp/yosemite_results.XXXXXX)"
: > "$TIMES_FILE"

run() {
	local name="$1"
	shift
	local start=$SECONDS
	local limit="$TEST_TIMEOUT"
	if [ "$name" = "transitions_test" ] || [ "$name" = "climb_screen_test" ] || [ "$name" = "walk_everywhere_test" ]; then
		limit="$LONG_TEST_TIMEOUT"
	fi
	local data="/tmp/yosemite_data/$name"
	rm -rf "$data"
	mkdir -p "$data"
	# A script that fails to compile can leave every check passing, so a
	# SCRIPT ERROR anywhere in the log fails the test too.
	if XDG_DATA_HOME="$data" timeout "$limit" "$@" > "/tmp/yosemite_${name}.log" 2>&1 && ! grep -q "SCRIPT ERROR" "/tmp/yosemite_${name}.log"; then
		printf 'PASS  %-16s %4ss\n' "$name" $((SECONDS - start))
		echo "$name,$((SECONDS - start)),PASS" >> "$TIMES_FILE"
	else
		printf 'FAIL  %-16s %4ss  (log: /tmp/yosemite_%s.log)\n' "$name" $((SECONDS - start)) "$name"
		if [ $((SECONDS - start)) -ge "$limit" ]; then
			echo "      timed out; the log ends:"
			tail -15 "/tmp/yosemite_${name}.log" | sed 's/^/      /'
		fi
		grep -E '^FAIL|SCRIPT ERROR|ERROR' "/tmp/yosemite_${name}.log" | head -20 | sed 's/^/      /'
		echo "$name,$((SECONDS - start)),FAIL" >> "$TIMES_FILE"
		touch "$RESULTS_DIR/$name.failed"
	fi
	rm -rf "$data"
}

# Every test name in the whole suite, heaviest first (tests/test_weights.txt
# lists seconds per test; unlisted tests count as 10), then dealt out
# round-robin so each shard gets a similar share of the slow ones.
all_tests() {
	local weights="tests/test_weights.txt"
	for scene in tests/*_test.tscn; do
		local name
		name="$(basename "$scene" .tscn)"
		local w=10
		if [ -f "$weights" ]; then
			w="$(awk -F, -v n="$name" '$1==n {print $2}' "$weights")"
			w="${w:-10}"
		fi
		echo "$w $name"
	done | sort -k1,1nr -k2,2
}
all_with_windowed() {
	{
		all_tests
		local w
		w="$(awk -F, '$1=="ui_fit_windows" {print $2}' tests/test_weights.txt 2>/dev/null)"
		echo "${w:-30} ui_fit_windows"
		# every screen again at the two bigger Text sizes
		echo "60 ui_fit_large"
		echo "60 ui_fit_largest"
	} | sort -k1,1nr -k2,2
}
shard_index="${SHARD%/*}"
shard_count="${SHARD#*/}"
# Greedy balance: give the next-heaviest test to the lightest shard so far.
my_tests="$(all_with_windowed | awk -v n="$shard_count" -v me="$shard_index" '
	{ best = 1; for (i = 2; i <= n; i++) if (load[i] < load[best]) best = i
	  load[best] += $1; if (best == me) print $2 }')"

run_scene() { run "$1" "$GODOT" --headless --path . "res://tests/$1.tscn"; }
export -f run run_scene
export GODOT TEST_TIMEOUT LONG_TEST_TIMEOUT TIMES_FILE RESULTS_DIR

# climb_screen_test and ui_fit_windows need a window, so they run one at a time
# after the headless ones, under xvfb when there is no display.
window_run() {
	local name="$1" scene="$2"
	if [ -n "${DISPLAY:-}" ]; then
		run "$name" "$GODOT" --path . "res://tests/$scene.tscn"
	elif command -v xvfb-run > /dev/null; then
		run "$name" xvfb-run -a "$GODOT" --path . "res://tests/$scene.tscn"
	else
		echo "SKIP  $name (needs a window: install xvfb)"
	fi
}

echo "$my_tests" | tr ' ' '\n' | grep -v -e '^climb_screen_test$' -e '^ui_fit_windows$' -e '^ui_fit_large$' -e '^ui_fit_largest$' -e '^$' \
	| xargs -P "$JOBS" -I{} bash -c 'run_scene {}'

# ui_fit_test ran above headless (every screen at its worst); with a window it
# also checks the real window sizes (1280x720, 1366x768, 1920x1080, 2560x1440,
# ultrawide, Steam Deck).
if echo "$my_tests" | grep -qx 'climb_screen_test'; then
	window_run climb_screen_test climb_screen_test
fi
if echo "$my_tests" | grep -qx 'ui_fit_windows'; then
	window_run ui_fit_windows ui_fit_test
fi

# ... and headless at Settings > Text size Large and Largest (VALLEY_TEXT_SIZE
# forces the size): nothing may leave the screen at any of them.
if echo "$my_tests" | grep -qx 'ui_fit_large'; then
	VALLEY_TEXT_SIZE=1 run ui_fit_large "$GODOT" --headless --path . "res://tests/ui_fit_test.tscn"
fi
if echo "$my_tests" | grep -qx 'ui_fit_largest'; then
	VALLEY_TEXT_SIZE=2 run ui_fit_largest "$GODOT" --headless --path . "res://tests/ui_fit_test.tscn"
fi

failed=()
for f in "$RESULTS_DIR"/*.failed; do
	[ -e "$f" ] && failed+=("$(basename "$f" .failed)")
done
rm -rf "$RESULTS_DIR"

if [ ${#failed[@]} -gt 0 ]; then
	echo "${#failed[@]} test(s) failed: ${failed[*]}"
	exit 1
fi
echo "All tests passed."
