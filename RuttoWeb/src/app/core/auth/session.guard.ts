import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';

import { AuthSessionService } from './auth-session.service';
import { safeReturnUrl } from './return-url';

export const redirectAuthenticatedUser: CanActivateFn = async (route) => {
  const auth = inject(AuthSessionService);
  const router = inject(Router);
  if (await auth.restoreSession()) {
    return router.parseUrl(safeReturnUrl(route.queryParamMap.get('returnUrl')));
  }
  return true;
};

export const requireRuttoSession: CanActivateFn = async (route, state) => {
  const auth = inject(AuthSessionService);
  const router = inject(Router);

  if (await auth.restoreSession()) {
    const session = auth.session();
    const operatorRoute = route.routeConfig?.path === 'catalogos/operadores-unidades';
    if (operatorRoute) return session?.roles.includes('Administrador') || session?.canManageOperatorLinks === true
      ? true : router.createUrlTree(['/principal']);
    if (session?.roles.includes('Administrador') || (session?.canManageOperatorLinks && route.routeConfig?.path === 'principal')) return true;
    return router.createUrlTree(['/']);
  }
  return router.createUrlTree(['/'], { queryParams: { returnUrl: safeReturnUrl(state.url) } });
};
