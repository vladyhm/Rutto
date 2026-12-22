import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectionStrategy, ChangeDetectorRef, Component, ElementRef, inject, OnInit, ViewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Observable, finalize, map, TimeoutError } from 'rxjs';

import { RuttoShellStateService } from '../../../core/shell/rutto-shell-state.service';
import { environment } from '../../../../environments/environment';

import {
  CatalogStateFilter,
  CatalogList,
  LocationRecord,
  RouteRecord,
  RuttoCatalogApiService,
} from '../../../core/catalogs/rutto-catalog-api.service';

type CatalogTab = 'ubicaciones' | 'rutas';
interface LocationForm { nombre: string; tipo: string; latitud: number | null; longitud: number | null; activa: boolean; }
interface RouteForm { codigo: string; origenId: string; destinoId: string; activa: boolean; }
type Coordinate = { lat: number; lng: number };
type GoogleCoordinate = Coordinate | { lat(): number; lng(): number };
interface GoogleMapsNamespace { importLibrary(name: 'maps' | 'places' | 'marker'): Promise<unknown>; }
interface GoogleMapsWindow { google?: { maps?: GoogleMapsNamespace }; gm_authFailure?: () => void; __ruttoMapsReady?: () => void; }
interface GoogleMapClickEvent { latLng?: { lat(): number; lng(): number } | null; }
interface GoogleMapListener { remove(): void; }
interface GoogleMapInstance { addListener(name: 'click', listener: (event: GoogleMapClickEvent) => void): GoogleMapListener; setCenter(point: Coordinate): void; setZoom(zoom: number): void; }
interface GoogleMapsLibrary { Map: new (element: HTMLElement, options: Record<string, unknown>) => GoogleMapInstance; }
interface GoogleMarkerInstance { map: GoogleMapInstance | null; position: GoogleCoordinate | null; addEventListener(name: 'gmp-dragend', listener: EventListener): void; removeEventListener(name: 'gmp-dragend', listener: EventListener): void; }
interface GoogleMarkerLibrary { AdvancedMarkerElement: new (options: { map: GoogleMapInstance | null; position: Coordinate | null; title: string; gmpDraggable: boolean }) => GoogleMarkerInstance; }
interface GooglePlace { fetchFields(options: { fields: string[] }): Promise<void>; location?: GoogleCoordinate | null; }
interface GooglePlacePrediction { toPlace(): GooglePlace; }
interface GooglePlaceSelectEvent extends Event { placePrediction?: GooglePlacePrediction; }
interface GooglePlacesLibrary { PlaceAutocompleteElement: new () => HTMLElement; }
type MapLoadState = 'idle' | 'loading' | 'ready' | 'unavailable';

@Component({
  selector: 'app-locations-routes',
  imports: [FormsModule, RouterLink],
  templateUrl: './locations-routes.component.html',
  styleUrl: './locations-routes.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class LocationsRoutesComponent implements OnInit {
  readonly shell = inject(RuttoShellStateService);

  @ViewChild('mapCanvas') private mapCanvas?: ElementRef<HTMLDivElement>;
  @ViewChild('placeSearchHost') private placeSearchHost?: ElementRef<HTMLDivElement>;

  tab: CatalogTab = 'ubicaciones';
  locations: LocationRecord[] = [];
  routes: RouteRecord[] = [];
  search = '';
  state: CatalogStateFilter = 'all';
  loading = false;
  saving = false;
  editingId: string | null = null;
  locationKey = '';
  locationForm: LocationForm = this.emptyLocation();
  routeForm: RouteForm = this.emptyRoute();
  routeEstimatePending = false;
  errorMessage = '';
  formError = '';
  mapLoadState: MapLoadState = 'idle';
  mapErrorMessage = '';
  mapSearchMessage = '';
  coordinateValidationMessage = '';
  private mapInstance: GoogleMapInstance | null = null;
  private marker: GoogleMarkerInstance | null = null;
  private markerConstructor: GoogleMarkerLibrary['AdvancedMarkerElement'] | null = null;
  private autocompleteElement: HTMLElement | null = null;
  private mapClickListener: GoogleMapListener | null = null;
  private markerDragListener: EventListener | null = null;
  private locationModalOpen = false;
  private mapGeneration = 0;
  private placeSelectionSequence = 0;
  private authFailureRegistered = false;
  private static mapsSdkPromise: Promise<GoogleMapsNamespace> | null = null;
  private static readonly authFailureSubscribers = new Set<() => void>();
  private readonly onMapsAuthFailure = (): void => {
    if (!this.locationModalOpen) return;
    this.mapLoadState = 'unavailable';
    this.mapErrorMessage = 'No fue posible cargar el mapa. Puedes capturar las coordenadas manualmente.';
    this.removeMapListeners();
    if (this.marker) this.marker.map = null;
    this.changeDetector.markForCheck();
  };
  deactivateTarget: { id: string; label: string } | null = null;
  private loadSequence = 0;
  private originalRouteEndpoints: { origenId: string; destinoId: string } | null = null;

  constructor(
    private readonly api: RuttoCatalogApiService,
    private readonly changeDetector: ChangeDetectorRef,
  ) {}

  ngOnInit(): void { this.load(); }
  selectTab(tab: CatalogTab): void { this.tab = tab; this.search = ''; this.state = 'all'; this.load(); }

  load(): void {
    const requestSequence = ++this.loadSequence;
    const resource = this.tab;
    this.loading = true;
    this.errorMessage = '';
    const request: Observable<CatalogList<LocationRecord | RouteRecord>> = resource === 'ubicaciones'
      ? this.api.list<LocationRecord>('ubicaciones', this.search, this.state).pipe(
          map((result) => ({ ...result, items: result.items as (LocationRecord | RouteRecord)[] })),
        )
      : this.api.list<RouteRecord>('rutas', this.search, this.state).pipe(
          map((result) => ({ ...result, items: result.items as (LocationRecord | RouteRecord)[] })),
        );

    request.pipe(
      finalize(() => {
        if (requestSequence === this.loadSequence) {
          this.loading = false;
          // HTTP completion after closing a Bootstrap modal must notify the view.
          this.changeDetector.markForCheck();
        }
      }),
    ).subscribe({
      next: (result) => {
        if (requestSequence !== this.loadSequence) return;
        if (!result || !Array.isArray(result.items)) {
          this.errorMessage = 'La respuesta del catálogo no tiene el formato esperado.';
          return;
        }
        if (resource === 'ubicaciones') this.locations = result.items as LocationRecord[];
        else this.routes = result.items as RouteRecord[];
      },
      error: (error: unknown) => {
        if (requestSequence === this.loadSequence) this.errorMessage = this.safeError(error);
      },
    });
  }

  openCreate(): void {
    this.editingId = null; this.originalRouteEndpoints = null; this.routeEstimatePending = false; this.locationKey = ''; this.locationForm = this.emptyLocation(); this.routeForm = this.emptyRoute(); this.formError = ''; this.mapErrorMessage = ''; this.mapSearchMessage = ''; this.coordinateValidationMessage = '';
  }

  editLocation(item: LocationRecord): void {
    this.editingId = item.id; this.locationKey = item.clave; this.locationForm = { nombre: item.nombre, tipo: item.tipo, latitud: item.latitud, longitud: item.longitud, activa: item.activa }; this.formError = ''; this.mapErrorMessage = ''; this.mapSearchMessage = ''; this.coordinateValidationMessage = '';
  }

  editRoute(item: RouteRecord): void {
    this.editingId = item.id;
    this.originalRouteEndpoints = { origenId: item.origenUbicacionId, destinoId: item.destinoUbicacionId };
    this.routeEstimatePending = false;
    this.routeForm = { codigo: item.codigo, origenId: item.origenUbicacionId, destinoId: item.destinoUbicacionId, activa: item.activa };
    this.formError = '';
  }

  save(): void {
    if (this.saving) return;
    if (this.tab === 'rutas' && this.routeForm.origenId === this.routeForm.destinoId) { this.formError = 'El origen y el destino deben ser distintos.'; return; }
    if (this.tab === 'ubicaciones' && !this.getLocationPoint()) { this.coordinateValidationMessage = 'Captura una latitud entre −90 y 90 y una longitud entre −180 y 180.'; this.formError = this.coordinateValidationMessage; return; }
    this.saving = true; this.formError = '';
    this.routeEstimatePending = this.tab === 'rutas' && (!this.editingId
      || this.originalRouteEndpoints?.origenId !== this.routeForm.origenId
      || this.originalRouteEndpoints?.destinoId !== this.routeForm.destinoId);
    const payload = this.tab === 'ubicaciones'
      ? { nombre: this.locationForm.nombre.trim(), tipo: this.locationForm.tipo.trim(), latitud: Number(this.locationForm.latitud), longitud: Number(this.locationForm.longitud), ...(this.editingId ? { activa: this.locationForm.activa } : {}) }
      : { codigoRuta: this.routeForm.codigo.trim(), origenUbicacionId: this.routeForm.origenId, destinoUbicacionId: this.routeForm.destinoId, ...(this.editingId ? { activa: this.routeForm.activa } : {}) };
    const resource = this.tab;
    const request = this.editingId ? this.api.update(resource, this.editingId, payload) : this.api.create(resource, payload);
    request.subscribe({ next: () => { this.saving = false; this.routeEstimatePending = false; this.hideModal('locations-routes-modal'); this.load(); }, error: (error: unknown) => { this.saving = false; this.routeEstimatePending = false; this.formError = resource === 'rutas' ? this.safeRouteSaveError(error) : this.safeError(error); this.changeDetector.markForCheck(); } });
  }

  askDeactivate(item: LocationRecord | RouteRecord): void {
    this.deactivateTarget = { id: item.id, label: this.tab === 'ubicaciones' ? (item as LocationRecord).nombre : (item as RouteRecord).codigo };
  }

  confirmDeactivate(): void {
    if (!this.deactivateTarget) return;
    this.saving = true;
    this.api.deactivate(this.tab, this.deactivateTarget.id).subscribe({ next: () => { this.saving = false; this.deactivateTarget = null; this.hideModal('locations-routes-deactivate-modal'); this.load(); }, error: (error: unknown) => { this.saving = false; this.deactivateTarget = null; this.hideModal('locations-routes-deactivate-modal'); this.errorMessage = this.safeError(error); this.changeDetector.markForCheck(); } });
  }

  onLocationModalShown(): void {
    if (this.tab !== 'ubicaciones') return;
    this.locationModalOpen = true;
    this.mapErrorMessage = '';
    this.mapSearchMessage = '';
    this.mapLoadState = 'loading';
    this.registerAuthFailureHandler();
    void this.initializeLocationMap();
  }

  onLocationModalHidden(): void {
    this.locationModalOpen = false;
    this.mapGeneration++;
    this.placeSelectionSequence++;
    this.mapLoadState = 'idle';
    this.mapErrorMessage = '';
    this.mapSearchMessage = '';
    this.unregisterAuthFailureHandler();
    this.removeMapListeners();
    if (this.marker) this.marker.map = null;
    this.marker = null;
    this.markerConstructor = null;
    this.mapInstance = null;
    this.autocompleteElement?.remove();
    this.autocompleteElement = null;
  }

  onManualCoordinatesChanged(): void {
    this.coordinateValidationMessage = '';
    const point = this.getLocationPoint();
    if (!point) {
      if (this.locationForm.latitud !== null || this.locationForm.longitud !== null) {
        this.coordinateValidationMessage = 'Revisa los rangos de latitud y longitud.';
      }
      if (this.marker) this.marker.map = null;
      return;
    }
    this.setLocationPoint(point);
    if (this.mapInstance) {
      this.mapInstance.setCenter(point);
      this.mapInstance.setZoom(15);
    }
    this.mapSearchMessage = '';
  }

  private async initializeLocationMap(): Promise<void> {
    const generation = ++this.mapGeneration;
    const key = environment.mapsBrowserKey;
    try {
      if (!this.mapCanvas?.nativeElement || !this.placeSearchHost?.nativeElement) {
        throw new Error('El contenedor del mapa no está disponible.');
      }
      if (!key) throw new Error('La clave DEV de Google Maps no está configurada.');
      const googleMaps = await this.withTimeout(LocationsRoutesComponent.loadGoogleMapsSdk(key), 15_000);
      if (!this.isActiveMap(generation)) return;
      // Maps is the core interaction. Search and advanced markers are optional
      // enhancements; their failure must not prevent selecting a point on map.
      const mapsLibraryResult = await this.withTimeout(googleMaps.importLibrary('maps'), 15_000);
      if (!this.isActiveMap(generation)) return;

      const mapsLibrary = mapsLibraryResult as GoogleMapsLibrary;
      const selectedPoint = this.getLocationPoint();
      const initialMapCenter = selectedPoint ?? { lat: 17.962334, lng: -102.197981 };
      this.mapInstance = new mapsLibrary.Map(this.mapCanvas.nativeElement, {
        center: initialMapCenter,
        zoom: selectedPoint ? 15 : 10,
        mapId: 'DEMO_MAP_ID',
        mapTypeControl: false,
        streetViewControl: false,
        fullscreenControl: false,
        clickableIcons: false,
      });

      this.mapClickListener = this.mapInstance.addListener('click', (event) => {
        const point = this.toCoordinate(event.latLng);
        if (point) this.setLocationPoint(point);
      });
      if (selectedPoint) this.setLocationPoint(selectedPoint);
      this.mapLoadState = 'ready';
      this.changeDetector.markForCheck();

      try {
        const markerLibraryResult = await this.withTimeout(googleMaps.importLibrary('marker'), 15_000);
        if (!this.isActiveMap(generation)) return;
        this.markerConstructor = (markerLibraryResult as GoogleMarkerLibrary).AdvancedMarkerElement;
        const currentPoint = this.getLocationPoint();
        if (currentPoint) this.setLocationPoint(currentPoint);
      } catch {
        this.mapSearchMessage = 'El mapa está disponible, pero no se pudo habilitar el marcador. Puedes hacer clic en el mapa o capturar las coordenadas manualmente.';
      }

      try {
        const placesLibraryResult = await this.withTimeout(googleMaps.importLibrary('places'), 15_000);
        if (!this.isActiveMap(generation)) return;
        const placesLibrary = placesLibraryResult as GooglePlacesLibrary;
        const autocomplete = new placesLibrary.PlaceAutocompleteElement();
        autocomplete.setAttribute('placeholder', 'Buscar dirección');
        autocomplete.setAttribute('aria-label', 'Buscar dirección');
        autocomplete.classList.add('location-place-autocomplete');
        autocomplete.addEventListener('gmp-select', (event: Event) => void this.onPlaceSelected(event as GooglePlaceSelectEvent, generation));
        autocomplete.addEventListener('gmp-error', () => {
          this.mapSearchMessage = 'No fue posible completar la búsqueda. Inténtalo de nuevo o captura las coordenadas manualmente.';
          this.changeDetector.markForCheck();
        });
        this.placeSearchHost.nativeElement.replaceChildren(autocomplete);
        this.autocompleteElement = autocomplete;
      } catch {
        this.mapSearchMessage = 'El mapa está disponible, pero la búsqueda de direcciones no. Puedes seleccionar un punto en el mapa o capturar las coordenadas manualmente.';
      }
      this.changeDetector.markForCheck();
    } catch {
      if (!this.isActiveMap(generation)) return;
      this.mapLoadState = 'unavailable';
      this.mapErrorMessage = 'El mapa no está disponible. Puedes capturar las coordenadas manualmente.';
      this.removeMapListeners();
      if (this.marker) this.marker.map = null;
      this.changeDetector.markForCheck();
    }
  }

  private async onPlaceSelected(event: GooglePlaceSelectEvent, generation: number): Promise<void> {
    const selectionSequence = ++this.placeSelectionSequence;
    const prediction = event.placePrediction;
    if (!prediction) {
      this.mapSearchMessage = 'Selecciona una dirección de la lista de sugerencias.';
      this.changeDetector.markForCheck();
      return;
    }
    try {
      const place = prediction.toPlace();
      await this.withTimeout(place.fetchFields({ fields: ['location'] }), 15_000);
      if (!this.isActiveMap(generation) || selectionSequence !== this.placeSelectionSequence) return;
      const point = this.toCoordinate(place.location);
      if (!point || !this.mapInstance) {
        this.mapSearchMessage = 'El resultado no incluye coordenadas. Elige otra sugerencia o captura las coordenadas manualmente.';
        this.changeDetector.markForCheck();
        return;
      }
      this.mapInstance.setCenter(point);
      this.mapInstance.setZoom(16);
      this.setLocationPoint(point);
      this.mapSearchMessage = '';
    } catch {
      if (!this.isActiveMap(generation) || selectionSequence !== this.placeSelectionSequence) return;
      this.mapSearchMessage = 'No fue posible obtener las coordenadas de esa dirección. Inténtalo de nuevo o captura las coordenadas manualmente.';
    }
    this.changeDetector.markForCheck();
  }

  private setLocationPoint(point: Coordinate): void {
    const normalized = { lat: Number(point.lat.toFixed(6)), lng: Number(point.lng.toFixed(6)) };
    if (!this.isValidCoordinate(normalized)) return;
    this.locationForm.latitud = normalized.lat;
    this.locationForm.longitud = normalized.lng;
    this.coordinateValidationMessage = '';
    if (this.marker && this.mapInstance) {
      this.marker.position = normalized;
      this.marker.map = this.mapInstance;
    } else if (this.markerConstructor && this.mapInstance) {
      this.marker = new this.markerConstructor({
        map: this.mapInstance,
        position: normalized,
        title: 'Ubicación seleccionada',
        gmpDraggable: true,
      });
      this.markerDragListener = () => {
        const point = this.toCoordinate(this.marker?.position);
        if (point) this.setLocationPoint(point);
      };
      this.marker.addEventListener('gmp-dragend', this.markerDragListener);
    }
    this.changeDetector.markForCheck();
  }

  private getLocationPoint(): Coordinate | null {
    const { latitud, longitud } = this.locationForm;
    if (latitud === null || longitud === null || !Number.isFinite(latitud) || !Number.isFinite(longitud)) return null;
    const point = { lat: Number(latitud), lng: Number(longitud) };
    return this.isValidCoordinate(point) ? point : null;
  }

  private isValidCoordinate(point: Coordinate): boolean {
    return Number.isFinite(point.lat) && point.lat >= -90 && point.lat <= 90
      && Number.isFinite(point.lng) && point.lng >= -180 && point.lng <= 180;
  }

  private toCoordinate(value: GoogleCoordinate | null | undefined): Coordinate | null {
    if (!value) return null;
    const candidate = value as { lat: number | (() => number); lng: number | (() => number) };
    const point = {
      lat: typeof candidate.lat === 'function' ? candidate.lat() : candidate.lat,
      lng: typeof candidate.lng === 'function' ? candidate.lng() : candidate.lng,
    };
    return this.isValidCoordinate(point) ? point : null;
  }

  private isActiveMap(generation: number): boolean {
    return this.locationModalOpen && generation === this.mapGeneration;
  }

  private registerAuthFailureHandler(): void {
    if (this.authFailureRegistered) return;
    LocationsRoutesComponent.authFailureSubscribers.add(this.onMapsAuthFailure);
    const googleWindow = window as unknown as GoogleMapsWindow;
    googleWindow.gm_authFailure = () => LocationsRoutesComponent.authFailureSubscribers.forEach((listener) => listener());
    this.authFailureRegistered = true;
  }

  private unregisterAuthFailureHandler(): void {
    if (!this.authFailureRegistered) return;
    LocationsRoutesComponent.authFailureSubscribers.delete(this.onMapsAuthFailure);
    this.authFailureRegistered = false;
  }

  private removeMapListeners(): void {
    this.mapClickListener?.remove();
    this.mapClickListener = null;
    if (this.marker && this.markerDragListener) this.marker.removeEventListener('gmp-dragend', this.markerDragListener);
    this.markerDragListener = null;
    this.markerConstructor = null;
  }

  private async withTimeout<T>(promise: Promise<T>, milliseconds: number): Promise<T> {
    let timer: number | undefined;
    try {
      return await Promise.race([
        promise,
        new Promise<never>((_, reject) => {
          timer = window.setTimeout(() => reject(new Error('La operación del mapa tardó demasiado.')), milliseconds);
        }),
      ]);
    } finally {
      if (timer !== undefined) window.clearTimeout(timer);
    }
  }

  private static loadGoogleMapsSdk(apiKey: string): Promise<GoogleMapsNamespace> {
    const googleWindow = window as unknown as GoogleMapsWindow;
    if (googleWindow.google?.maps?.importLibrary) return Promise.resolve(googleWindow.google.maps);
    if (this.mapsSdkPromise) return this.mapsSdkPromise;

    this.mapsSdkPromise = new Promise<GoogleMapsNamespace>((resolve, reject) => {
      const script = document.createElement('script');
      const cleanup = (): void => {
        window.clearTimeout(timer);
        delete googleWindow.__ruttoMapsReady;
        script.onerror = null;
      };
      const fail = (message: string): void => {
        cleanup();
        script.remove();
        reject(new Error(message));
      };
      const timer = window.setTimeout(() => fail('La carga de Maps JavaScript API tardó demasiado.'), 15_000);
      googleWindow.__ruttoMapsReady = () => {
        const loadedMaps = googleWindow.google?.maps;
        if (!loadedMaps?.importLibrary) {
          fail('Maps JavaScript API no quedó disponible.');
          return;
        }
        cleanup();
        resolve(loadedMaps);
      };
      script.dataset['ruttoMapsSdk'] = 'true';
      script.async = true;
      script.defer = true;
      // With loading=async the script load event precedes Maps readiness.
      // Google invokes this callback only after importLibrary is available.
      script.src = `https://maps.googleapis.com/maps/api/js?key=${encodeURIComponent(apiKey)}&v=weekly&loading=async&callback=__ruttoMapsReady`;
      script.onerror = () => fail('No fue posible cargar Maps JavaScript API.');
      document.head.appendChild(script);
    }).catch((error: unknown) => {
      this.mapsSdkPromise = null;
      throw error;
    });
    return this.mapsSdkPromise;
  }

  private emptyLocation(): LocationForm { return { nombre: '', tipo: '', latitud: null, longitud: null, activa: true }; }
  private emptyRoute(): RouteForm { return { codigo: '', origenId: '', destinoId: '', activa: true }; }
  private safeError(error: unknown): string {
    if (error instanceof TimeoutError) return 'El catálogo tardó demasiado en responder. Verifica la conexión e inténtalo de nuevo.';
    if (error instanceof HttpErrorResponse && error.status === 403) return 'Tu sesión no tiene permiso para administrar este catálogo.';
    if (error instanceof HttpErrorResponse && error.status === 503) return 'El servicio de catálogos no está disponible. Intenta de nuevo.';
    if (error instanceof HttpErrorResponse && error.status === 409) return error.error?.code === 'IN_USE' ? 'No se puede dar de baja: hay rutas activas que usan esta ubicación.' : 'El código ya existe o el registro no se puede modificar en este estado.';
    if (error instanceof HttpErrorResponse && error.status === 400) return 'Revisa los datos y confirma que las coordenadas y ubicaciones sean válidas.';
    if (error instanceof HttpErrorResponse && error.status === 403) return 'Tu sesión no tiene permiso para administrar este catálogo.';
    return 'No fue posible guardar los cambios. Verifica la conexión e inténtalo de nuevo.';
  }
  private safeRouteSaveError(error: unknown): string {
    if (error instanceof HttpErrorResponse && error.status === 503) return 'No fue posible calcular y guardar la ruta. Revisa la conexión con el servicio de rutas e inténtalo de nuevo.';
    return this.safeError(error);
  }
  private hideModal(id: string): void {
    const element = document.getElementById(id);
    if (element) window.bootstrap?.Modal.getOrCreateInstance(element).hide();
  }
}
