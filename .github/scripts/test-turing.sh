#!/usr/bin/env bash
# Run a group of the Turing scripts in turing/, one after the other, each as a
# student would run it (`julia turing/<script>.jl`).
#
# Run it from the repository root inside the `turing` dev shell:
#
#   nix develop .#turing --command .github/scripts/test-turing.sh <group>
#
# <group> is either a model number, which runs turing/<number>-*.jl, or
# `rest-1` / `rest-2`, which run the two halves of all the scripts whose
# number is not in SLOW below. The slow models get a CI job each; the quick
# ones share two jobs so that the fixed cost of setting up a job is not paid
# once per script. Every script in turing/ belongs to exactly one group.
set -euo pipefail

# Model numbers that take minutes to sample (see the "Test Turing Models"
# matrix in .github/workflows/models.yml, which must list the same numbers).
SLOW=(11 12 13 16)

group="${1:?usage: test-turing.sh <model number | rest-1 | rest-2>}"

rest=()
for script in turing/*.jl; do
  number="$(basename "$script" | cut -d- -f1)"
  [[ " ${SLOW[*]} " == *" $number "* ]] || rest+=("$script")
done

scripts=()
case "$group" in
rest-1 | rest-2)
  half="${group#rest-}"
  for i in "${!rest[@]}"; do
    ((i % 2 == half - 1)) && scripts+=("${rest[$i]}")
  done
  ;;
*)
  if [[ " ${SLOW[*]} " != *" $group "* ]]; then
    echo "Model $group is not in SLOW: it already runs in a rest-* group." >&2
    exit 1
  fi
  scripts=(turing/"$group"-*.jl)
  ;;
esac

summary="${GITHUB_STEP_SUMMARY:-/dev/null}"
{
  echo "| Script | Result | Seconds | Divergent transitions |"
  echo "| --- | --- | ---: | ---: |"
} >>"$summary"

log="$(mktemp)"
failed=0
for script in "${scripts[@]}"; do
  echo "::group::$script"
  start="$SECONDS" status=ok
  julia "$script" 2>&1 | tee "$log" || status=failed
  echo "::endgroup::"

  # Turing warns once per chain and once for all chains together, so the
  # largest count is the total.
  divergences="$(grep -Eo "There were [0-9]+ divergent transitions" "$log" |
    grep -Eo "[0-9]+" | sort -n | tail -1 || true)"
  if [[ "$status" != ok ]]; then
    failed=$((failed + 1))
    echo "::error::Turing script $script failed"
  elif [[ -n "$divergences" ]]; then
    echo "::warning::Turing script $script: $divergences divergent transitions"
  fi
  echo "| \`$(basename "$script")\` | $status | $((SECONDS - start)) | ${divergences:-0} |" >>"$summary"
done

if ((failed > 0)); then
  echo "$failed Turing script(s) failed" >&2
  exit 1
fi
echo "All ${#scripts[@]} Turing scripts of group $group ran."
