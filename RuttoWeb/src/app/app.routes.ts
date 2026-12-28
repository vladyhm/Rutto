import { Routes } from '@angular/router';
import { redirectAuthenticatedUser, requireRuttoSession } from './core/auth/session.guard';

export const routes: Routes = [
  {
    path: '',
    pathMatch: 'full',
    canActivate: [redirectAuthenticatedUser],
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
  {
    path: 'operacion/programacion-viajes',
    canActivate: [requireRuttoSession],
    loadComponent: () => import('./features/operations/trip-scheduling/trip-scheduling.component').then((module) => module.TripSchedulingComponent),
  },
  {
    path: 'operacion/jornadas-eventos',
    canActivate: [requireRuttoSession],
    loadComponent: () => import('./features/operations/journeys-events/journeys-events.component').then((module) => module.JourneysEventsComponent),
  },
  { path: '**', redirectTo: '' },
];
