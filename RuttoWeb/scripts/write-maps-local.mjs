import { chmod, readFile, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDirectory = dirname(fileURLToPath(import.meta.url));
const projectDirectory = resolve(scriptDirectory, '..');
const secretsPath = resolve(projectDirectory, '../.secrets/Credenciales.env');
const outputPath = resolve(projectDirectory, 'src/environments/maps-local.ts');
let secretContent = '';
try {
  secretContent = await readFile(secretsPath, 'utf8');
} catch (error) {
  if (error?.code !== 'ENOENT') throw error;
}
const lines = secretContent.split(/\r?\n/);
const markerIndex = lines.findIndex((line) => line.trim().replace(/^#+\s*/, '').trim().toUpperCase() === 'ID GOOGLEMAPS');
const candidate = markerIndex < 0
  ? ''
  : lines.slice(markerIndex + 1).map((line) => line.trim()).find((line) => line && !line.startsWith('#')) ?? '';
const key = /^AIza[A-Za-z0-9_-]{20,}$/.test(candidate) ? candidate : '';

await writeFile(outputPath, `// Generated locally from SECRET. Do not commit.\nexport const mapsBrowserKey = ${JSON.stringify(key)};\n`, { mode: 0o600 });
await chmod(outputPath, 0o600);
console.log(key ? 'Configuración local de Google Maps preparada.' : 'Clave de Google Maps no configurada; la captura manual seguirá disponible.');
