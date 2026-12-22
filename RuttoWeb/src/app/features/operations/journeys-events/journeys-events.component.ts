import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { finalize } from 'rxjs';

import { TransientAlertComponent } from '../../../core/ui/transient-alert.component';
import { JourneyEvent, JourneySummary, RuttoOperationApiService } from '../../../core/operations/rutto-operation-api.service';
import { RuttoShellStateService } from '../../../core/shell/rutto-shell-state.service';

@Component({
  selector: 'app-journeys-events',
  imports: [FormsModule, RouterLink, TransientAlertComponent],
  templateUrl: './journeys-events.component.html',
  styleUrl: './journeys-events.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class JourneysEventsComponent implements OnInit {
  journeys: JourneySummary[] = [];
  events: JourneyEvent[] = [];
  selectedJourneyId: string | null = null;
  search = '';
  loadingJourneys = false;
  loadingEvents = false;
  journeyError = '';
  eventError = '';
  journeysLoadFailed = false;
  eventsLoadFailed = false;
  private journeySequence = 0;
  private eventSequence = 0;

  constructor(
    readonly shell: RuttoShellStateService,
    private readonly operations: RuttoOperationApiService,
    private readonly changeDetector: ChangeDetectorRef,
  ) {}

  ngOnInit(): void { this.loadJourneys(); }

  get selectedJourney(): JourneySummary | null {
    return this.journeys.find((journey) => journey.id === this.selectedJourneyId) ?? null;
  }

  get journeyCountLabel(): string {
    if (this.loadingJourneys) return 'Cargando jornadas';
    if (this.journeysLoadFailed) return 'Jornadas no disponibles';
    return `${this.journeys.length} registradas`;
  }

  loadJourneys(): void {
    const sequence = ++this.journeySequence;
    this.loadingJourneys = true;
    this.journeyError = '';
    this.journeysLoadFailed = false;
    this.operations.listJourneys(this.search).pipe(finalize(() => {
      if (sequence === this.journeySequence) {
        this.loadingJourneys = false;
        this.changeDetector.markForCheck();
      }
    })).subscribe({
      next: (result) => {
        if (sequence !== this.journeySequence) return;
        this.journeysLoadFailed = false;
        this.journeys = result.items;
        if (!this.journeys.some((journey) => journey.id === this.selectedJourneyId)) {
          this.selectedJourneyId = this.journeys[0]?.id ?? null;
        }
        if (this.selectedJourneyId) this.loadEvents(this.selectedJourneyId);
        else this.events = [];
      },
      error: (error: unknown) => {
        if (sequence === this.journeySequence) {
          this.journeys = [];
          this.events = [];
          this.journeysLoadFailed = true;
          this.journeyError = safeMessage(error);
        }
      },
    });
  }

  selectJourney(journey: JourneySummary): void {
    this.selectedJourneyId = journey.id;
    this.loadEvents(journey.id);
  }

  loadEvents(journeyId: string): void {
    const sequence = ++this.eventSequence;
    this.loadingEvents = true;
    this.eventError = '';
    this.eventsLoadFailed = false;
    this.operations.listJourneyEvents(journeyId).pipe(finalize(() => {
      if (sequence === this.eventSequence) {
        this.loadingEvents = false;
        this.changeDetector.markForCheck();
      }
    })).subscribe({
      next: (result) => {
        if (sequence !== this.eventSequence) return;
        this.eventsLoadFailed = false;
        this.events = [...result.items].sort((a, b) => Date.parse(a.ocurridoEn) - Date.parse(b.ocurridoEn));
      },
      error: (error: unknown) => {
        if (sequence === this.eventSequence) {
          this.events = [];
          this.eventsLoadFailed = true;
          this.eventError = safeMessage(error);
        }
      },
    });
  }

  formatDate(value: string | null | undefined): string {
    if (!value) return '—';
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? '—' : new Intl.DateTimeFormat('es-MX', { dateStyle: 'medium', timeStyle: 'short' }).format(date);
  }

  formatCoordinates(event: JourneyEvent): string {
    if (event.latitud === null || event.longitud === null) return 'Sin coordenadas';
    return `${event.latitud.toFixed(6)}, ${event.longitud.toFixed(6)}`;
  }
}

function safeMessage(error: unknown): string {
  if (error instanceof HttpErrorResponse && (error.status === 401 || error.status === 403)) return 'Tu sesión no tiene permiso para consultar esta información.';
  if (error instanceof HttpErrorResponse && error.status === 404) return 'El servicio de jornadas aún no está disponible en este entorno.';
  if (error instanceof HttpErrorResponse && error.status === 503) return 'El servicio operativo no está disponible. Inténtalo de nuevo más tarde.';
  return 'No fue posible cargar la información. Verifica la conexión e inténtalo de nuevo.';
}
