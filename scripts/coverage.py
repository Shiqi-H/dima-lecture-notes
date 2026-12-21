"""Summarize Dart LCOV, including zero-hit branches."""
from pathlib import Path

records = Path("coverage/lcov.info").read_text().splitlines()
for tag, name in (("DA:", "lines"), ("BRDA:", "branches")):
    hits = [r.split(",")[-1] for r in records if r.startswith(tag)]
    covered = sum(v != "-" and int(v) > 0 for v in hits)
    print(f"{name}: {covered}/{len(hits)} ({covered / len(hits):.1%})")
