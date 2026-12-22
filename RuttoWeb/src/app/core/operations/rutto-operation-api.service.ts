import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable } from '@angular/core';
import { Observable, timeout } from 'rxjs';

import { environment } from '../../../environments/environment';

export interface OperationList<T> {
  items: T[];
  total: number;
}

export interface TripSummary {
  id: string;
  codigo?: string | null;
  rutaId: string;
  rutaCodigo: string;
  origenNombre: string;
  destinoNombre: string;
  operadorId: string;
  operadorNombre: string;
  operadorCodigo?: string | null;
  unidadId: string;
  unidadCodigo: string;
  unidadPlacas?: string | null;
  inicioProgramadoEn: string;
  finProgramadoEn: string;
  inicioRealEn: string | null;
  finRealEn: string | null;
  distanciaEstimadaKm: number | null;
  duracionEstimadaMinutos: number | null;
  estado: string;
}

export interface JourneySummary {
  id: string;
  codigo?: string | null;
  estado: string;
  operadorId: string;
  operadorNombre: string;
  operadorCodigo?: string | null;
  unidadId: string;
  unidadCodigo: string;
  unidadEtiqueta?: string | null;
  inicioEn: string;
  finEn: string | null;
  viajeId?: string | null;
  viajeCodigo?: string | null;
}

export interface JourneyEvent {
  id: string;
  ocurridoEn: string;
  recibidoEn?: string | null;
  tipoEvento: string;
  viajeId?: string | null;
  viajeCodigo?: string | null;
  latitud: number | null;
  longitud: number | null;
  observacion: string | null;
}

export interface ConfirmTripRequest {
  operadorId: string;
  unidadId: string;
  rutaId: string;
  inicioProgramadoEn: string;
  finProgramadoEn: string;
}

export interface ConfirmTripResult {
  jornada: {
    id: string;
    operadorId: string;
    unidadId: string;
    inicioEn: string;
    finEn: string | null;
    estado: string;
  };
  viaje: {
    id: string;
    jornadaId: string;
    rutaId: string;
    inicioProgramadoEn: string;
    finProgramadoEn: string;
    inicioRealEn: string | null;
    finRealEn: string | null;
    estado: string;
  };
}

@Injectable({ providedIn: 'root' })
export class RuttoOperationApiService {
  private readonly baseUrl = environment.operationApiBaseUrl;

  constructor(private readonly http: HttpClient) {}

  listTrips(search = ''): Observable<OperationList<TripSummary>> {
    let params = new HttpParams();
    if (search.trim()) params = params.set('search', search.trim());
    return this.http.get<OperationList<TripSummary>>(`${this.baseUrl}/viajes`, { params, cache: 'no-store' })
      .pipe(timeout({ first: 20_000 }));
  }

  confirmTrip(request: ConfirmTripRequest): Observable<ConfirmTripResult> {
    return this.http.post<ConfirmTripResult>(`${this.baseUrl}/viajes`, request)
      .pipe(timeout({ first: 30_000 }));
  }

  listJourneys(search = ''): Observable<OperationList<JourneySummary>> {
    let params = new HttpParams();
    if (search.trim()) params = params.set('search', search.trim());
    return this.http.get<OperationList<JourneySummary>>(`${this.baseUrl}/jornadas`, { params, cache: 'no-store' })
      .pipe(timeout({ first: 20_000 }));
  }

  listJourneyEvents(journeyId: string): Observable<OperationList<JourneyEvent>> {
    return this.http.get<OperationList<JourneyEvent>>(
      `${this.baseUrl}/jornadas/${encodeURIComponent(journeyId)}/eventos`,
      { cache: 'no-store' },
    ).pipe(timeout({ first: 20_000 }));
  }
}
