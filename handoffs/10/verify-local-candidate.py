#!/usr/bin/env python3
"""Verifica la candidata local SPEC010 sin acceder a servicios ni secretos."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "handoffs/10/LOCAL_CANDIDATE.json"
FILES = [
    "handoffs/10/api/SPEC010-api.patch",
    "handoffs/10/api/BASELINE-SHA256.txt",
    "db/migrations/003_rutto_user_company_applications.up.sql",
    "db/migrations/003_rutto_user_company_applications.down.sql",
    "db/procedures/rutto/multiempresa/010_access.sql",
    "db/procedures/rutto/multiempresa/011_operator_accounts.sql",
    "db/procedures/rutto/multiempresa/rollback-baseline.sql",
    "db/procedures/rutto/multiempresa/rollback-new-objects.sql",
    "handoffs/10/sql-screen-permission-smoke-rollback.sql",
    "handoffs/10/sql-runner/Program.cs",
    "handoffs/10/sql-runner/SqlSmoke.csproj",
    "handoffs/10/prepare-sql-staging.py",
    "RuttoWeb/src/app/core/auth/auth-session.service.ts",
    "RuttoWeb/src/app/core/auth/auth.models.ts",
    "RuttoWeb/src/app/core/auth/session.guard.ts",
    "RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts",
    "RuttoWeb/src/app/core/shell/rutto-shell-state.service.ts",
    "RuttoWeb/src/app/features/auth/cover/login/login.component.html",
    "RuttoWeb/src/app/features/auth/cover/login/login.component.ts",
    "RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.html",
    "RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.ts",
    "RuttoWeb/src/app/features/principal/principal.component.html",
]
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
def directory_digest(path):
    files = sorted(p for p in path.rglob("*") if p.is_file())
    if not files:
        raise SystemExit("Falta build Angular local.")
    entries = "".join(f"{digest(p)}  {p.relative_to(path).as_posix()}\n" for p in files)
    return hashlib.sha256(entries.encode()).hexdigest()

parser = argparse.ArgumentParser()
parser.add_argument("--record", action="store_true")
parser.add_argument("--dll", type=Path, help="DLL Release local opcional")
args = parser.parse_args()
current = {
    "spec": "SPEC010",
    "scope": "local parcial; sin activación",
    "files": {name: digest(ROOT / name) for name in FILES},
    "angularBuildTreeSha256": directory_digest(ROOT / "RuttoWeb/dist/angular/browser"),
}
if args.record:
    if not args.dll:
        raise SystemExit("Se requiere --dll para registrar el build API.")
    current["apiReleaseSha256"] = digest(args.dll)
    MANIFEST.write_text(json.dumps(current, indent=2, ensure_ascii=False) + "\n")
    print("Manifiesto local registrado.")
else:
    expected = json.loads(MANIFEST.read_text())
    for key, value in current.items():
        if expected.get(key) != value:
            raise SystemExit("Diferencia en " + key)
    if args.dll and expected["apiReleaseSha256"] != digest(args.dll):
        raise SystemExit("Diferencia en DLL API.")
    print("Hashes locales verificados" + (" con DLL." if args.dll else "; DLL no comprobada."))
