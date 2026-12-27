#!/usr/bin/env python3
"""Verify the AXIOM release, immutable spec baseline, governance, and permitted additions.
Read-only, standard library. The external expected release-map digest is required.
This is a release-integrity checker, not a formal security proof."""
import argparse
import hashlib
import json
import os
import re
import sys
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parent
PHASE1_FILES = {
    "research/LITERATURE_REVIEW.md", "research/PRIOR_ART_MATRIX.md",
    "research/SPEC_REVIEW.md", "research/FORMAL_METHODS_DECISION.md",
    "research/PHASE2_PLAN.md", "research/EXECUTIVE_HANDOFF.md",
}
PHASE1_DIRS = ("research/proposals/", "research/evidence/", "research/appendices/")
HEX = re.compile(r"[0-9a-f]{64}\Z")

def require(ok, message):
    if not ok:
        raise ValueError(message)

def safe_file(name):
    p = PurePosixPath(name)
    require(name == p.as_posix() and not p.is_absolute() and p.parts
            and ".." not in p.parts and "." not in p.parts and "\\" not in name,
            f"invalid relative path: {name!r}")
    real = ROOT.joinpath(*p.parts)
    for sub in [ROOT.joinpath(*p.parts[:i]) for i in range(1, len(p.parts)+1)]:
        require(not sub.is_symlink(), f"symlink not allowed: {sub.relative_to(ROOT)}")
    require(real.is_file(), f"missing/non-file: {name}")
    return real

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def canonical_hash(mapping):
    return hashlib.sha256(json.dumps(mapping, sort_keys=True, separators=(",", ":")).encode("utf-8")).hexdigest()

def read_json(name):
    def no_duplicates(pairs):
        result = {}
        for k, v in pairs:
            require(k not in result, f"duplicate key in {name}: {k}")
            result[k] = v
        return result
    return json.loads(safe_file(name).read_text(encoding="utf-8"), object_pairs_hook=no_duplicates)

def check_map(mapping, digest, label):
    require(isinstance(mapping, dict) and mapping, f"{label}: missing input map")
    for name, expected in mapping.items():
        require(isinstance(name,str) and isinstance(expected,str) and HEX.fullmatch(expected), f"{label}: invalid hash entry {name!r}")
    require(canonical_hash(mapping) == digest, f"{label}: canonical manifest hash mismatch")
    for name, expected in sorted(mapping.items()):
        require(sha(safe_file(name)) == expected, f"{label}: file digest mismatch: {name}")

def actual_inventory():
    result = set()
    for root, dirs, files in os.walk(ROOT, followlinks=False):
        if Path(root) == ROOT and ".git" in dirs:
            dirs.remove(".git")  # Git administrative metadata was never shipped.
        for d in dirs:
            require(not (Path(root)/d).is_symlink(), f"unexpected directory symlink: {(Path(root)/d).relative_to(ROOT)}")
        for f in files:
            p = Path(root)/f
            rel = p.relative_to(ROOT).as_posix()
            if rel == ".git":
                continue
            require(not p.is_symlink() and p.is_file(), f"unexpected non-file or symlink: {rel}")
            result.add(rel)
    return result

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--expected-manifest", required=True, help="Independent release-map SHA-256 from delivery record")
    parser.add_argument("--allow-phase1", action="store_true", help="Allow only additive Phase 1 outputs")
    args = parser.parse_args()
    expected = args.expected_manifest.lower()
    require(HEX.fullmatch(expected), "expected digest must be 64 hex characters")
    release = read_json("RELEASE_MANIFEST.json")
    require(release["id"] == "AX-REL-0004", "unexpected release ID")
    require(release["manifest_sha256"] == expected, "release digest differs from external anchor")
    rm = release["files_sha256"]
    require("RELEASE_MANIFEST.json" not in rm, "recursive self hash not allowed")
    require(release["file_count"] == len(rm)+1, "release file count mismatch")
    check_map(rm, expected, "release")
    expected_files = set(rm) | {"RELEASE_MANIFEST.json"}
    actual = actual_inventory()
    require(not (expected_files - actual), f"missing files: {sorted(expected_files-actual)}")
    extras = actual - expected_files
    disallowed = [p for p in extras if not (args.allow_phase1 and (p in PHASE1_FILES or p.startswith(PHASE1_DIRS)))]
    require(not disallowed, f"disallowed added files: {sorted(disallowed)}")

    for filename, revision_id, key in [
        ("specifications/MODEL_REVISION.json", "AX-MDL-0000", "model"),
        ("GOVERNANCE_REVISION.json", "AX-GOV-0001", "governance"),
    ]:
        require(filename in rm, f"release did not bind {filename}")
        nested = read_json(filename)
        require(nested["id"] == revision_id and release[key+"_id"] == revision_id, f"{key}: unexpected ID")
        require(nested["manifest_sha256"] == release[key+"_manifest_sha256"], f"{key}: unbound nested digest")
        inputs = nested["inputs_sha256"]
        require(all(rm.get(path) == h for path, h in inputs.items()), f"{key}: nested inputs not bound to release")
        check_map(inputs, nested["manifest_sha256"], key)
        print(f"{key.upper()} {revision_id}: {len(inputs)} inputs OK; SHA256={nested['manifest_sha256']}")
    print(f"RELEASE {release['id']}: {len(rm)} hashed files + manifest = {len(expected_files)} shipped files OK")
    print(f"RELEASE MAP SHA256={expected}")
    print(f"Phase 1 additive mode={args.allow_phase1}; allowed added files={len(extras)}")
    for name in sorted(extras):
        print(f"  ADDED {name}")
    return 0

if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        sys.exit(1)
