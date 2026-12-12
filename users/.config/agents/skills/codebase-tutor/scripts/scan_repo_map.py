#!/usr/bin/env python3
"""Deterministic, read-only repository skeleton mapper with strict BFS budgets.

Security guarantees:
- Strictly read-only, zero network calls.
- Skips secrets (.env, *.pem, *.key, credentials, .git) and binary/vendor dirs.
- Enforces depth_cap, file_cap, and byte_cap, emitting explicit `open_questions`
  when truncated so the tutor never hallucinates unread files.
"""

from __future__ import annotations

import argparse
import ast
import json
import os
import re
from collections import Counter, deque
from pathlib import Path
from typing import Any

IGNORE_DIRS = {
    ".git",
    "node_modules",
    "__pycache__",
    ".venv",
    "venv",
    "dist",
    "build",
    ".next",
    ".nuxt",
    "target",
    ".idea",
    ".vscode",
    ".pytest_cache",
    ".mypy_cache",
}
SECRET_PATTERNS = (
    re.compile(r"^\.env(\..+)?$", re.IGNORECASE),
    re.compile(r"\.(pem|key|p12|pfx|kdbx|secret)$", re.IGNORECASE),
    re.compile(r"(credentials|secrets?)\.(json|ya?ml|toml|txt)$", re.IGNORECASE),
)
CODE_EXTS = {".py", ".ts", ".tsx", ".js", ".jsx", ".go", ".rs", ".java", ".rb", ".kt", ".cs"}
DOC_NAMES = {"CONTEXT.md", "AGENTS.md", "CLAUDE.md", "ARCHITECTURE.md", "README.md"}

JS_TS_DEF_RE = re.compile(
    r"^\s*(?:export\s+)?(?:async\s+)?(?:class|function|interface|type)\s+([A-Za-z_][A-Za-z0-9_]*)",
    re.MULTILINE,
)
GO_DEF_RE = re.compile(
    r"^\s*(?:func\s+(?:\([^)]+\)\s*)?|type\s+)([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE
)
RUST_DEF_RE = re.compile(
    r"^\s*(?:pub\s+)?(?:async\s+)?(?:fn|struct|enum|trait)\s+([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE
)


def is_secret_file(name: str) -> bool:
    return any(pat.search(name) for pat in SECRET_PATTERNS)


def extract_python_symbols(content: str) -> tuple[list[dict[str, Any]], list[str]]:
    symbols: list[dict[str, Any]] = []
    imports: list[str] = []
    try:
        tree = ast.parse(content)
    except SyntaxError:
        return symbols, imports

    for node in tree.body:
        if isinstance(node, ast.Import):
            for alias in node.names:
                imports.append(alias.name)
        elif isinstance(node, ast.ImportFrom) and node.module:
            imports.append(node.module)
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            symbols.append(
                {
                    "kind": "function",
                    "name": node.name,
                    "start_line": node.lineno,
                    "end_line": getattr(node, "end_lineno", node.lineno),
                }
            )
        elif isinstance(node, ast.ClassDef):
            symbols.append(
                {
                    "kind": "class",
                    "name": node.name,
                    "start_line": node.lineno,
                    "end_line": getattr(node, "end_lineno", node.lineno),
                }
            )
            for item in node.body:
                if isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    symbols.append(
                        {
                            "kind": "method",
                            "name": f"{node.name}.{item.name}",
                            "start_line": item.lineno,
                            "end_line": getattr(item, "end_lineno", item.lineno),
                        }
                    )
    return symbols, imports


def extract_regex_symbols(content: str, ext: str) -> list[dict[str, Any]]:
    pat = (
        JS_TS_DEF_RE
        if ext in {".ts", ".tsx", ".js", ".jsx"}
        else (GO_DEF_RE if ext == ".go" else (RUST_DEF_RE if ext == ".rs" else JS_TS_DEF_RE))
    )
    symbols = []
    for m in pat.finditer(content):
        line_no = content.count("\n", 0, m.start()) + 1
        symbols.append(
            {"kind": "symbol", "name": m.group(1), "start_line": line_no, "end_line": line_no}
        )
    return symbols


def scan_repo(repo_path: Path, depth_cap: int, file_cap: int, byte_cap: int) -> dict[str, Any]:
    repo_path = repo_path.resolve()
    queue: deque[tuple[Path, int]] = deque([(repo_path, 0)])

    files_scanned: list[dict[str, Any]] = []
    canonical_docs: list[dict[str, str]] = []
    test_files: list[str] = []
    open_questions: list[str] = []
    lang_counts: Counter[str] = Counter()
    inbound_refs: Counter[str] = Counter()
    all_imports_by_file: dict[str, list[str]] = {}

    bytes_read = 0
    truncated = False

    while queue:
        current_dir, depth = queue.popleft()
        try:
            entries = sorted(current_dir.iterdir(), key=lambda p: (not p.is_dir(), p.name.lower()))
        except OSError:
            continue

        for entry in entries:
            name = entry.name
            rel = str(entry.relative_to(repo_path))

            if entry.is_dir():
                if name in IGNORE_DIRS or name.startswith("."):
                    continue
                if depth + 1 > depth_cap:
                    truncated = True
                    open_questions.append(
                        f"Directory '{rel}/' exceeded depth_cap={depth_cap}; unread."
                    )
                    continue
                queue.append((entry, depth + 1))
                continue

            if is_secret_file(name):
                continue

            if name in DOC_NAMES or rel.startswith("docs/adr/"):
                role = "claim_to_verify" if name == "README.md" else "canonical_doc"
                canonical_docs.append({"path": rel, "role": role})
                continue

            ext = entry.suffix.lower()
            if ext not in CODE_EXTS:
                continue

            if len(files_scanned) >= file_cap:
                truncated = True
                open_questions.append(f"File '{rel}' skipped due to file_cap={file_cap}; unread.")
                continue

            try:
                size = entry.stat().st_size
            except OSError:
                continue

            if bytes_read + size > byte_cap:
                truncated = True
                open_questions.append(
                    f"File '{rel}' ({size} bytes) skipped due to byte_cap={byte_cap}; unread."
                )
                continue

            try:
                text = entry.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue

            bytes_read += size
            lang_counts[ext] += 1

            is_test = ("test" in name.lower()) or rel.startswith("tests/") or "/tests/" in rel
            if is_test:
                test_files.append(rel)

            imports: list[str] = []
            if ext == ".py":
                symbols, imports = extract_python_symbols(text)
            else:
                symbols = extract_regex_symbols(text, ext)

            all_imports_by_file[rel] = imports
            files_scanned.append(
                {
                    "path": rel,
                    "lines": text.count("\n") + 1,
                    "bytes": size,
                    "is_test": is_test,
                    "symbols": symbols,
                }
            )

    # Compute simple inbound reference centrality across scanned files
    module_index: dict[str, str] = {}
    for f in files_scanned:
        mod = f["path"].replace("/", ".").rsplit(".", 1)[0]
        module_index[mod] = f["path"]
        module_index[Path(f["path"]).stem] = f["path"]

    for src_file, imps in all_imports_by_file.items():
        for imp in imps:
            target = module_index.get(imp) or module_index.get(imp.split(".")[-1])
            if target and target != src_file:
                inbound_refs[target] += 1

    for f in files_scanned:
        f["inbound_refs"] = inbound_refs.get(f["path"], 0)

    ranked_core = sorted(
        [f for f in files_scanned if not f["is_test"]],
        key=lambda x: (-x["inbound_refs"], x["path"]),
    )

    entry_candidates = [
        f["path"]
        for f in files_scanned
        if not f["is_test"]
        and Path(f["path"]).stem in {"app", "main", "index", "server", "cli", "gateway"}
    ]

    return {
        "repo_root": str(repo_path),
        "budgets": {
            "depth_cap": depth_cap,
            "file_cap": file_cap,
            "byte_cap": byte_cap,
            "files_read": len(files_scanned),
            "bytes_read": bytes_read,
            "truncated": truncated,
        },
        "languages": dict(lang_counts),
        "entry_candidates": entry_candidates,
        "canonical_docs": canonical_docs,
        "test_files": test_files,
        "core_files_by_centrality": ranked_core,
        "open_questions": open_questions[:20],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Read-only budgeted repository map scanner.")
    parser.add_argument("repo_path", help="Path to target repository")
    parser.add_argument("--depth", type=int, default=3, help="Max directory traversal depth")
    parser.add_argument("--file-cap", type=int, default=30, help="Max code files to read")
    parser.add_argument("--byte-cap", type=int, default=204800, help="Max total bytes to read")
    args = parser.parse_args()

    result = scan_repo(Path(args.repo_path), args.depth, args.file_cap, args.byte_cap)
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
