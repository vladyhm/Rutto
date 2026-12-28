const returnPaths = new Set([
  '/principal',
  '/catalogos/operadores-unidades',
  '/catalogos/ubicaciones-rutas',
  '/operacion/programacion-viajes',
  '/operacion/jornadas-eventos',
]);

export function safeReturnUrl(value: string | null): string {
  if (!value || !value.startsWith('/') || value.startsWith('//') || value.includes('\\')) return '/principal';
  const path = value.split(/[?#]/, 1)[0];
  return returnPaths.has(path) ? value : '/principal';
}
