#!/usr/bin/env python3
import argparse
import os
import re
import sqlite3
from pathlib import Path


EXCLUDED_DIRS = {".git", ".brain-cache"}
SPECIAL_FILES = {
    "bugs.md": "bugs",
    "patterns.md": "patterns",
    "mistakes.md": "mistakes",
    "inbox.md": "inbox",
    "index.md": "index",
    "README.md": "readme",
}


def iter_markdown(brain_dir: Path):
    for root, dirs, files in os.walk(brain_dir):
        dirs[:] = [d for d in dirs if d not in EXCLUDED_DIRS]
        for name in files:
            if name.endswith(".md"):
                yield Path(root) / name


def classify(path: str) -> tuple[str, str]:
    parts = path.split("/")
    project = parts[0] if len(parts) > 1 else ""
    name = parts[-1]
    if project and name == f"{project}项目记忆.md":
        return project, "main"
    if "/decisions/" in f"/{path}":
        return project, "decision"
    if "/runbooks/" in f"/{path}":
        return project, "runbook"
    if "/conversations/" in f"/{path}":
        return project, "conversation"
    return project, SPECIAL_FILES.get(name, "note")


def title_of(content: str, fallback: str) -> str:
    for line in content.splitlines():
        stripped = line.strip()
        if stripped.startswith("#"):
            return stripped.lstrip("#").strip() or fallback
    return fallback


def init_db(conn: sqlite3.Connection):
    conn.executescript(
        """
        DROP TABLE IF EXISTS docs;
        DROP TABLE IF EXISTS docs_fts;
        CREATE TABLE docs (
          path TEXT PRIMARY KEY,
          project TEXT NOT NULL,
          kind TEXT NOT NULL,
          title TEXT NOT NULL,
          mtime REAL NOT NULL,
          size INTEGER NOT NULL,
          content TEXT NOT NULL
        );
        CREATE VIRTUAL TABLE docs_fts USING fts5(
          path UNINDEXED,
          title,
          content,
          tokenize='unicode61'
        );
        """
    )


def rebuild(brain_dir: Path, db_path: Path) -> int:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(db_path)
    init_db(conn)
    count = 0
    for file in iter_markdown(brain_dir):
        rel = file.relative_to(brain_dir).as_posix()
        try:
            content = file.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            content = file.read_text(encoding="utf-8", errors="replace")
        stat = file.stat()
        project, kind = classify(rel)
        title = title_of(content, file.name)
        conn.execute(
            "INSERT INTO docs(path, project, kind, title, mtime, size, content) VALUES (?, ?, ?, ?, ?, ?, ?)",
            (rel, project, kind, title, stat.st_mtime, stat.st_size, content),
        )
        conn.execute(
            "INSERT INTO docs_fts(path, title, content) VALUES (?, ?, ?)",
            (rel, title, content),
        )
        count += 1
    conn.commit()
    conn.close()
    return count


def fts_query(raw: str) -> str:
    terms = re.findall(r"[\w\u4e00-\u9fff]+", raw, flags=re.UNICODE)
    return " ".join(terms) if terms else raw


def kind_boost(kind: str) -> int:
    return {
        "main": 120,
        "decision": 90,
        "runbook": 80,
        "bugs": 70,
        "patterns": 65,
        "mistakes": 60,
        "index": 55,
        "readme": 35,
        "note": 10,
        "inbox": -10,
        "conversation": -35,
    }.get(kind, 0)


def snippet(content: str, query: str) -> tuple[int, str]:
    terms = [t.lower() for t in re.findall(r"[\w\u4e00-\u9fff]+", query, flags=re.UNICODE)]
    lines = content.splitlines()
    for idx, line in enumerate(lines, start=1):
        lower = line.lower()
        if any(term in lower for term in terms):
            return idx, re.sub(r"^[-*]\s+", "", line.strip())
    return 1, (re.sub(r"^[-*]\s+", "", lines[0].strip()) if lines else "")


def search(brain_dir: Path, db_path: Path, query: str, project: str, limit: int):
    del brain_dir
    conn = sqlite3.connect(db_path)
    conn.row_factory = sqlite3.Row
    expr = fts_query(query)
    try:
        rows = conn.execute(
            """
            SELECT d.*, bm25(docs_fts) AS distance
            FROM docs_fts
            JOIN docs d ON d.path = docs_fts.path
            WHERE docs_fts MATCH ?
            """,
            (expr,),
        ).fetchall()
    except sqlite3.OperationalError:
        like = f"%{query}%"
        rows = conn.execute(
            """
            SELECT d.*, 0.0 AS distance
            FROM docs d
            WHERE d.title LIKE ? OR d.content LIKE ?
            """,
            (like, like),
        ).fetchall()
    conn.close()

    scored = []
    for row in rows:
        boost = kind_boost(row["kind"])
        if project and row["project"] == project:
            boost += 100
        score = boost - float(row["distance"])
        line_no, excerpt = snippet(row["content"], query)
        scored.append((score, row, line_no, excerpt))

    scored.sort(key=lambda item: (-item[0], item[1]["path"]))
    for rank, (score, row, line_no, excerpt) in enumerate(scored[:limit], start=1):
        print(
            f"[rank={rank} score={score:.2f} kind={row['kind']} project={row['project']}] "
            f"{row['path']}:{line_no}"
        )
        print(f"- {excerpt}")


def main():
    parser = argparse.ArgumentParser(description="Build and query the brain-memory SQLite FTS index.")
    sub = parser.add_subparsers(dest="command", required=True)

    rebuild_p = sub.add_parser("rebuild")
    rebuild_p.add_argument("--brain-dir", required=True)
    rebuild_p.add_argument("--db", required=True)

    search_p = sub.add_parser("search")
    search_p.add_argument("--brain-dir", required=True)
    search_p.add_argument("--db", required=True)
    search_p.add_argument("--project", default="")
    search_p.add_argument("--limit", type=int, default=20)
    search_p.add_argument("query")

    args = parser.parse_args()
    brain_dir = Path(args.brain_dir).resolve()
    db_path = Path(args.db).resolve()

    if args.command == "rebuild":
        count = rebuild(brain_dir, db_path)
        print(f"Indexed markdown files: {count}")
        print(f"Index database: {db_path}")
    else:
        search(brain_dir, db_path, args.query, args.project, args.limit)


if __name__ == "__main__":
    main()
