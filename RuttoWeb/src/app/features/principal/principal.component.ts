import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { RouterLink } from '@angular/router';

import { RuttoShellStateService } from '../../core/shell/rutto-shell-state.service';

@Component({
  selector: 'app-principal',
  imports: [RouterLink],
  templateUrl: './principal.component.html',
  styleUrl: './principal.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class PrincipalComponent {
  readonly shell = inject(RuttoShellStateService);

  readonly metrics = [
    { label: 'Operadores activos', value: '42', note: '+8% respecto al mes anterior', icon: 'fa-users', tone: 'primary' },
    { label: 'Unidades disponibles', value: '34', note: '89% de la flota', icon: 'fa-truck', tone: 'info' },
    { label: 'Viajes programados hoy', value: '28', note: '94% a tiempo', icon: 'fa-route', tone: 'success' },
    { label: 'Jornadas en curso', value: '19', note: '2 en espera', icon: 'fa-clock', tone: 'warning' },
  ];
  readonly days = [
    { day: 'Lun', scheduled: 68, actual: 56 }, { day: 'Mar', scheduled: 82, actual: 73 },
    { day: 'Mié', scheduled: 72, actual: 66 }, { day: 'Jue', scheduled: 92, actual: 78 },
    { day: 'Vie', scheduled: 78, actual: 70 }, { day: 'Sáb', scheduled: 61, actual: 54 },
    { day: 'Dom', scheduled: 48, actual: 42 },
  ];
  readonly trips = [
    { code: 'VIA-2026-104', phase: 'Conducción', route: 'Monterrey → Saltillo', routeCode: 'RUT-01', operator: 'OP-042 Roberto H.', unit: 'UNI-108', state: 'En curso', tone: 'success' },
    { code: 'VIA-2026-105', phase: 'Carga/Descarga', route: 'Nuevo Laredo → Apodaca', routeCode: 'RUT-04', operator: 'OP-019 Miguel A.', unit: 'UNI-215', state: 'Programado', tone: 'info' },
    { code: 'VIA-2026-106', phase: 'En espera', route: 'Ramos Arizpe → Reynosa', routeCode: 'RUT-07', operator: 'OP-031 Sofía R.', unit: 'UNI-112', state: 'En espera', tone: 'warning' },
  ];
  readonly events = [
    { code: 'JOR-891 · VIA-104', detail: 'Roberto Hernández · UNI-108', event: 'Salida caseta Autopista Saltillo', place: '09 Dic 14:22', icon: 'fa-arrow-right-from-bracket' },
    { code: 'JOR-892 · VIA-105', detail: 'Miguel Ángel Torres · UNI-215', event: 'Carga o descarga · Andén 4 Cedis Apodaca', place: '09 Dic 14:05', icon: 'fa-box' },
    { code: 'JOR-890 · Sin viaje', detail: 'Luis Fernando Díaz · UNI-094', event: 'Descanso · Pausa reglamentaria 45 min', place: '09 Dic 13:40', icon: 'fa-mug-hot' },
  ];
}
