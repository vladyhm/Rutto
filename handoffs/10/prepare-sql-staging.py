#!/usr/bin/env python3
"""Prepara archivos SQL para el runner local. No se conecta a la DB."""
import argparse
import shutil
from pathlib import Path

root = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("mode", choices=["smoke", "reversal"])
parser.add_argument("output", type=Path)
args = parser.parse_args()
out = args.output.resolve()
if out.exists() and any(out.iterdir()):
    raise SystemExit("El directorio de salida debe estar vacío.")
out.mkdir(parents=True, exist_ok=True)
files = {
    "001-migration.sql": "db/migrations/003_rutto_user_company_applications.up.sql",
    "010-access.sql": "db/procedures/rutto/multiempresa/010_access.sql",
    "011-operators.sql": "db/procedures/rutto/multiempresa/011_operator_accounts.sql",
}
if args.mode == "smoke":
    files["099-smoke.sql"] = "handoffs/10/sql-screen-permission-smoke-rollback.sql"
else:
    files.update({
        "099-reversal-baseline.sql": "db/procedures/rutto/multiempresa/rollback-baseline.sql",
        "100-reversal-new.sql": "db/procedures/rutto/multiempresa/rollback-new-objects.sql",
        "101-reversal-migration.sql": "db/migrations/003_rutto_user_company_applications.down.sql",
    })
for dest, source in files.items():
    shutil.copyfile(root / source, out / dest)
print("Archivos preparados:", len(files))
