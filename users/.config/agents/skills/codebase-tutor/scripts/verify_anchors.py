#!/usr/bin/env python3
"""AST & normalized token-hash symbol anchor verifier (5-stage anti-drift resolution).

Classifies each code anchor into: fresh, stale, moved-renamed, or lost.
Enforces MIN_BODY_TOKENS = 8 so trivial bodies never trigger false hash collisions.
Also tolerates shorthand `symbol` alias for `qualified_name` and optional `kind` fallback.
"""

from __future__ import annotations

import argparse
import ast
import hashlib
import io
import json
import re
import tokenize
from pathlib import Path
from typing import Any

MIN_BODY_TOKENS = 8
IGNORE_DIRS = {".git", "node_modules", "__pycache__", ".venv", "venv", "dist", "build"}
SECRET_RE = re.compile(r"(^\.env(\..+)?$|\.(pem|key|p12|pfx)$)", re.IGNORECASE)


def normalize_python_tokens(source: str) -> list[str]:
    """Strip comments, whitespace, and newlines to produce formatting-invariant tokens."""
    tokens: list[str] = []
    try:
        gen = tokenize.generate_tokens(io.StringIO(source).readline)
        for tok in gen:
            if tok.type in {
                tokenize.COMMENT,
                tokenize.NL,
                tokenize.NEWLINE,
                tokenize.INDENT,
                tokenize.DEDENT,
                tokenize.ENCODING,
                tokenize.ENDMARKER,
            }:
                continue
            val = tok.string.strip()
            if val:
                tokens.append(val)
    except tokenize.TokenError:
        tokens = re.findall(r"[A-Za-z_][A-Za-z0-9_]*|\d+|[^\sA-Za-z0-9_]", source)
    return tokens


def hash_tokens(tokens: list[str]) -> tuple[str | None, int]:
    count = len(tokens)
    if count < MIN_BODY_TOKENS:
        return None, count
    digest = hashlib.blake2b(" ".join(tokens).encode("utf-8"), digest_size=16).hexdigest()
    return f"blake2b:{digest}", count


def index_python_file(file_path: Path, rel_path: str) -> list[dict[str, Any]]:
    try:
        text = file_path.read_text(encoding="utf-8", errors="replace")
        tree = ast.parse(text)
    except (OSError, SyntaxError):
        return []

    lines = text.splitlines()
    records: list[dict[str, Any]] = []

    def add_node(kind: str, qname: str, container: str, node: ast.AST) -> None:
        start = getattr(node, "lineno", 1)
        end = getattr(node, "end_lineno", start)
        snippet = "\n".join(lines[start - 1 : end])
        toks = normalize_python_tokens(snippet)
        body_hash, tok_count = hash_tokens(toks)
        records.append(
            {
                "path": rel_path,
                "kind": kind,
                "qualified_name": qname,
                "container": container,
                "start_line": start,
                "end_line": end,
                "ast_token_hash": body_hash,
                "token_count": tok_count,
            }
        )

    for node in tree.body:
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            add_node("function", node.name, rel_path, node)
        elif isinstance(node, ast.ClassDef):
            add_node("class", node.name, rel_path, node)
            for item in node.body:
                if isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    add_node("method", f"{node.name}.{item.name}", f"{rel_path}::{node.name}", item)
    return records


def build_repo_symbol_index(repo_path: Path) -> list[dict[str, Any]]:
    records: list[dict[str, Any]] = []
    for p in sorted(repo_path.rglob("*.py")):
        if any(
            part in IGNORE_DIRS or part.startswith(".") for part in p.relative_to(repo_path).parts
        ):
            continue
        if SECRET_RE.search(p.name):
            continue
        rel = str(p.relative_to(repo_path))
        records.extend(index_python_file(p, rel))
    return records


def enrich_anchor(repo_path: Path, anchor: dict[str, Any]) -> dict[str, Any]:
    """Normalize shorthand anchor dicts (e.g. {'path', 'symbol'}) by computing AST metadata."""
    a_path = anchor.get("path") or anchor.get("file_path") or ""
    a_qname = anchor.get("qualified_name") or anchor.get("symbol") or ""
    enriched = dict(anchor)
    if a_path and not enriched.get("path"):
        enriched["path"] = a_path
    if a_qname and not enriched.get("qualified_name"):
        enriched["qualified_name"] = a_qname
    if not a_path or not a_qname:
        return enriched
    target = (repo_path / a_path).resolve()
    if target.exists() and target.suffix == ".py":
        recs = index_python_file(target, a_path)
        for rec in recs:
            if rec["qualified_name"] == a_qname or rec["qualified_name"].endswith(f".{a_qname}"):
                enriched["kind"] = rec["kind"]
                enriched["qualified_name"] = rec["qualified_name"]
                enriched["start_line"] = rec["start_line"]
                enriched["end_line"] = rec["end_line"]
                enriched["ast_token_hash"] = rec["ast_token_hash"]
                break
    return enriched


def _kind_matches(a_kind: str, rec_kind: str) -> bool:
    return (not a_kind) or (a_kind == rec_kind)


def resolve_anchor(anchor: dict[str, Any], index: list[dict[str, Any]]) -> dict[str, Any]:
    """5-stage resolution:
    1. Same file + same (kind, qualified_name) -> fresh if hash matches else stale
    2. Cross file + same (kind, qualified_name) -> moved-renamed
    3. Same container + same body hash (>= MIN_BODY_TOKENS) -> moved-renamed
    4. Global + same body hash (>= MIN_BODY_TOKENS) -> moved-renamed
    5. Otherwise -> lost
    """
    a_path = anchor.get("path") or anchor.get("file_path") or ""
    a_kind = anchor.get("kind", "")
    a_qname = anchor.get("qualified_name") or anchor.get("symbol") or ""
    a_hash = anchor.get("ast_token_hash")
    a_container = f"{a_path}::{a_qname.split('.')[0]}" if "." in a_qname else a_path

    # Stage 1: same file + same declaration identity
    for rec in index:
        if (
            rec["path"] == a_path
            and _kind_matches(a_kind, rec["kind"])
            and rec["qualified_name"] == a_qname
        ):
            if a_hash is None or rec["ast_token_hash"] == a_hash:
                return {"status": "fresh", "stage": 1, "matched": rec}
            return {"status": "stale", "stage": 1, "matched": rec}

    # Stage 2: cross-file + same declaration identity
    for rec in index:
        if _kind_matches(a_kind, rec["kind"]) and rec["qualified_name"] == a_qname:
            return {"status": "moved-renamed", "stage": 2, "matched": rec}

    # Stage 3 & 4 require a valid body hash (>= MIN_BODY_TOKENS)
    if a_hash:
        for rec in index:
            if rec["container"] == a_container and rec["ast_token_hash"] == a_hash:
                return {"status": "moved-renamed", "stage": 3, "matched": rec}
        for rec in index:
            if rec["ast_token_hash"] == a_hash:
                return {"status": "moved-renamed", "stage": 4, "matched": rec}

    # Stage 5: lost
    return {"status": "lost", "stage": 5, "matched": None}


def cmd_compute(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    target = (repo / args.file).resolve()
    recs = index_python_file(target, args.file)
    if args.symbol:
        recs = [r for r in recs if r["qualified_name"] == args.symbol]
    print(json.dumps({"anchors": recs}, indent=2, ensure_ascii=False))


def cmd_verify(args: argparse.Namespace) -> None:
    repo = Path(args.repo).resolve()
    state_path = Path(args.state).resolve()
    if not state_path.exists():
        print(json.dumps({"error": f"State file not found: {state_path}"}))
        return
    state = json.loads(state_path.read_text(encoding="utf-8"))
    index = build_repo_symbol_index(repo)

    results = []
    for concept in state.get("concepts", []):
        for anchor in concept.get("code_anchors", []):
            res = resolve_anchor(anchor, index)
            qname = anchor.get("qualified_name") or anchor.get("symbol") or ""
            results.append(
                {
                    "concept_id": concept["id"],
                    "original_anchor": f"{anchor.get('path')}#{qname}",
                    "status": res["status"],
                    "stage": res["stage"],
                    "current_location": (
                        f"{res['matched']['path']}#{res['matched']['qualified_name']}:"
                        f"L{res['matched']['start_line']}-L{res['matched']['end_line']}"
                        if res["matched"]
                        else None
                    ),
                }
            )

    summary = {
        "total": len(results),
        "fresh": sum(1 for r in results if r["status"] == "fresh"),
        "stale": sum(1 for r in results if r["status"] == "stale"),
        "moved-renamed": sum(1 for r in results if r["status"] == "moved-renamed"),
        "lost": sum(1 for r in results if r["status"] == "lost"),
    }
    print(json.dumps({"summary": summary, "anchors": results}, indent=2, ensure_ascii=False))


def main() -> None:
    parser = argparse.ArgumentParser(description="5-stage AST/token-hash code anchor verifier.")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_comp = sub.add_parser("compute", help="Compute AST token-hash anchors for a file/symbol")
    p_comp.add_argument("--repo", required=True)
    p_comp.add_argument("--file", required=True)
    p_comp.add_argument("--symbol", default=None)
    p_comp.set_defaults(func=cmd_compute)

    p_ver = sub.add_parser("verify", help="Verify all anchors in learner state JSON")
    p_ver.add_argument("--repo", required=True)
    p_ver.add_argument("--state", required=True)
    p_ver.set_defaults(func=cmd_verify)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
