import { build } from 'esbuild';
import { mkdir, rm } from 'node:fs/promises';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
const root = fileURLToPath(new URL('..', import.meta.url));
const cache = resolve(root, 'node_modules/.cache/rutto-auth-flow');
await mkdir(cache, { recursive: true });
try {
  const outfile = resolve(cache, 'auth-flow.test.mjs');
  await build({ absWorkingDir: root, entryPoints: ['tests/auth-flow.test.ts'], outfile,
    bundle: true, packages: 'external', platform: 'node', format: 'esm', target: 'node24',
    tsconfig: 'tsconfig.json', logLevel: 'warning' });
  const result = spawnSync(process.execPath, ['--test', outfile], { stdio: 'inherit', cwd: root });
  process.exitCode = result.status ?? 1;
} finally {
  await rm(cache, { recursive: true, force: true });
}
