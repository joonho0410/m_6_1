#!/usr/bin/env bash
# DB를 새로 만들고 스키마 → 샘플 데이터 → 쿼리를 순서대로 실행한 뒤,
# 쿼리별 실행 결과를 results/Qxx.txt 로 저장한다.
set -euo pipefail
cd "$(dirname "$0")"

DB=library.db
rm -f "$DB"
sqlite3 "$DB" < 01_schema.sql
sqlite3 "$DB" < 02_data.sql

rm -rf results && mkdir results

# 03_queries.sql 을 "-- [Qxx]" 표시 기준으로 잘라 하나씩 실행한다.
python3 - "$DB" <<'PY'
import re, subprocess, sys
db = sys.argv[1]
text = open("03_queries.sql", encoding="utf-8").read()
parts = re.split(r"(?m)^(?=-- \[Q\d+\])", text)[1:]
for part in parts:
    # 다음 섹션 구분선(=====) 앞까지만 해당 쿼리로 본다.
    block = re.split(r"(?m)^-- =+$", part)[0].strip()
    qid = re.match(r"-- \[(Q\d+)\]", block).group(1)
    out = subprocess.run(
        ["sqlite3", "-header", "-box", db],
        input="PRAGMA foreign_keys = ON;\n" + block + "\n",
        capture_output=True, text=True,
    )
    with open(f"results/{qid}.txt", "w", encoding="utf-8") as f:
        f.write(block + "\n\n-- 실행 결과\n" + out.stdout + out.stderr)
    print(f"{qid} done" + (" (ERROR)" if out.stderr else ""))
PY
