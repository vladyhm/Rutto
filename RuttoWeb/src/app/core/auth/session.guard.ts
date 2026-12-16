import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';

import { AuthSessionService } from './auth-session.service';

export const requireRuttoSession: CanActivateFn = async () => {
  const auth = inject(AuthSessionService);
  const router = inject(Router);

  if (await auth.restoreSession() && auth.session()?.roles.includes('Administrador')) return true;
  return router.createUrlTree(['/']);
};
