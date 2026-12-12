#!/usr/bin/env python3
"""Single-writer Open Learner Model (OLM) & FSRS-6 spaced-repetition state manager.

Persists state strictly outside git tracking (~/.cache/codebase-tutor/<repo_hash>/state.json
by default, or custom --state-dir). Automatically enriches `code_anchors` via verify_anchors
so AST token hashes and declaration kinds are always populated for cross-session staleness checks.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import subprocess
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

# Import sibling verify_anchors for deterministic anchor enrichment
sys.path.insert(0, str(Path(__file__).resolve().parent))
import verify_anchors  # noqa: E402

VALID_CHECK_TYPES = {"unprompted_recall", "code_prediction", "guided_trace", "feynman_teachback"}
INDEPENDENT_EVIDENCE_TYPES = {"unprompted_recall", "code_prediction", "feynman_teachback"}


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def repo_fingerprint(repo_path: Path) -> str:
    h = hashlib.sha256(str(repo_path.resolve()).encode("utf-8")).hexdigest()[:16]
    return f"sha256:{h}"


def head_commit(repo_path: Path) -> str:
    try:
        out = subprocess.check_output(
            ["git", "rev-parse", "--short", "HEAD"], cwd=repo_path, stderr=subprocess.DEVNULL
        )
        return out.decode("utf-8").strip()
    except Exception:
        return "unknown"


def resolve_state_path(repo_path: Path, state_dir: str | None) -> Path:
    if state_dir:
        base = Path(state_dir).expanduser().resolve()
    else:
        fp = repo_fingerprint(repo_path).split(":", 1)[1]
        base = Path.home() / ".cache" / "codebase-tutor" / fp
    base.mkdir(parents=True, exist_ok=True)
    return base / "state.json"


def enrich_concepts(
    repo_path: Path, concepts: list[dict[str, Any]], commit_sha: str
) -> list[dict[str, Any]]:
    for c in concepts:
        c.setdefault("olm_level", 0)
        c.setdefault("independent_checks", [])
        c.setdefault("recorded_misconceptions", [])
        c.setdefault(
            "fsrs", {"difficulty": 5.0, "stability_days": 1.0, "due_utc": None, "lapses": 0}
        )
        raw_anchors = c.get("code_anchors") or c.get("anchors") or []
        enriched = []
        for a in raw_anchors:
            if isinstance(a, str) and "#" in a:
                p_part, s_part = a.split("#", 1)
                a = {"path": p_part, "symbol": s_part.split(":")[0]}
            if not isinstance(a, dict):
                continue
            item = verify_anchors.enrich_anchor(repo_path, a)
            item.setdefault("provenance_commit", commit_sha)
            item.setdefault("status", "fresh")
            enriched.append(item)
        c["code_anchors"] = enriched
    return concepts


def fsrs_update(fsrs: dict[str, Any], rating: int, now: datetime) -> dict[str, Any]:
    """Lightweight FSRS-6-inspired D/S/R update. rating: 1=Again, 2=Hard, 3=Good, 4=Easy."""
    d = float(fsrs.get("difficulty", 5.0))
    s = float(fsrs.get("stability_days", 1.0))
    lapses = int(fsrs.get("lapses", 0))

    if rating == 1:
        lapses += 1
        d = min(10.0, round(d + 0.8, 2))
        s = max(0.5, round(s * 0.5, 2))
    else:
        delta_d = {2: 0.3, 3: -0.15, 4: -0.5}.get(rating, 0.0)
        d = max(1.0, min(10.0, round(d + delta_d, 2)))
        factor = {2: 1.3, 3: 2.2, 4: 3.1}.get(rating, 2.0)
        s = round(max(1.0, s * factor * (1.0 + (10.0 - d) * 0.05)), 2)

    due = now + timedelta(days=s)
    return {
        "difficulty": d,
        "stability_days": s,
        "retrievability": 1.0,
        "due_utc": due.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "lapses": lapses,
    }


def compute_retrievability(fsrs: dict[str, Any], now: datetime) -> float:
    due_str = fsrs.get("due_utc")
    s = max(0.5, float(fsrs.get("stability_days", 1.0)))
    if not due_str:
        return 1.0
    due_dt = datetime.strptime(due_str, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc)
    elapsed_days = max(0.0, (now - (due_dt - timedelta(days=s))).total_seconds() / 86400.0)
    return round(math.pow(1.0 + elapsed_days / (9.0 * s), -1.0), 3)


def render_bar(level: int) -> str:
    filled = max(0, min(5, level))
    return "[" + "#" * filled + "-" * (5 - filled) + f"] {filled}/5"


def load_state(path: Path) -> dict[str, Any] | None:
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def save_state(path: Path, state: dict[str, Any]) -> None:
    path.write_text(json.dumps(state, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def cmd_status(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    path = resolve_state_path(repo, args.state_dir)
    state = load_state(path)
    if state is None:
        print(json.dumps({"exists": False, "state_path": str(path)}, indent=2))
        return
    now = utc_now()
    bars = [
        {
            "id": c["id"],
            "title": c["title"],
            "olm_level": c["olm_level"],
            "bar": render_bar(c["olm_level"]),
        }
        for c in state.get("concepts", [])
    ]
    print(
        json.dumps(
            {
                "exists": True,
                "state_path": str(path),
                "head_commit_at_last_session": state.get("head_commit_at_last_session"),
                "current_head_commit": head_commit(repo),
                "learner_profile": state.get("learner_profile"),
                "progress_bars": bars,
                "open_questions": state.get("open_questions", []),
                "timestamp_utc": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
            },
            indent=2,
            ensure_ascii=False,
        )
    )


def cmd_init(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    path = resolve_state_path(repo, args.state_dir)
    commit_sha = head_commit(repo)
    raw_concepts = json.loads(args.concepts_json) if args.concepts_json else []
    concepts = enrich_concepts(repo, raw_concepts, commit_sha)
    state = {
        "repo_fingerprint": repo_fingerprint(repo),
        "head_commit_at_last_session": commit_sha,
        "learner_profile": {
            "expertise_tier": args.expertise,
            "preferred_altitude": args.altitude,
            "verified_prerequisites": [x for x in args.verified_prereqs.split(",") if x],
            "missing_prerequisites": [x for x in args.missing_prereqs.split(",") if x],
        },
        "concepts": concepts,
        "open_questions": [],
    }
    save_state(path, state)
    print(
        json.dumps(
            {"status": "initialized", "state_path": str(path), "concepts_count": len(concepts)},
            indent=2,
        )
    )


def cmd_update(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    path = resolve_state_path(repo, args.state_dir)
    state = load_state(path)
    if state is None:
        print(json.dumps({"error": "State not initialized. Run init first."}))
        return

    if args.check_type == "verbal_claim":
        print(
            json.dumps(
                {
                    "promoted": False,
                    "rejected_reason": "Verbal 'got it' claims cannot promote OLM level; require independent verification.",
                },
                indent=2,
            )
        )
        return

    if args.check_type not in VALID_CHECK_TYPES:
        print(json.dumps({"error": f"Invalid check_type. Choose from {sorted(VALID_CHECK_TYPES)}"}))
        return

    concept = next((c for c in state["concepts"] if c["id"] == args.concept_id), None)
    if concept is None:
        concept = {
            "id": args.concept_id,
            "title": args.title or args.concept_id,
            "altitude": args.altitude,
            "prerequisites": [],
            "olm_level": 0,
            "independent_checks": [],
            "code_anchors": [],
            "fsrs": {"difficulty": 5.0, "stability_days": 1.0, "due_utc": None, "lapses": 0},
            "recorded_misconceptions": [],
        }
        state["concepts"].append(concept)

    now = utc_now()
    if args.misconception:
        concept.setdefault("recorded_misconceptions", []).append(args.misconception)

    promoted = False
    if args.passed:
        checks = concept.setdefault("independent_checks", [])
        checks.append({"type": args.check_type, "at": now.strftime("%Y-%m-%dT%H:%M:%SZ")})
        has_independent = any(c["type"] in INDEPENDENT_EVIDENCE_TYPES for c in checks)
        if len(checks) >= 2 and has_independent and concept["olm_level"] < 5:
            concept["olm_level"] += 1
            concept["independent_checks"] = []
            promoted = True
        concept["fsrs"] = fsrs_update(concept.get("fsrs", {}), args.rating, now)
    else:
        concept["fsrs"] = fsrs_update(concept.get("fsrs", {}), 1, now)

    state["head_commit_at_last_session"] = head_commit(repo)
    save_state(path, state)
    print(
        json.dumps(
            {
                "concept_id": concept["id"],
                "olm_level": concept["olm_level"],
                "bar": render_bar(concept["olm_level"]),
                "promoted": promoted,
                "checks_accumulated": len(concept.get("independent_checks", [])),
                "fsrs": concept["fsrs"],
            },
            indent=2,
            ensure_ascii=False,
        )
    )


def cmd_negotiate(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    path = resolve_state_path(repo, args.state_dir)
    state = load_state(path)
    if state is None:
        print(json.dumps({"error": "State not initialized."}))
        return
    concept = next((c for c in state["concepts"] if c["id"] == args.concept_id), None)
    if concept is None:
        print(json.dumps({"error": f"Concept '{args.concept_id}' not found."}))
        return
    if args.passed:
        concept["olm_level"] = max(concept.get("olm_level", 0), 4)
        concept["fsrs"] = fsrs_update(concept.get("fsrs", {}), 4, utc_now())
    save_state(path, state)
    print(
        json.dumps(
            {
                "concept_id": concept["id"],
                "olm_level": concept["olm_level"],
                "bar": render_bar(concept["olm_level"]),
                "negotiated_skip": bool(args.passed),
            },
            indent=2,
        )
    )


def cmd_due(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    path = resolve_state_path(repo, args.state_dir)
    state = load_state(path)
    if state is None:
        print(json.dumps({"due_concepts": []}))
        return
    now = utc_now()
    due_list = []
    for c in state.get("concepts", []):
        fsrs = c.get("fsrs", {})
        due_str = fsrs.get("due_utc")
        if not due_str:
            continue
        due_dt = datetime.strptime(due_str, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc)
        if due_dt <= now:
            due_list.append(
                {
                    "id": c["id"],
                    "title": c["title"],
                    "olm_level": c["olm_level"],
                    "retrievability": compute_retrievability(fsrs, now),
                    "lapses": fsrs.get("lapses", 0),
                    "recorded_misconceptions": c.get("recorded_misconceptions", []),
                }
            )
    due_list.sort(key=lambda x: (x["retrievability"], -len(x["recorded_misconceptions"])))
    cap = min(2, max(1, args.max_due))
    print(
        json.dumps(
            {"due_concepts": due_list[:cap], "total_due": len(due_list)},
            indent=2,
            ensure_ascii=False,
        )
    )


def cmd_export(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    path = resolve_state_path(repo, args.state_dir)
    state = load_state(path)
    if state is None:
        print(json.dumps({"error": "No state found."}))
        return
    compact = {
        "repo_fingerprint": state.get("repo_fingerprint"),
        "head": state.get("head_commit_at_last_session"),
        "profile": state.get("learner_profile"),
        "levels": {c["id"]: c["olm_level"] for c in state.get("concepts", [])},
        "open_questions": state.get("open_questions", []),
    }
    print(json.dumps(compact, ensure_ascii=False))


def main() -> None:
    parser = argparse.ArgumentParser(description="Single-writer OLM & FSRS learner state manager.")
    sub = parser.add_subparsers(dest="cmd", required=True)

    for name, fn in [("status", cmd_status), ("export-resume", cmd_export)]:
        p = sub.add_parser(name)
        p.add_argument("--repo", required=True)
        p.add_argument("--state-dir", default=None)
        p.set_defaults(func=fn)

    p_init = sub.add_parser("init")
    p_init.add_argument("--repo", required=True)
    p_init.add_argument("--state-dir", default=None)
    p_init.add_argument(
        "--expertise", choices=["novice", "cross_stack", "senior"], default="novice"
    )
    p_init.add_argument("--altitude", type=int, choices=[1, 2, 3, 4], default=1)
    p_init.add_argument("--verified-prereqs", default="")
    p_init.add_argument("--missing-prereqs", default="")
    p_init.add_argument("--concepts-json", default="[]")
    p_init.set_defaults(func=cmd_init)

    p_upd = sub.add_parser("update")
    p_upd.add_argument("--repo", required=True)
    p_upd.add_argument("--state-dir", default=None)
    p_upd.add_argument("--concept-id", required=True)
    p_upd.add_argument("--title", default=None)
    p_upd.add_argument("--altitude", type=int, default=2)
    p_upd.add_argument("--check-type", required=True)
    p_upd.add_argument("--passed", action="store_true")
    p_upd.add_argument("--rating", type=int, choices=[1, 2, 3, 4], default=3)
    p_upd.add_argument("--misconception", default=None)
    p_upd.set_defaults(func=cmd_update)

    p_neg = sub.add_parser("negotiate")
    p_neg.add_argument("--repo", required=True)
    p_neg.add_argument("--state-dir", default=None)
    p_neg.add_argument("--concept-id", required=True)
    p_neg.add_argument("--passed", action="store_true")
    p_neg.set_defaults(func=cmd_negotiate)

    p_due = sub.add_parser("due")
    p_due.add_argument("--repo", required=True)
    p_due.add_argument("--state-dir", default=None)
    p_due.add_argument("--max-due", type=int, default=2)
    p_due.set_defaults(func=cmd_due)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
