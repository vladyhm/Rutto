import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnDestroy, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { finalize } from 'rxjs';

import { TransientAlertComponent } from '../../../core/ui/transient-alert.component';
import { JourneyEvent, JourneySummary, RuttoOperationApiService } from '../../../core/operations/rutto-operation-api.service';
import { RuttoShellStateService } from '../../../core/shell/rutto-shell-state.service';
import { operationTimestamp, OPERATION_TIME_ZONE, utcOperationValue } from './operation-time';

@Component({
  selector: 'app-journeys-events',
  imports: [FormsModule, RouterLink, TransientAlertComponent],
  templateUrl: './journeys-events.component.html',
  styleUrl: './journeys-events.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class JourneysEventsComponent implements OnInit, OnDestroy {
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
  private readonly clock = setInterval(() => {
    this.now = Date.now();
    this.changeDetector.markForCheck();
  }, 30000);
  now = Date.now();
  eventRows: { event: JourneyEvent; label: string; tone: string; duration: string | null; durationSpan: number; pair: string; showDay: boolean }[] = [];

  constructor(
    readonly shell: RuttoShellStateService,
    private readonly operations: RuttoOperationApiService,
    private readonly changeDetector: ChangeDetectorRef,
  ) {}

  ngOnInit(): void { this.loadJourneys(); }
  ngOnDestroy(): void { clearInterval(this.clock); }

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
        this.journeys = [...result.items].sort((a, b) => {
          const finalizedA = a.estado.trim().toLocaleLowerCase('es-MX') === 'finalizada';
          const finalizedB = b.estado.trim().toLocaleLowerCase('es-MX') === 'finalizada';
          if (finalizedA !== finalizedB) return Number(finalizedA) - Number(finalizedB);
          const startA = operationTimestamp(a.inicioEn);
          const startB = operationTimestamp(b.inicioEn);
          const timeA = Number.isFinite(startA) ? startA : -Infinity;
          const timeB = Number.isFinite(startB) ? startB : -Infinity;
          return (timeB === timeA ? 0 : timeB - timeA) || b.id.localeCompare(a.id, undefined, { numeric: true });
        });
        this.selectedJourneyId = this.journeys[0]?.id ?? null;
        if (this.selectedJourneyId) this.loadEvents(this.selectedJourneyId);
        else { this.events = []; this.eventRows = []; }
      },
      error: (error: unknown) => {
        if (sequence === this.journeySequence) {
          this.journeys = [];
          this.events = [];
          this.eventRows = [];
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
        this.events = [...result.items].sort((a, b) => operationTimestamp(utcOperationValue(a.ocurridoEn)) - operationTimestamp(utcOperationValue(b.ocurridoEn)));
        this.eventRows = buildEventRows(this.events);
      },
      error: (error: unknown) => {
        if (sequence === this.eventSequence) {
          this.events = [];
          this.eventRows = [];
          this.eventsLoadFailed = true;
          this.eventError = safeMessage(error);
        }
      },
    });
  }

  formatDate(value: string | null | undefined): string {
    if (!value) return '—';
    const time = operationTimestamp(value);
    return Number.isFinite(time) ? new Intl.DateTimeFormat('es-MX', { timeZone: OPERATION_TIME_ZONE, dateStyle: 'medium', timeStyle: 'short' }).format(time) : '—';
  }

  formatCoordinates(event: JourneyEvent): string {
    if (event.latitud === null || event.longitud === null) return 'Sin coordenadas';
    return `${event.latitud.toFixed(6)}, ${event.longitud.toFixed(6)}`;
  }

  formatTime(value: string): string {
    const time = operationTimestamp(value);
    return Number.isFinite(time) ? new Intl.DateTimeFormat('es-MX', { timeZone: OPERATION_TIME_ZONE, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(time) : '—';
  }

  formatDay(value: string): string {
    const time = operationTimestamp(value);
    return Number.isFinite(time) ? new Intl.DateTimeFormat('es-MX', { timeZone: OPERATION_TIME_ZONE, dateStyle: 'medium' }).format(time) : '—';
  }

  formatEventTime(value: string): string {
    return this.formatTime(utcOperationValue(value) ?? '');
  }

  formatEventDay(value: string): string {
    return this.formatDay(utcOperationValue(value) ?? '');
  }

  formatEndDate(value: string | null): string {
    return this.formatDate(utcOperationValue(value));
  }

  get journeyTotal(): { duration: string; note?: string } | null {
    const journey = this.selectedJourney;
    if (!journey || (!journey.finEn && journey.estado.trim().toLowerCase() !== 'finalizada')) return null;
    const start = operationTimestamp(journey.inicioEn);
    const end = operationTimestamp(utcOperationValue(journey.finEn));
    if (this.loadingEvents) return { duration: 'No disponible' };
    const starts = this.events.filter((event) => normalizeEvent(event.tipoEvento) === 'InicioJornada');
    const ends = this.events.filter((event) => normalizeEvent(event.tipoEvento) === 'FinJornada');
    const eventStart = operationTimestamp(utcOperationValue(starts[0]?.ocurridoEn));
    const eventEnd = operationTimestamp(utcOperationValue(ends[0]?.ocurridoEn));
    if (!this.eventsLoadFailed && starts.length === 1 && ends.length === 1 && Number.isFinite(eventStart) && Number.isFinite(eventEnd) && eventEnd >= eventStart)
      return { duration: formatDuration(eventEnd - eventStart), note: Number.isFinite(start) && start > end ? 'Según eventos; las fechas del resumen son inconsistentes.' : undefined };
    if (Number.isFinite(start) && Number.isFinite(end) && end >= start)
      return { duration: formatDuration(end - start), note: 'Desde el inicio programado hasta el fin registrado.' };
    return { duration: 'No disponible', note: 'Revisa las fechas de inicio y fin registradas.' };
  }

  get elapsedJourneyTime(): string | null {
    const journey = this.selectedJourney;
    if (!journey || journey.finEn || journey.estado.trim().toLowerCase() !== 'abierta' ||
        this.loadingEvents || this.eventsLoadFailed) return null;
    const starts = this.events.filter((event) => normalizeEvent(event.tipoEvento) === 'InicioJornada');
    if (starts.length !== 1) return 'No disponible';
    const start = operationTimestamp(utcOperationValue(starts[0].ocurridoEn));
    return Number.isFinite(start) && start <= this.now ? formatDuration(this.now - start) : 'No disponible';
  }
}

function normalizeEvent(value: string): string {
  return value.replace(/[\s_-]/g, '').toLowerCase().replace(/^./, (letter) => letter.toUpperCase())
    .replace('jornada', 'Jornada').replace('pausa', 'Pausa').replace('espera', 'Espera');
}

function formatDuration(milliseconds: number): string {
  const minutes = Math.max(0, Math.floor(milliseconds / 60000));
  const hours = Math.floor(minutes / 60);
  return hours ? `${hours} h${minutes % 60 ? ` ${minutes % 60} min` : ''}` : `${minutes} min`;
}

function buildEventRows(events: JourneyEvent[]): JourneysEventsComponent['eventRows'] {
  const starts = new Map<string, { time: number; index: number }>();
  const days = new Set(events.map((event) => {
    const time = operationTimestamp(utcOperationValue(event.ocurridoEn));
    return Number.isFinite(time) ? new Intl.DateTimeFormat('en-CA', { timeZone: OPERATION_TIME_ZONE, dateStyle: 'short' }).format(time) : '';
  }));
  const rows: JourneysEventsComponent['eventRows'] = [];
  for (const event of events) {
    const type = normalizeEvent(event.tipoEvento);
    const match = /^(Inicio|Fin)(Jornada|Pausa|Espera)$/.exec(type);
    const label = match ? `${match[1] === 'Inicio' ? 'Inicio' : 'Fin'} de ${match[2].toLowerCase()}` : event.tipoEvento.replace(/([a-záéíóú])([A-ZÁÉÍÓÚ])/g, '$1 $2');
    const tone = match?.[2].toLowerCase() ?? 'otro';
    const time = operationTimestamp(utcOperationValue(event.ocurridoEn));
    let duration: string | null = null;
    if (match && tone !== 'jornada' && Number.isFinite(time)) {
      if (match[1] === 'Inicio') starts.set(tone, { time, index: rows.length });
      else {
        const start = starts.get(tone);
        if (start !== undefined && time >= start.time) {
          duration = formatDuration(time - start.time);
          if (start.index === rows.length - 1) {
            rows[start.index].duration = duration;
            rows[start.index].durationSpan = 2;
            rows[start.index].pair = 'start';
            duration = null;
            rows.push({ event, label, tone, duration, durationSpan: 0, pair: 'end', showDay: days.size > 1 });
            starts.delete(tone);
            continue;
          }
        }
        starts.delete(tone);
      }
    }
    rows.push({ event, label, tone, duration, durationSpan: 1, pair: '', showDay: days.size > 1 });
  }
  return rows;
}

function safeMessage(error: unknown): string {
  if (error instanceof HttpErrorResponse && (error.status === 401 || error.status === 403)) return 'Tu sesión no tiene permiso para consultar esta información.';
  if (error instanceof HttpErrorResponse && error.status === 404) return 'El servicio de jornadas aún no está disponible en este entorno.';
  if (error instanceof HttpErrorResponse && error.status === 503) return 'El servicio operativo no está disponible. Inténtalo de nuevo más tarde.';
  return 'No fue posible cargar la información. Verifica la conexión e inténtalo de nuevo.';
}
