import '@angular/compiler';
import { strict as assert } from 'node:assert';
import { test, beforeEach, afterEach } from 'node:test';
import { setImmediate } from 'node:timers/promises';
import type { HttpClient } from '@angular/common/http';
import type { Router } from '@angular/router';
import { Injector, runInInjectionContext } from '@angular/core';
import { Router as RouterToken, type ActivatedRouteSnapshot, type RouterStateSnapshot } from '@angular/router';
import { of, Subject, throwError } from 'rxjs';
import { AuthSessionService } from '../src/app/core/auth/auth-session.service';
import { GoogleIdentityService, GoogleSignInError } from '../src/app/core/auth/google-identity.service';
import { requireRuttoSession } from '../src/app/core/auth/session.guard';
import { RuttoShellStateService } from '../src/app/core/shell/rutto-shell-state.service';
import { environment } from '../src/environments/environment';

class MemoryStorage {
  private values = new Map<string, string>();
  getItem(key: string) { return this.values.get(key) ?? null; }
  setItem(key: string, value: string) { this.values.set(key, value); }
  removeItem(key: string) { this.values.delete(key); }
}
class FakeHttp {
  calls: { url: string; body: Record<string, unknown> }[] = [];
  responses: unknown[] = [];
  post(url: string, body: Record<string, unknown>) {
    this.calls.push({ url, body });
    assert.ok(this.responses.length, 'Unexpected HTTP request ' + url);
    const response = this.responses.shift();
    return response instanceof Subject ? response : response instanceof Error ? throwError(() => response) : of(response);
  }
}
const browser = {
  localStorage: new MemoryStorage(), sessionStorage: new MemoryStorage(),
  setTimeout: () => 1, clearTimeout: () => undefined,
  google: undefined as unknown,
};
const originalWindow = globalThis.window;
let http: FakeHttp;
let auth: AuthSessionService;
const router = { navigateByUrl: async () => true } as unknown as Router;
const token = 'x.' + Buffer.from(JSON.stringify({ exp: Math.floor(Date.now()/1000) + 3600 })).toString('base64url') + '.x';
const session = (overrides = {}) => ({
  accessToken: token, refreshToken: 'synthetic-refresh-1',
  user: { id: 'synthetic-user', userName: 'test' }, applicationCode: 'RUTTO',
  companyId: 'company-a', roles: ['Administrador'], ...overrides,
});
const selection = {
  requiresCompanySelection: true, selectionToken: 'synthetic-selection',
  companies: [{ id: 'company-a', name: 'A' }, { id: 'company-b', name: 'B' }],
};
beforeEach(() => {
  browser.localStorage = new MemoryStorage(); browser.sessionStorage = new MemoryStorage(); browser.google = undefined;
  Object.defineProperty(globalThis, 'window', { configurable: true, value: browser });
  http = new FakeHttp();
  auth = new AuthSessionService(http as unknown as HttpClient, router);
});
afterEach(() => Object.defineProperty(globalThis, 'window', { configurable: true, value: originalWindow }));

test('Google challenge, nonce, callback and company selection use only doubles', async () => {
  let callback: ((response: { credential?: string }) => void) | undefined;
  let initialized: { client_id: string; nonce: string } | undefined;
  let rendered = false, cleared = false, authenticated = 0;
  browser.google = { accounts: { id: {
    initialize: (options: { client_id: string; nonce: string; callback: typeof callback }) => {
      initialized = options; callback = options.callback;
    },
    renderButton: () => { rendered = true; }, cancel: () => undefined,
  } } };
  http.responses.push({ nonce: 'synthetic-nonce' }, selection, session({ companyId: 'company-b' }));
  const service = new GoogleIdentityService(auth);
  const host = { replaceChildren: () => { cleared = true; } } as unknown as HTMLElement;
  const errors: unknown[] = [];
  await service.prepareButton(host, () => true, () => { authenticated++; }, e => errors.push(e));
  assert.equal(initialized?.client_id, environment.googleClientId);
  assert.equal(initialized?.nonce, 'synthetic-nonce');
  assert.ok(rendered && cleared && callback);
  callback({ credential: 'synthetic-credential' });
  await setImmediate();
  assert.equal(authenticated, 1); assert.deepEqual(errors, []);
  assert.equal(auth.session(), null);
  assert.equal(auth.companySelection()?.selectionToken, selection.selectionToken);
  const { firstValueFrom } = await import('rxjs');
  await firstValueFrom(auth.selectCompany('company-b'));
  assert.equal(auth.session()?.companyId, 'company-b');
  assert.equal(auth.companySelection(), null);
  assert.equal(browser.localStorage.getItem('rutto.auth.refresh'), 'synthetic-refresh-1');
  assert.deepEqual(http.calls.map(c => c.url.split('/').slice(-2).join('/')), ['google/challenge','login/google','login/company']);
  assert.deepEqual(http.calls[1].body, { credential: 'synthetic-credential', applicationCode: 'RUTTO' });
  assert.deepEqual(http.calls[2].body, { selectionToken: 'synthetic-selection', companyId: 'company-b' });
});

test('missing Google credential does not send login', async () => {
  let callback: ((response: { credential?: string }) => void) | undefined;
  browser.google = { accounts: { id: {
    initialize: (o: { callback: typeof callback }) => { callback = o.callback; },
    renderButton: () => undefined, cancel: () => undefined,
  } } };
  http.responses.push({ nonce: 'synthetic-nonce' });
  const errors: unknown[] = [];
  await new GoogleIdentityService(auth).prepareButton({ replaceChildren: () => undefined } as unknown as HTMLElement,
    () => false, () => assert.fail(), e => errors.push(e));
  callback?.({});
  assert.equal(http.calls.length, 1);
  assert.ok(errors[0] instanceof GoogleSignInError);
});

test('invalid company selection never creates a session', async () => {
  const { firstValueFrom } = await import('rxjs');
  http.responses.push({ ...selection, companies: [selection.companies[0]] });
  await assert.rejects(firstValueFrom(auth.loginWithGoogle('synthetic', false)), /INVALID_COMPANY_SELECTION/);
  assert.equal(auth.session(), null);
  assert.equal(auth.companySelection(), null);
});

test('refresh coalesces requests, rotates token and retains tab-only storage', async () => {
  const { firstValueFrom } = await import('rxjs');
  http.responses.push(session());
  await firstValueFrom(auth.loginWithGoogle('synthetic', false));
  assert.equal(browser.sessionStorage.getItem('rutto.auth.refresh.tab'), 'synthetic-refresh-1');
  const nearExpiry = 'x.' + Buffer.from(JSON.stringify({ exp: Math.floor(Date.now()/1000) + 10 })).toString('base64url') + '.x';
  http.responses.push(session({ accessToken: nearExpiry }));
  await firstValueFrom(auth.loginWithGoogle('synthetic', false));
  const pending = new Subject<unknown>(); http.responses.push(pending);
  const first = auth.restoreSession(), second = auth.restoreSession();
  assert.equal(first, second);
  pending.next(session({ refreshToken: 'synthetic-refresh-2' })); pending.complete();
  assert.equal(await first, true);
  assert.equal(browser.sessionStorage.getItem('rutto.auth.refresh.tab'), 'synthetic-refresh-2');
  assert.equal(browser.localStorage.getItem('rutto.auth.refresh'), null);
  assert.equal(http.calls.filter(c => c.url.endsWith('/refresh')).length, 1);
  assert.deepEqual(http.calls.at(-1)?.body, { refreshToken: 'synthetic-refresh-1', applicationCode: 'RUTTO' });
});

test('failed refresh clears session and storage', async () => {
  const { firstValueFrom } = await import('rxjs');
  const nearExpiry = 'x.' + Buffer.from(JSON.stringify({ exp: Math.floor(Date.now()/1000) + 10 })).toString('base64url') + '.x';
  http.responses.push(session({ accessToken: nearExpiry }), new Error('synthetic failure'));
  await firstValueFrom(auth.loginWithGoogle('synthetic', true));
  assert.equal(await auth.restoreSession(), false);
  assert.equal(auth.session(), null);
  assert.equal(browser.localStorage.getItem('rutto.auth.refresh'), null);
});

test('rejects an unauthorized role and revokes its token', async () => {
  const { firstValueFrom } = await import('rxjs');
  http.responses.push(session({ roles: ['Operador'] }), {});
  await assert.rejects(firstValueFrom(auth.loginWithGoogle('synthetic', false)), /ROLE_NOT_AUTHORIZED/);
  assert.equal(auth.session(), null);
  assert.ok(http.calls[1].url.endsWith('/logout'));
});

test('a late login cannot replace a newer session', async () => {
  const { firstValueFrom } = await import('rxjs');
  const pending = new Subject<unknown>();
  http.responses.push(pending, session({ companyId: 'company-b' }), {});
  const old = firstValueFrom(auth.loginWithGoogle('old-synthetic', false));
  await firstValueFrom(auth.loginWithGoogle('new-synthetic', false));
  pending.next(session({ refreshToken: 'superseded-refresh' })); pending.complete(); await old;
  assert.equal(auth.session()?.companyId, 'company-b');
  assert.equal(browser.sessionStorage.getItem('rutto.auth.refresh.tab'), 'synthetic-refresh-1');
  const revocations = http.calls.filter(c => c.url.endsWith('/logout'));
  assert.equal(revocations.length, 1);
  assert.deepEqual(revocations[0].body, { refreshToken: 'superseded-refresh', applicationCode: 'RUTTO' });
});

test('a superseded company selection does not replace the current session', async () => {
  const { firstValueFrom } = await import('rxjs');
  const pending = new Subject<unknown>();
  http.responses.push(pending, session({ companyId: 'company-b' }));
  const old = firstValueFrom(auth.loginWithGoogle('old-synthetic', false));
  await firstValueFrom(auth.loginWithGoogle('new-synthetic', false));
  pending.next(selection); pending.complete(); await old;
  assert.equal(auth.session()?.companyId, 'company-b');
  assert.equal(auth.companySelection(), null);
  assert.equal(http.calls.filter(c => c.url.endsWith('/logout')).length, 0);
});

test('a late company response cannot erase a newer selection and revokes only its token', async () => {
  const { firstValueFrom } = await import('rxjs');
  const pending = new Subject<unknown>();
  const newerSelection = { ...selection, selectionToken: 'new-selection' };
  http.responses.push(selection, pending, newerSelection, {});
  await firstValueFrom(auth.loginWithGoogle('first-synthetic', false));
  const old = firstValueFrom(auth.selectCompany('company-a'));
  await firstValueFrom(auth.loginWithGoogle('second-synthetic', true));
  pending.next(session({ refreshToken: 'old-selection-refresh' })); pending.complete();
  await assert.rejects(old, /COMPANY_SELECTION_SUPERSEDED/);
  assert.equal(auth.companySelection()?.selectionToken, 'new-selection');
  assert.equal(auth.session(), null);
  assert.deepEqual(http.calls.at(-1)?.body, { refreshToken: 'old-selection-refresh', applicationCode: 'RUTTO' });
  assert.ok(http.calls.at(-1)?.url.endsWith('/logout'));
});

test('cancelling an in-flight selection does not restore a session', async () => {
  const { firstValueFrom } = await import('rxjs');
  const pending = new Subject<unknown>();
  http.responses.push(selection, pending, {});
  await firstValueFrom(auth.loginWithGoogle('synthetic', false));
  const old = firstValueFrom(auth.selectCompany('company-a'));
  auth.cancelCompanySelection();
  pending.next(session({ refreshToken: 'cancelled-selection-refresh' })); pending.complete();
  await assert.rejects(old, /COMPANY_SELECTION_SUPERSEDED/);
  assert.equal(auth.session(), null);
  assert.equal(auth.companySelection(), null);
  assert.equal(browser.sessionStorage.getItem('rutto.auth.refresh.tab'), null);
  assert.deepEqual(http.calls.at(-1)?.body, { refreshToken: 'cancelled-selection-refresh', applicationCode: 'RUTTO' });
});

test('a late selection cannot replace or revoke a newer authenticated session', async () => {
  const { firstValueFrom } = await import('rxjs');
  const pending = new Subject<unknown>();
  http.responses.push(selection, pending, session({ companyId: 'company-b', refreshToken: 'new-refresh' }), {});
  await firstValueFrom(auth.loginWithGoogle('first-synthetic', false));
  const old = firstValueFrom(auth.selectCompany('company-a'));
  auth.cancelCompanySelection();
  await firstValueFrom(auth.loginWithGoogle('second-synthetic', true));
  pending.next(session({ refreshToken: 'old-refresh' })); pending.complete();
  await assert.rejects(old, /COMPANY_SELECTION_SUPERSEDED/);
  assert.equal(auth.session()?.companyId, 'company-b');
  assert.equal(browser.localStorage.getItem('rutto.auth.refresh'), 'new-refresh');
  const revocations = http.calls.filter(c => c.url.endsWith('/logout'));
  assert.equal(revocations.length, 1);
  assert.deepEqual(revocations[0].body, { refreshToken: 'old-refresh', applicationCode: 'RUTTO' });
});

test('a superseded response sharing the active token never revokes that token', async () => {
  const { firstValueFrom } = await import('rxjs');
  const pending = new Subject<unknown>();
  http.responses.push(selection, pending, session({ companyId: 'company-b', refreshToken: 'shared-refresh' }));
  await firstValueFrom(auth.loginWithGoogle('first-synthetic', false));
  const old = firstValueFrom(auth.selectCompany('company-a'));
  await firstValueFrom(auth.loginWithGoogle('second-synthetic', true));
  pending.next(session({ refreshToken: 'shared-refresh' })); pending.complete();
  await assert.rejects(old, /COMPANY_SELECTION_SUPERSEDED/);
  assert.equal(auth.session()?.companyId, 'company-b');
  assert.equal(http.calls.filter(c => c.url.endsWith('/logout')).length, 0);
});

test('rejects a session from another application', async () => {
  const { firstValueFrom } = await import('rxjs');
  http.responses.push(session({ applicationCode: 'RUTTOAPP' }));
  await assert.rejects(firstValueFrom(auth.loginWithGoogle('synthetic', false)), /sesión RUTTO incompleta/);
  assert.equal(auth.session(), null);
  assert.equal(browser.sessionStorage.getItem('rutto.auth.refresh.tab'), null);
});

test('operator navigation preserves existing administrator access and screen permission', async () => {
  const denied = {};
  const routerDouble = { createUrlTree: () => denied } as unknown as Router;
  for (const [roles, permission, expected] of [
    [['Administrador'], false, true],
    [['Administrador'], true, true],
    [[], true, true],
    [[], false, false],
  ] as const) {
    const authDouble = { restoreSession: async () => true,
      session: () => ({ roles, canManageOperatorLinks: permission }) };
    const shell = new RuttoShellStateService(authDouble as unknown as AuthSessionService, routerDouble);
    const injector = Injector.create({ providers: [
      { provide: AuthSessionService, useValue: authDouble },
      { provide: RouterToken, useValue: routerDouble },
    ] });
    const route = { routeConfig: { path: 'catalogos/operadores-unidades' } } as ActivatedRouteSnapshot;
    const result = await runInInjectionContext(injector, () =>
      requireRuttoSession(route, {} as RouterStateSnapshot));
    assert.equal(shell.canAccessOperators(), expected);
    assert.equal(result, expected ? true : denied);
    assert.equal(shell.canEditCatalog(), roles.some(role => role === 'Administrador'));
  }
});
