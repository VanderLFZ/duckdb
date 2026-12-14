#!/usr/bin/env bash
set -euo pipefail

arm=$1
mode=$2
attempt_log="$RUNNER_TEMP/$arm-$mode.log"
cd "$GITHUB_WORKSPACE/$arm"
test_file=test/sql/copy/csv/test_multiple_big_compressed_csvs.test_slow
export LOCAL_EXTENSION_REPO="$PWD/build/release/repository"

config_args=()
if [[ "$mode" == two-threads ]]; then
  config="$RUNNER_TEMP/ci-csv-two-threads.json"
  echo '{"description":"Validate the same CSV workload with two SQL threads","on_init":"SET threads=2;"}' > "$config"
  config_args=(--test-config "$config")
fi

started=$(date +%s)
set +e
python3 scripts/ci/run_tests.py "$PWD/build/release/duckdb" \
  --working-directory "$PWD" --test-root "$PWD/test" \
  --workers 1 --batch-size 1 --retry 0 --fail-require-skip \
  --test-flags='--thread-stack-size 131072' "${config_args[@]}" "$test_file" 2>&1 | tee "$attempt_log"
status=${PIPESTATUS[0]}
set -e

if [[ "$status" == 0 ]] && ! grep -q 'ran tests: 1 passed, 0 skipped' "$attempt_log"; then
  echo 'The runner did not confirm exactly one passing test without skips.'
  status=1
fi
elapsed=$(( $(date +%s) - started ))
echo "CSV result: arm=$arm mode=$mode exit=$status seconds=$elapsed"
echo "- $arm, $mode: exit $status in ${elapsed}s" >> "$GITHUB_STEP_SUMMARY"
exit "$status"
