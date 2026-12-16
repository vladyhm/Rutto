import { Routes } from '@angular/router';
import { requireRuttoSession } from './core/auth/session.guard';

export const routes: Routes = [
  {
    path: '',
    loadComponent: () =>
      import('./features/auth/cover/login/login.component').then(
        (module) => module.LoginComponent,
      ),
  },
  {
    path: 'principal',
    canActivate: [requireRuttoSession],
    loadComponent: () =>
      import('./features/principal/principal.component').then(
        (module) => module.PrincipalComponent,
      ),
  },
  {
    path: 'catalogos/operadores-unidades',
    canActivate: [requireRuttoSession],
    loadComponent: () => import('./features/catalogs/operators-units/operators-units.component').then((module) => module.OperatorsUnitsComponent),
  },
  {
    path: 'catalogos/ubicaciones-rutas',
    canActivate: [requireRuttoSession],
    loadComponent: () => import('./features/catalogs/locations-routes/locations-routes.component').then((module) => module.LocationsRoutesComponent),
  },
  { path: '**', redirectTo: '' },
];
