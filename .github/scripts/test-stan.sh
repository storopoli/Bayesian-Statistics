#!/usr/bin/env bash
# Compile and sample every Stan model listed in stan-models.txt, a few at a
# time, and print a table with the result and the sampler diagnostics of each.
#
# Run it from the repository root inside the `stan` dev shell, for all models
# or only for the ones named:
#
#   nix develop .#stan --command .github/scripts/test-stan.sh
#   nix develop .#stan --command .github/scripts/test-stan.sh 03-logistic_regression
#
# Each model is run as a student would run it:
#
#   stan stan/<model>
#   stan/<model> sample num_chains=4 data file=stan/<data> random seed=123
#
# The exit status is non-zero when a model fails to compile or to sample.
# Diagnostics (divergences, tree depth, R-hat, ESS) are reported but do not
# fail the run: some of the course's models are hard to sample on purpose.
set -euo pipefail

manifest="$(dirname "$0")/stan-models.txt"
parallel="${STAN_PARALLEL:-$(nproc)}"
out="${STAN_OUTPUT_DIR:-$(mktemp -d)}"
seed="${STAN_SEED:-123}"

# Every model in stan/ must be listed, and every listed model must exist, so
# that a new or renamed model cannot go untested unnoticed.
listed="$(grep -Ev '^[[:space:]]*(#|$)' "$manifest" | awk '{ print $1 }' | sort)"
present="$(find stan -maxdepth 1 -name '*.stan' -printf '%f\n' | sed 's/\.stan$//' | sort)"
if [[ "$listed" != "$present" ]]; then
  echo "stan-models.txt does not match the models in stan/:" >&2
  diff <(echo "$listed") <(echo "$present") >&2 || true
  exit 1
fi

run_model() {
  local model="$1" data="$2" args="$3"
  local dir="$out/$model"
  local start="$SECONDS" status=ok
  mkdir -p "$dir"
  {
    stan "stan/$model"
    # shellcheck disable=SC2086 # $args holds several CmdStan arguments
    "stan/$model" sample num_chains=4 $args \
      data "file=stan/$data" random "seed=$seed" output "file=$dir/output.csv"
    stansummary --sig_figs 3 "$dir"/output_*.csv
  } >"$dir/log.txt" 2>&1 || status=failed
  if [[ "$status" == ok ]]; then
    "$CMDSTAN_HOME/bin/diagnose" "$dir"/output_*.csv >"$dir/diagnose.txt" 2>&1 || true
  fi
  echo "$status" >"$dir/status"
  echo "$((SECONDS - start))" >"$dir/seconds"
  echo "$status: $model ($((SECONDS - start)) s)"
}

models=()
while read -r model data args; do
  [[ -z "$model" || "$model" == \#* ]] && continue
  # With arguments, run only the models named.
  if (($# > 0)) && [[ " $* " != *" $model "* ]]; then
    continue
  fi
  models+=("$model")
  while (($(jobs -rp | wc -l) >= parallel)); do
    wait -n || true
  done
  run_model "$model" "$data" "$args" &
done <"$manifest"
wait
if ((${#models[@]} == 0)); then
  echo "No model matches: $*" >&2
  exit 1
fi

# Report: the full log of each model, folded in the GitHub Actions log, and
# a summary table.
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"
{
  echo "| Model | Result | Seconds | Diagnostics |"
  echo "| --- | --- | ---: | --- |"
} >>"$summary"

failed=0
for model in "${models[@]}"; do
  dir="$out/$model"
  status="$(cat "$dir/status")"
  echo "::group::$model ($status, $(cat "$dir/seconds") s)"
  cat "$dir/log.txt"
  [[ -f "$dir/diagnose.txt" ]] && cat "$dir/diagnose.txt"
  echo "::endgroup::"

  diagnostics=""
  if [[ "$status" != ok ]]; then
    failed=$((failed + 1))
    echo "::error::Stan model $model failed"
  elif grep -q "no problems detected" "$dir/diagnose.txt"; then
    diagnostics="no problems detected"
  else
    # One phrase per problem `diagnose` found, e.g. "12 of 4000 (0.30%)
    # transitions ended with a divergence."
    diagnostics="$(awk '
      /transitions ended with a divergence|transitions hit the maximum treedepth/ { print; next }
      /E-BFMI/ && !/Checking|satisfactory/ { print; next }
      /^The following parameters/ {
        getline names
        sub(/^[ \t]+/, "", names)
        print $0 " " names
      }' "$dir/diagnose.txt" | paste -sd '|' | sed 's/|/; /g')"
    echo "::warning::Stan model $model: ${diagnostics:-see the diagnose output in the log}"
  fi
  echo "| \`$model\` | $status | $(cat "$dir/seconds") | $diagnostics |" >>"$summary"
done

if ((failed > 0)); then
  echo "$failed Stan model(s) failed" >&2
  exit 1
fi
echo "All ${#models[@]} Stan models compiled and sampled."
