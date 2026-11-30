#!/usr/bin/env python3
"""Check that every file:line citation in the fv/ models still points at the skill text it was written against.

fv/citations.lock records, for each cited line, a hash of that line's text.
The check fails when a cited line is missing or blank, when its text changed,
or when the citations in the models and the lock disagree. After you review
the models against the new text, run with --update to rewrite the lock.
"""
import hashlib
import pathlib
import re
import sys

FV = pathlib.Path(__file__).resolve().parent
SKILL = FV.parent / "skills" / "tmint-stack"
LOCK = FV / "citations.lock"

FILES = {"SKILL.md": SKILL / "SKILL.md", "worker.md": SKILL / "worker.md"}
FILES.update({p.name: p for p in (SKILL / "playbooks").glob("*.md")})

# Abbreviations the loop models declare in their headers.
ABBR = {"NR": "autonomous-run.md", "AR": "autonomous-run.md", "BF": "bug-fix.md",
        "PF": "perf.md", "SR": "SKILL.md"}
NAMES = "|".join(re.escape(n[:-3]) for n in FILES)
FULL = re.compile(rf"\b(?:playbooks/)?({NAMES})\.md:(\d+)(?:[-–](\d+))?")
SHORT = re.compile(r"\b(NR|AR|BF|PF|SR):?(\d+)(?:[-–](\d+))?\b")


def citations():
    found = {}
    for tla in sorted(FV.glob("*/*.tla")):
        for n, line in enumerate(tla.read_text().splitlines(), 1):
            where = f"{tla.relative_to(FV)}:{n}"
            for m in FULL.finditer(line):
                for k in range(int(m[2]), int(m[3] or m[2]) + 1):
                    found.setdefault((m[1] + ".md", k), []).append(where)
            for m in SHORT.finditer(line):
                for k in range(int(m[2]), int(m[3] or m[2]) + 1):
                    found.setdefault((ABBR[m[1]], k), []).append(where)
    return found


def digest(text):
    return hashlib.sha256(text.strip().encode()).hexdigest()[:16]


def main():
    lines = {name: path.read_text().splitlines() for name, path in FILES.items()}
    cited = citations()
    errors, current = [], {}
    for (name, k), wheres in sorted(cited.items()):
        where = ", ".join(dict.fromkeys(wheres))
        text = lines[name][k - 1] if k <= len(lines[name]) else None
        if not text or not text.strip():
            errors.append(f"{where}: cites {name}:{k}, which is {'blank' if text is not None else 'past the end of the file'}")
            continue
        current[f"{name}:{k}"] = (digest(text), text.strip()[:70].rstrip())

    if "--update" in sys.argv:
        if errors:
            print("\n".join(errors))
            return 1
        LOCK.write_text("".join(f"{key}\t{h}\t{preview}\n" for key, (h, preview) in current.items()))
        print(f"Wrote {len(current)} cited lines to fv/citations.lock")
        return 0

    locked = {}
    for row in LOCK.read_text().splitlines():
        key, h, _ = row.split("\t", 2)
        locked[key] = h
    for key, (h, preview) in current.items():
        if key not in locked:
            errors.append(f"{key}: cited by {', '.join(dict.fromkeys(cited[tuple_key(key)]))} but not in fv/citations.lock")
        elif locked[key] != h:
            errors.append(f"{key}: text changed since the models were checked (cited by {', '.join(dict.fromkeys(cited[tuple_key(key)]))}); now: {preview}")
    for key in locked.keys() - current.keys():
        errors.append(f"{key}: in fv/citations.lock but no model cites it")
    if errors:
        print("\n".join(errors))
        print("\nReview the citing model actions against the new text, fix the models or citations, "
              "then run fv/citations.py --update.")
        return 1
    print(f"All {len(current)} cited lines match fv/citations.lock")
    return 0


def tuple_key(key):
    name, k = key.rsplit(":", 1)
    return name, int(k)


if __name__ == "__main__":
    sys.exit(main())
