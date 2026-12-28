export const RUTTO_APPLICATION_CODE = 'RUTTO';
export const RUTTO_ALLOWED_ROLES = ['Administrador'] as const;

export type RuttoRole = (typeof RUTTO_ALLOWED_ROLES)[number];

export interface AuthenticatedUser {
  id: string;
  userName: string;
  email?: string | null;
}

export interface CompanyOption { id: string; name: string; }
export interface CompanySelection {
  requiresCompanySelection: true;
  selectionToken: string;
  companies: CompanyOption[];
}

export interface AuthResponse {
  accessToken?: string;
  /** Legacy alias returned by the existing Auth API. */
  token?: string;
  refreshToken: string;
  user: AuthenticatedUser;
  applicationCode: string;
  roles: string[];
  companyId: string;
  canManageOperatorLinks?: boolean;
}

export interface RuttoSession {
  accessToken: string;
  expiresAt: number;
  user: AuthenticatedUser;
  applicationCode: typeof RUTTO_APPLICATION_CODE;
  roles: RuttoRole[];
  companyId: string;
  canManageOperatorLinks: boolean;
}

export interface CredentialsRequest {
  userName: string;
  password: string;
  applicationCode: typeof RUTTO_APPLICATION_CODE;
}

export interface GoogleChallengeResponse {
  nonce: string;
  expiresAt: string;
}

export interface GoogleLoginRequest {
  credential: string;
  applicationCode: typeof RUTTO_APPLICATION_CODE;
  invitationCode?: string;
}

export interface RefreshRequest {
  refreshToken: string;
  applicationCode: typeof RUTTO_APPLICATION_CODE;
}
