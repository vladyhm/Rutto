import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectionStrategy, ChangeDetectorRef, Component, inject, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Observable, finalize, map, TimeoutError } from 'rxjs';

import { RuttoShellStateService } from '../../../core/shell/rutto-shell-state.service';

import {
  CatalogStateFilter,
  CatalogList,
  OperatorRecord,
  RuttoCatalogApiService,
  UnitRecord,
} from '../../../core/catalogs/rutto-catalog-api.service';

type CatalogTab = 'operadores' | 'unidades';
interface CatalogForm {
  codigo: string;
  nombreCompleto: string;
  telefono: string;
  placas: string;
  marca: string;
  modelo: string;
  activo: boolean;
}

const emptyForm = (): CatalogForm => ({ codigo: '', nombreCompleto: '', telefono: '', placas: '', marca: '', modelo: '', activo: true });

declare global {
  interface Window {
    bootstrap?: { Modal: { getOrCreateInstance(element: Element): { hide(): void } } };
  }
}

@Component({
  selector: 'app-operators-units',
  imports: [FormsModule, RouterLink],
  templateUrl: './operators-units.component.html',
  styleUrl: './operators-units.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class OperatorsUnitsComponent implements OnInit {
  readonly shell = inject(RuttoShellStateService);

  tab: CatalogTab = 'operadores';
  operators: OperatorRecord[] = [];
  units: UnitRecord[] = [];
  search = '';
  state: CatalogStateFilter = 'all';
  loading = false;
  saving = false;
  editingId: string | null = null;
  form = emptyForm();
  errorMessage = '';
  formError = '';
  deactivateTarget: { id: string; label: string } | null = null;
  private loadSequence = 0;

  constructor(
    private readonly api: RuttoCatalogApiService,
    private readonly changeDetector: ChangeDetectorRef,
  ) {}

  ngOnInit(): void { this.load(); }

  selectTab(tab: CatalogTab): void { this.tab = tab; this.search = ''; this.state = 'all'; this.load(); }

  // Give each catalog request a bounded lifetime and release the view state on every completion.
  load(): void {
    const requestSequence = ++this.loadSequence;
    const resource = this.tab;
    this.loading = true;
    this.errorMessage = '';
    const request: Observable<CatalogList<OperatorRecord | UnitRecord>> = resource === 'operadores'
      ? this.api.list<OperatorRecord>('operadores', this.search, this.state).pipe(
          map((result) => ({ ...result, items: result.items as (OperatorRecord | UnitRecord)[] })),
        )
      : this.api.list<UnitRecord>('unidades', this.search, this.state).pipe(
          map((result) => ({ ...result, items: result.items as (OperatorRecord | UnitRecord)[] })),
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
        if (resource === 'operadores') this.operators = result.items as OperatorRecord[];
        else this.units = result.items as UnitRecord[];
      },
      error: (error: unknown) => {
        if (requestSequence === this.loadSequence) this.errorMessage = this.safeError(error);
      },
    });
  }

  openCreate(): void { this.editingId = null; this.form = emptyForm(); this.formError = ''; }

  editOperator(item: OperatorRecord): void {
    this.editingId = item.id; this.form = { ...emptyForm(), codigo: item.codigo, nombreCompleto: item.nombreCompleto, telefono: item.telefono ?? '', activo: item.activo }; this.formError = '';
  }

  editUnit(item: UnitRecord): void {
    this.editingId = item.id; this.form = { ...emptyForm(), codigo: item.codigo, placas: item.placas, marca: item.marca ?? '', modelo: item.modelo ?? '', activo: item.activa }; this.formError = '';
  }

  save(): void {
    if (this.saving) return;
    this.saving = true; this.formError = '';
    const resource = this.tab;
    const payload = resource === 'operadores'
      ? { codigoOperador: this.form.codigo.trim(), nombreCompleto: this.form.nombreCompleto.trim(), telefono: this.form.telefono.trim() || null, ...(this.editingId ? { activo: this.form.activo } : {}) }
      : { codigoUnidad: this.form.codigo.trim(), placas: this.form.placas.trim(), marca: this.form.marca.trim() || null, modelo: this.form.modelo.trim() || null, ...(this.editingId ? { activa: this.form.activo } : {}) };
    const request = this.editingId
      ? this.api.update(resource, this.editingId, payload)
      : this.api.create(resource, payload);
    request.subscribe({
      next: () => { this.saving = false; this.hideModal('operators-units-modal'); this.load(); },
      error: (error: unknown) => { this.saving = false; this.formError = this.safeError(error); this.changeDetector.markForCheck(); },
    });
  }

  askDeactivate(item: OperatorRecord | UnitRecord): void {
    this.deactivateTarget = { id: item.id, label: this.tab === 'operadores' ? (item as OperatorRecord).nombreCompleto : (item as UnitRecord).codigo };
  }

  confirmDeactivate(): void {
    if (!this.deactivateTarget) return;
    this.saving = true;
    this.api.deactivate(this.tab, this.deactivateTarget.id).subscribe({
      next: () => { this.saving = false; this.deactivateTarget = null; this.hideModal('operators-units-deactivate-modal'); this.load(); },
      error: (error: unknown) => { this.saving = false; this.deactivateTarget = null; this.hideModal('operators-units-deactivate-modal'); this.errorMessage = this.safeError(error); this.changeDetector.markForCheck(); },
    });
  }

  private safeError(error: unknown): string {
    if (error instanceof TimeoutError) return 'El catálogo tardó demasiado en responder. Verifica la conexión e inténtalo de nuevo.';
    if (error instanceof HttpErrorResponse && error.status === 409) return 'El código ya existe o el registro no se puede modificar en este estado.';
    if (error instanceof HttpErrorResponse && error.status === 400) return 'Revisa los datos ingresados y sus límites permitidos.';
    if (error instanceof HttpErrorResponse && error.status === 403) return 'Tu sesión no tiene permiso para administrar este catálogo.';
    return 'No fue posible guardar los cambios. Verifica la conexión e inténtalo de nuevo.';
  }

  private hideModal(id: string): void {
    const element = document.getElementById(id);
    if (element) window.bootstrap?.Modal.getOrCreateInstance(element).hide();
  }
}
