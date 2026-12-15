#!/usr/bin/env python3

import re
import sys
from decimal import Decimal
from pathlib import Path
from typing import NamedTuple

VARIANT_TOKENS = (
    "non_centered",
    "negative_binomial",
    "zero_inflated",
    "poisson",
    "QR",
)

NUTS_TARGET = re.compile(
    r"NUTS\s*\(\s*[0-9_]+\s*,\s*([0-9]*\.?[0-9]+)",
)
DELTA = re.compile(r"adapt\s+delta\s*=\s*([0-9]*\.?[0-9]+)")
CMDSTAN_DEFAULT = "0.8"


class StanRun(NamedTuple):
    model: str
    target: str
    explicit: bool


def canon(value):
    text = format(Decimal(value), "f")
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return text


def model_number(name):
    return name.split("-", 1)[0]


def variant_tokens(name):
    return tuple(token for token in VARIANT_TOKENS if token in name)


def strip_line_comments(source):
    return "\n".join(line.split("#", 1)[0] for line in source.splitlines())


def turing_targets(root):
    found = {}
    for path in sorted((root / "turing").glob("*.jl")):
        code = strip_line_comments(path.read_text())
        found[path] = [canon(value) for value in NUTS_TARGET.findall(code)]
    return found


def stan_runs(root):
    manifest = root / ".github" / "scripts" / "stan-models.txt"
    runs = []
    for raw in manifest.read_text().splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line or "algorithm=fixed_param" in line:
            continue
        model = line.split()[0]
        match = DELTA.search(line)
        if match:
            runs.append(StanRun(model, canon(match.group(1)), True))
        else:
            runs.append(StanRun(model, canon(CMDSTAN_DEFAULT), False))
    return runs


def pair(stan_model, scripts):
    number = model_number(stan_model)
    candidates = [path for path in scripts if model_number(path.name) == number]
    if len(candidates) <= 1:
        return candidates[0] if candidates else None
    stan_tokens = variant_tokens(stan_model)
    matched = [
        path for path in candidates if variant_tokens(path.name) == stan_tokens
    ]
    if len(matched) == 1:
        return matched[0]
    pool = matched or candidates
    if len({frozenset(scripts[path]) for path in pool}) == 1:
        return pool[0]
    names = ", ".join(path.name for path in pool)
    tokens = ", ".join(stan_tokens) or "none"
    raise SystemExit(
        f"{stan_model}: expected one Turing script with the same variant "
        f"tokens ({tokens}), found {names}. Name the Stan model and the "
        f"Turing script with the same tokens ({', '.join(VARIANT_TOKENS)})."
    )


def target_of(script, scripts):
    targets = set(scripts[script])
    rel = Path("turing") / script.name
    if len(targets) != 1:
        listed = ", ".join(sorted(targets)) if targets else "none"
        raise SystemExit(
            f"{rel}: expected one NUTS target acceptance "
            f"(the second argument of NUTS), found {listed}. "
            f"Pass it as NUTS(<warmup>, <target>), the same target "
            f"stan-models.txt samples this model at."
        )
    return next(iter(targets))


def main():
    root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.cwd()
    scripts = turing_targets(root)
    failures = []
    checked = 0
    for run in stan_runs(root):
        script = pair(run.model, scripts)
        if script is None:
            continue
        turing_target = target_of(script, scripts)
        checked += 1
        if run.target == turing_target:
            continue
        how = (
            f"adapt delta={run.target}"
            if run.explicit
            else "no adapt delta, so CmdStan's default 0.8"
        )
        rel = script.relative_to(root)
        failures.append(
            f"{run.model} samples at different target acceptances.\n"
            f"  .github/scripts/stan-models.txt runs it at {run.target} ({how}).\n"
            f"  {rel} runs NUTS at {turing_target}.\n"
            f"  Use the same target in both places. In stan-models.txt set "
            f"`adapt delta=<target>` on that line, and omit it only for 0.8. "
            f"In the Turing script pass that same number as the second "
            f"argument of NUTS."
        )
    if failures:
        print("\n".join(failures), file=sys.stderr)
        return 1
    print(f"{checked} Stan models match their Turing script's NUTS target.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
