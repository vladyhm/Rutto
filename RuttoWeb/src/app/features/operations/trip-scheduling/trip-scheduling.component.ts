import { CdkDrag, CdkDragDrop, CdkDropList, CdkDropListGroup } from '@angular/cdk/drag-drop';
import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { forkJoin, finalize } from 'rxjs';

import { TransientAlertComponent } from '../../../core/ui/transient-alert.component';
import { OperatorRecord, RouteRecord, RuttoCatalogApiService, UnitRecord } from '../../../core/catalogs/rutto-catalog-api.service';
import { RuttoShellStateService } from '../../../core/shell/rutto-shell-state.service';
import { ConfirmTripRequest, RuttoOperationApiService, TripSummary } from '../../../core/operations/rutto-operation-api.service';

type ResourceKind = 'operador' | 'ruta' | 'unidad';
type DragPayload = { kind: ResourceKind; item: OperatorRecord | RouteRecord | UnitRecord };

@Component({
  selector: 'app-trip-scheduling',
  imports: [FormsModule, RouterLink, CdkDrag, CdkDropList, CdkDropListGroup, TransientAlertComponent],
  templateUrl: './trip-scheduling.component.html',
  styleUrl: './trip-scheduling.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class TripSchedulingComponent implements OnInit {
  readonly shell: RuttoShellStateService;
  operators: OperatorRecord[] = [];
  routes: RouteRecord[] = [];
  units: UnitRecord[] = [];
  trips: TripSummary[] = [];
  selectedOperator: OperatorRecord | null = null;
  selectedRoute: RouteRecord | null = null;
  selectedUnit: UnitRecord | null = null;
  operatorSearch = '';
  routeSearch = '';
  unitSearch = '';
  tripSearch = '';
  departureAt = toLocalDateTime(new Date());
  arrivalAt = '';
  loading = false;
  loadingTrips = false;
  resourcesLoadFailed = false;
  tripsLoadFailed = false;
  confirming = false;
  errorMessage = '';
  tripError = '';
  formMessage = '';
  private loadSequence = 0;

  constructor(
    shell: RuttoShellStateService,
    private readonly catalogs: RuttoCatalogApiService,
    private readonly operations: RuttoOperationApiService,
    private readonly changeDetector: ChangeDetectorRef,
  ) {
    this.shell = shell;
  }

  ngOnInit(): void {
    this.loadResources();
    this.loadTrips();
  }

  get visibleOperators(): OperatorRecord[] {
    return filterBy(this.operators, this.operatorSearch, (item) => `${item.codigo} ${item.nombreCompleto}`);
  }

  get visibleRoutes(): RouteRecord[] {
    return filterBy(this.routes, this.routeSearch, (item) => `${item.codigo} ${item.origenNombre} ${item.destinoNombre}`);
  }

  get visibleUnits(): UnitRecord[] {
    return filterBy(this.units, this.unitSearch, (item) => `${item.codigo} ${item.placas} ${item.marca ?? ''} ${item.modelo ?? ''}`);
  }

  get tripCountLabel(): string {
    if (this.loadingTrips) return 'Cargando viajes';
    if (this.tripsLoadFailed) return 'Viajes no disponibles';
    return `${this.trips.length} ${this.trips.length === 1 ? 'viaje' : 'viajes'}`;
  }

  selectOperator(item: OperatorRecord): void { this.selectedOperator = item; this.formMessage = ''; }
  selectRoute(item: RouteRecord): void { this.selectedRoute = item; this.formMessage = ''; this.calculateArrival(); }
  selectUnit(item: UnitRecord): void { this.selectedUnit = item; this.formMessage = ''; }

  onDrop(event: CdkDragDrop<string, string, DragPayload>, target: ResourceKind): void {
    const payload = event.item.data as DragPayload;
    if (!payload || payload.kind !== target) return;
    if (target === 'operador') this.selectOperator(payload.item as OperatorRecord);
    else if (target === 'ruta') this.selectRoute(payload.item as RouteRecord);
    else this.selectUnit(payload.item as UnitRecord);
  }

  onDepartureChanged(): void { this.calculateArrival(); }

  clearAssembly(): void {
    this.selectedOperator = null;
    this.selectedRoute = null;
    this.selectedUnit = null;
    this.arrivalAt = '';
    this.formMessage = '';
  }

  loadResources(): void {
    const sequence = ++this.loadSequence;
    this.loading = true;
    this.errorMessage = '';
    this.resourcesLoadFailed = false;
    forkJoin({
      operators: this.catalogs.list<OperatorRecord>('operadores', '', 'activo'),
      routes: this.catalogs.list<RouteRecord>('rutas', '', 'activo'),
      units: this.catalogs.list<UnitRecord>('unidades', '', 'activo'),
    }).pipe(finalize(() => {
      if (sequence === this.loadSequence) {
        this.loading = false;
        this.changeDetector.markForCheck();
      }
    })).subscribe({
      next: (result) => {
        if (sequence !== this.loadSequence) return;
        this.resourcesLoadFailed = false;
        this.operators = result.operators.items;
        this.routes = result.routes.items;
        this.units = result.units.items;
      },
      error: (error: unknown) => {
        if (sequence === this.loadSequence) {
          this.resourcesLoadFailed = true;
          this.errorMessage = safeMessage(error);
        }
      },
    });
  }

  loadTrips(): void {
    this.loadingTrips = true;
    this.tripError = '';
    this.tripsLoadFailed = false;
    this.operations.listTrips(this.tripSearch).pipe(finalize(() => {
      this.loadingTrips = false;
      this.changeDetector.markForCheck();
    })).subscribe({
      next: (result) => { this.trips = result.items; this.tripsLoadFailed = false; },
      error: (error: unknown) => { this.tripsLoadFailed = true; this.tripError = safeMessage(error); },
    });
  }

  confirmTrip(): void {
    if (this.confirming) return;
    if (!this.selectedOperator || !this.selectedRoute || !this.selectedUnit) {
      this.formMessage = 'Selecciona un operador, una ruta y un camión.';
      return;
    }
    const start = parseLocalDateTime(this.departureAt);
    const end = parseLocalDateTime(this.arrivalAt);
    if (!start || !end || end <= start) {
      this.formMessage = 'Revisa las horas: el fin programado debe ser posterior a la salida.';
      return;
    }

    const request: ConfirmTripRequest = {
      operadorId: this.selectedOperator.id,
      rutaId: this.selectedRoute.id,
      unidadId: this.selectedUnit.id,
      inicioProgramadoEn: toApiDateTime(this.departureAt),
      finProgramadoEn: toApiDateTime(this.arrivalAt),
    };
    this.confirming = true;
    this.formMessage = '';
    this.operations.confirmTrip(request).pipe(finalize(() => {
      this.confirming = false;
      this.changeDetector.markForCheck();
    })).subscribe({
      next: () => {
        this.clearAssembly();
        this.formMessage = 'Viaje confirmado. La Jornada quedó abierta para registrar eventos más adelante.';
        this.loadTrips();
      },
      error: (error: unknown) => { this.formMessage = safeMessage(error, true); },
    });
  }

  formatDate(value: string | null | undefined): string {
    if (!value) return 'Pendiente';
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? 'Pendiente' : new Intl.DateTimeFormat('es-MX', { dateStyle: 'short', timeStyle: 'short' }).format(date);
  }

  private calculateArrival(): void {
    const minutes = this.selectedRoute?.duracionEstimadaMinutos;
    const start = parseLocalDateTime(this.departureAt);
    if (!minutes || !start) {
      if (!minutes) this.arrivalAt = '';
      return;
    }
    this.arrivalAt = toLocalDateTime(new Date(start.getTime() + minutes * 60_000));
  }
}

function filterBy<T>(items: T[], search: string, value: (item: T) => string): T[] {
  const query = search.trim().toLocaleLowerCase('es-MX');
  return query ? items.filter((item) => value(item).toLocaleLowerCase('es-MX').includes(query)) : items;
}

function parseLocalDateTime(value: string): Date | null {
  if (!value) return null;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

function toLocalDateTime(date: Date): string {
  const pad = (value: number): string => String(value).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

function toApiDateTime(value: string): string {
  return value.length === 16 ? `${value}:00` : value;
}

function safeMessage(error: unknown, conflictIsAssignment = false): string {
  if (error instanceof HttpErrorResponse) {
    if (error.status === 401 || error.status === 403) return 'Tu sesión no tiene permiso para esta operación.';
    if (error.status === 404) return 'El servicio de viajes aún no está disponible en este entorno.';
    if (error.status === 409) return conflictIsAssignment ? 'El operador o la unidad ya tienen un viaje en ese horario. Actualiza la disponibilidad e inténtalo de nuevo.' : 'La operación entra en conflicto con datos existentes.';
    if (error.status === 503) return 'El servicio operativo no está disponible. Inténtalo de nuevo más tarde.';
  }
  return 'No fue posible completar la operación. Inténtalo de nuevo.';
}
