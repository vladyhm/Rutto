import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable } from '@angular/core';
import { Observable, timeout } from 'rxjs';

import { environment } from '../../../environments/environment';

export type CatalogResource = 'operadores' | 'unidades' | 'ubicaciones' | 'rutas';
export type CatalogStateFilter = 'all' | 'activo' | 'inactivo';

export interface CatalogList<T> {
  items: T[];
  total: number;
}

export interface OperatorRecord {
  id: string;
  codigo: string;
  nombreCompleto: string;
  telefono: string | null;
  activo: boolean;
  usuarioId?: string | null;
  usuarioNombre?: string | null;
  usuarioEmail?: string | null;
  tieneVinculo?: boolean;
}

export interface MobileAccountOption { id: string; nombre: string; email: string; }

export interface UnitRecord {
  id: string;
  codigo: string;
  placas: string;
  marca: string | null;
  modelo: string | null;
  activa: boolean;
}

export interface LocationRecord {
  id: string;
  clave: string;
  nombre: string;
  tipo: string;
  latitud: number;
  longitud: number;
  activa: boolean;
}

export interface RouteRecord {
  id: string;
  codigo: string;
  origenUbicacionId: string;
  origenNombre: string;
  destinoUbicacionId: string;
  destinoNombre: string;
  distanciaEstimadaKm: number | null;
  duracionEstimadaMinutos: number | null;
  activa: boolean;
}

@Injectable({ providedIn: 'root' })
export class RuttoCatalogApiService {
  private readonly baseUrl = environment.catalogApiBaseUrl;

  constructor(private readonly http: HttpClient) {}

  list<T>(resource: CatalogResource, search = '', state: CatalogStateFilter = 'all'): Observable<CatalogList<T>> {
    let params = new HttpParams().set('estado', state);
    if (search.trim()) params = params.set('search', search.trim());
    // Catalogs are edited in place; never let the browser reuse an older list
    // after a successful mutation or an explicit refresh.
    return this.http.get<CatalogList<T>>(`${this.baseUrl}/${resource}`, { params, cache: 'no-store' }).pipe(
      // The API's stored procedure command timeout is 15 seconds; leave a
      // small network margin while still preventing an endless spinner.
      timeout({ first: 20_000 }),
    );
  }

  mobileAccounts(operatorId?: string | null): Observable<MobileAccountOption[]> {
    const params = operatorId ? new HttpParams().set('operadorId', operatorId) : new HttpParams();
    return this.http.get<MobileAccountOption[]>(`${this.baseUrl}/operadores/usuarios-disponibles`, { params, cache: 'no-store' })
      .pipe(timeout({ first: 20_000 }));
  }

  create<T>(resource: CatalogResource, payload: object): Observable<T> {
    return this.http.post<T>(`${this.baseUrl}/${resource}`, payload);
  }

  update<T>(resource: CatalogResource, id: string, payload: object): Observable<T> {
    return this.http.put<T>(`${this.baseUrl}/${resource}/${encodeURIComponent(id)}`, payload);
  }

  deactivate(resource: CatalogResource, id: string): Observable<void> {
    return this.http.delete<void>(`${this.baseUrl}/${resource}/${encodeURIComponent(id)}`);
  }
}
