import { HttpClient } from '@angular/common/http';
import { Injectable, computed, signal } from '@angular/core';
import { Router } from '@angular/router';
import { firstValueFrom, Observable, catchError, map, of, tap, throwError } from 'rxjs';

import { environment } from '../../../environments/environment';
import {
  AuthResponse,
  CredentialsRequest,
  CompanySelection,
  GoogleChallengeResponse,
  GoogleLoginRequest,
  RefreshRequest,
  RUTTO_APPLICATION_CODE,
  RuttoRole,
  RuttoSession,
} from './auth.models';

const REMEMBERED_REFRESH_KEY = 'rutto.auth.refresh';
const TAB_REFRESH_KEY = 'rutto.auth.refresh.tab';

@Injectable({ providedIn: 'root' })
export class AuthSessionService {
  private readonly authUrl = environment.authApiBaseUrl;
  private readonly sessionState = signal<RuttoSession | null>(null);
  private memoryRefreshToken: string | null = null;
  private refreshPromise: { generation: number; promise: Promise<boolean> } | null = null;
  private sessionGeneration = 0;
  private refreshTimer: number | null = null;
  private rememberRefreshToken = false;

  private readonly selectionState = signal<CompanySelection | null>(null);
  private selectionRemember = false;
  readonly companySelection = this.selectionState.asReadonly();
  readonly session = this.sessionState.asReadonly();
  readonly isAuthenticated = computed(() => this.sessionState() !== null);

  constructor(
    private readonly http: HttpClient,
    private readonly router: Router,
  ) {}

  loginWithCredentials(request: Omit<CredentialsRequest, 'applicationCode'>, remember: boolean): Observable<void> {
    const generation = this.beginAuthenticationAttempt();
    return this.http
      .post<AuthResponse | CompanySelection>(`${this.authUrl}/login`, {
        ...request,
        applicationCode: RUTTO_APPLICATION_CODE,
      } satisfies CredentialsRequest)
      .pipe(
        tap((response) => this.acceptLoginResponse(response, remember, generation)),
        map(() => undefined),
        catchError((error: unknown) => {
          this.clearSessionIfCurrent(generation);
          return throwError(() => error);
        }),
      );
  }

  createGoogleChallenge(): Observable<GoogleChallengeResponse> {
    return this.http.post<GoogleChallengeResponse>(`${this.authUrl}/login/google/challenge`, {
      applicationCode: RUTTO_APPLICATION_CODE,
    });
  }

  loginWithGoogle(
    credential: string,
    remember: boolean,
    invitationCode?: string,
  ): Observable<void> {
    const generation = this.beginAuthenticationAttempt();
    const request: GoogleLoginRequest = {
      credential,
      applicationCode: RUTTO_APPLICATION_CODE,
      ...(invitationCode ? { invitationCode } : {}),
    };

    return this.http
      .post<AuthResponse | CompanySelection>(`${this.authUrl}/login/google`, request)
      .pipe(
        tap((response) => this.acceptLoginResponse(response, remember, generation)),
        map(() => undefined),
        catchError((error: unknown) => {
          this.clearSessionIfCurrent(generation);
          return throwError(() => error);
        }),
      );
  }

  selectCompany(companyId: string): Observable<void> {
    const selection = this.selectionState();
    if (!selection) return throwError(() => new Error('NO_COMPANY_SELECTION'));
    const generation = this.sessionGeneration;
    return this.http.post<AuthResponse>(`${this.authUrl}/login/company`, {
      selectionToken: selection.selectionToken, companyId,
    }).pipe(
      tap(response => {
        if (generation !== this.sessionGeneration || this.selectionState() !== selection) {
          this.revokeSupersededRefreshToken(response.refreshToken);
          throw new Error('COMPANY_SELECTION_SUPERSEDED');
        }
        this.storeResponse(response, this.selectionRemember, generation);
        this.selectionState.set(null);
      }),
      map(() => undefined),
    );
  }

  cancelCompanySelection(): void { this.selectionState.set(null); }

  private acceptLoginResponse(response: AuthResponse | CompanySelection, remember: boolean, generation: number): void {
    if (generation !== this.sessionGeneration) {
      // A superseded login may already have issued a refresh token.
      if ('refreshToken' in response) this.revokeSupersededRefreshToken(response.refreshToken);
      return;
    }
    if ('requiresCompanySelection' in response && response.requiresCompanySelection) {
      if (!response.selectionToken || !Array.isArray(response.companies) || response.companies.length < 2)
        throw new Error('INVALID_COMPANY_SELECTION');
      this.selectionRemember = remember;
      this.selectionState.set(response);
      return;
    }
    this.storeResponse(response as AuthResponse, remember, generation);
  }

  restoreSession(): Promise<boolean> {
    const activeSession = this.sessionState();
    if (activeSession && activeSession.expiresAt > Date.now() + 30_000) {
      return Promise.resolve(true);
    }
    if (this.refreshPromise?.generation === this.sessionGeneration) {
      return this.refreshPromise.promise;
    }

    const refreshToken = this.getCurrentRefreshToken();
    if (!refreshToken) return Promise.resolve(false);

    const remember = Boolean(this.getRememberedRefreshToken());
    return this.refreshCurrentSession(refreshToken, remember, this.sessionGeneration);
  }

  logout(): Observable<void> {
    const refreshToken = this.getCurrentRefreshToken();
    if (!refreshToken) {
      this.clearSession();
      return of(undefined);
    }

    const request: RefreshRequest = {
      refreshToken,
      applicationCode: RUTTO_APPLICATION_CODE,
    };

    return this.http.post<unknown>(`${this.authUrl}/logout`, request).pipe(
      map(() => undefined),
      catchError(() => of(undefined)),
      tap(() => this.clearSession()),
    );
  }

  getAccessToken(): string | null {
    return this.sessionState()?.accessToken ?? null;
  }

  private rotateRefreshToken(
    refreshToken: string,
    remember: boolean,
    generation: number,
  ): Observable<boolean> {
    const request: RefreshRequest = {
      refreshToken,
      applicationCode: RUTTO_APPLICATION_CODE,
    };

    return this.http.post<AuthResponse>(`${this.authUrl}/refresh`, request).pipe(
      tap((response) => this.storeResponse(response, remember, generation)),
      map(() => generation === this.sessionGeneration),
      catchError(() => {
        this.clearSessionIfCurrent(generation);
        return of(false);
      }),
    );
  }

  private refreshCurrentSession(
    refreshToken: string,
    remember: boolean,
    generation: number,
  ): Promise<boolean> {
    if (this.refreshPromise?.generation === generation) return this.refreshPromise.promise;

    const promise = firstValueFrom(
      this.rotateRefreshToken(refreshToken, remember, generation),
    ).finally(() => {
      if (this.refreshPromise?.promise === promise) this.refreshPromise = null;
    });
    this.refreshPromise = { generation, promise };
    return promise;
  }

  private storeResponse(response: AuthResponse, remember: boolean, generation: number): void {
    if (generation !== this.sessionGeneration) {
      // A superseded login can still mint a refresh token; revoke it without
      // allowing that late response to restore browser state.
      this.revokeSupersededRefreshToken(response.refreshToken);
      return;
    }

    const accessToken = response.accessToken ?? response.token;
    const expiresAt = accessToken ? this.readTokenExpiry(accessToken) : null;
    const hasAdministratorRole = (response.roles ?? []).some((role) => role.toLocaleLowerCase() === 'administrador');
    const roles: RuttoRole[] = hasAdministratorRole ? ['Administrador'] : [];

    if (!roles.includes('Administrador') && response.canManageOperatorLinks !== true) {
      this.revokeRefreshToken(response.refreshToken);
      this.clearSessionIfCurrent(generation);
      throw new Error('ROLE_NOT_AUTHORIZED');
    }

    if (
      !accessToken ||
      !expiresAt ||
      !response.refreshToken ||
      response.applicationCode !== RUTTO_APPLICATION_CODE ||
      !response.user?.id ||
      !response.companyId ||
      (!roles.length && response.canManageOperatorLinks !== true)
    ) {
      this.clearSessionIfCurrent(generation);
      throw new Error('La API devolvió una sesión RUTTO incompleta o no autorizada.');
    }

    const session: RuttoSession = {
      accessToken,
      expiresAt,
      user: response.user,
      applicationCode: RUTTO_APPLICATION_CODE,
      roles,
      companyId: response.companyId,
      canManageOperatorLinks: response.canManageOperatorLinks === true,
    };

    this.sessionState.set(session);
    this.memoryRefreshToken = response.refreshToken;
    this.rememberRefreshToken = remember;
    if (remember) {
      window.localStorage.setItem(REMEMBERED_REFRESH_KEY, response.refreshToken);
      window.sessionStorage.removeItem(TAB_REFRESH_KEY);
    } else {
      window.localStorage.removeItem(REMEMBERED_REFRESH_KEY);
      window.sessionStorage.setItem(TAB_REFRESH_KEY, response.refreshToken);
    }
    this.scheduleRefresh(expiresAt);
  }

  private getCurrentRefreshToken(): string | null {
    return this.memoryRefreshToken ?? this.getRememberedRefreshToken() ?? window.sessionStorage.getItem(TAB_REFRESH_KEY);
  }

  private revokeRefreshToken(refreshToken: string | null | undefined): void {
    if (!refreshToken) return;
    const request: RefreshRequest = {
      refreshToken,
      applicationCode: RUTTO_APPLICATION_CODE,
    };
    this.http.post<unknown>(`${this.authUrl}/logout`, request).pipe(
      catchError(() => of(undefined)),
    ).subscribe();
  }

  private revokeSupersededRefreshToken(refreshToken: string | null | undefined): void {
    if (refreshToken !== this.memoryRefreshToken) this.revokeRefreshToken(refreshToken);
  }

  private getRememberedRefreshToken(): string | null {
    return window.localStorage.getItem(REMEMBERED_REFRESH_KEY);
  }

  private clearSession(): void {
    this.sessionGeneration += 1;
    this.refreshPromise = null;
    if (this.refreshTimer !== null) {
      window.clearTimeout(this.refreshTimer);
      this.refreshTimer = null;
    }
    this.sessionState.set(null);
    this.memoryRefreshToken = null;
    this.rememberRefreshToken = false;
    window.localStorage.removeItem(REMEMBERED_REFRESH_KEY);
    window.sessionStorage.removeItem(TAB_REFRESH_KEY);
  }

  private beginAuthenticationAttempt(): number {
    this.clearSession();
    this.selectionState.set(null);
    return this.sessionGeneration;
  }

  private clearSessionIfCurrent(generation: number): void {
    if (generation === this.sessionGeneration) this.clearSession();
  }

  private scheduleRefresh(expiresAt: number): void {
    if (this.refreshTimer !== null) window.clearTimeout(this.refreshTimer);

    const delay = Math.max(1_000, expiresAt - Date.now() - 60_000);
    this.refreshTimer = window.setTimeout(() => {
      this.refreshTimer = null;
      const refreshToken = this.getCurrentRefreshToken();
      if (!refreshToken) {
        this.clearSession();
        void this.router.navigateByUrl('/');
        return;
      }

      const generation = this.sessionGeneration;
      void this.refreshCurrentSession(refreshToken, this.rememberRefreshToken, generation).then((restored) => {
        if (!restored && generation === this.sessionGeneration) {
          void this.router.navigateByUrl('/');
        }
      });
    }, delay);
  }

  private readTokenExpiry(accessToken: string): number | null {
    try {
      const payload = accessToken.split('.')[1];
      if (!payload) return null;
      const base64 = payload.replace(/-/g, '+').replace(/_/g, '/');
      const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, '=');
      const bytes = Uint8Array.from(atob(padded), (character) => character.charCodeAt(0));
      const decoded = JSON.parse(new TextDecoder().decode(bytes)) as {
        exp?: unknown;
      };
      if (typeof decoded.exp !== 'number') return null;
      const expiry = decoded.exp * 1000;
      return expiry > Date.now() ? expiry : null;
    } catch {
      return null;
    }
  }
}
