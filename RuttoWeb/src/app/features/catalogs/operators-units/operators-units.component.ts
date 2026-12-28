import { HttpErrorResponse } from '@angular/common/http';
import { ChangeDetectionStrategy, ChangeDetectorRef, Component, inject, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Observable, finalize, map, TimeoutError } from 'rxjs';

import { AuthSessionService } from '../../../core/auth/auth-session.service';
import { RuttoShellStateService } from '../../../core/shell/rutto-shell-state.service';

import {
  CatalogStateFilter,
  CatalogList,
  OperatorRecord,
  MobileAccountOption,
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
  private readonly auth = inject(AuthSessionService);
  get canEditCatalog(): boolean { return this.auth.session()?.roles.includes('Administrador') ?? false; }
  get canLinkAccount(): boolean { return this.auth.session()?.canManageOperatorLinks ?? false; }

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
  mobileAccounts: MobileAccountOption[] = [];
  mobileAccountId = '';
  mobileAccountOriginal = '';
  hasOriginalLink = false;
  mobileAccountsLoading = false;
  mobileAccountsError = '';
  private accountSequence = 0;
  deactivateTarget: { id: string; label: string } | null = null;
  private loadSequence = 0;

  constructor(
    private readonly api: RuttoCatalogApiService,
    private readonly changeDetector: ChangeDetectorRef,
  ) {}

  ngOnInit(): void { this.load(); }

  selectTab(tab: CatalogTab): void { if (!this.canEditCatalog && tab === 'unidades') return; this.tab = tab; this.search = ''; this.state = 'all'; this.load(); }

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

  openCreate(): void {
    this.editingId = null; this.form = emptyForm(); this.formError = '';
    if (this.tab === 'operadores') {
      this.mobileAccountId = ''; this.mobileAccountOriginal = ''; this.hasOriginalLink = false;
      if (this.canLinkAccount) this.loadMobileAccounts();
    }
  }

  loadMobileAccounts(): void {
    const sequence = ++this.accountSequence;
    this.mobileAccountsLoading = true; this.mobileAccountsError = ''; this.mobileAccounts = [];
    this.api.mobileAccounts(this.editingId).pipe(finalize(() => {
      if (sequence === this.accountSequence) {
        this.mobileAccountsLoading = false; this.changeDetector.markForCheck();
      }
    })).subscribe({
      next: accounts => { if (sequence === this.accountSequence) this.mobileAccounts = accounts; },
      error: () => {
        if (sequence === this.accountSequence) {
          this.mobileAccountsError = 'No se pudieron consultar las cuentas de esta compañía.';
          this.changeDetector.markForCheck();
        }
      },
    });
  }

  editOperator(item: OperatorRecord): void {
    this.editingId = item.id; this.form = { ...emptyForm(), codigo: item.codigo, nombreCompleto: item.nombreCompleto, telefono: item.telefono ?? '', activo: item.activo }; this.formError = '';
    this.mobileAccountOriginal = item.usuarioId ?? (item.tieneVinculo ? '__unavailable__' : '');
    this.mobileAccountId = this.mobileAccountOriginal;
    this.hasOriginalLink = item.tieneVinculo ?? !!item.usuarioId;
    if (this.canLinkAccount) this.loadMobileAccounts();
  }

  editUnit(item: UnitRecord): void {
    this.editingId = item.id; this.form = { ...emptyForm(), codigo: item.codigo, placas: item.placas, marca: item.marca ?? '', modelo: item.modelo ?? '', activo: item.activa }; this.formError = '';
  }

  save(): void {
    if (this.saving) return;
    const resource = this.tab;
    if (resource === 'operadores' && this.editingId && this.hasOriginalLink &&
        this.mobileAccountId !== this.mobileAccountOriginal &&
        !window.confirm(this.mobileAccountId ? '¿Cambiar la cuenta vinculada a este operador?' : '¿Desvincular la cuenta de este operador?')) return;
    this.saving = true; this.formError = '';
    const payload = resource === 'operadores'
      ? { codigoOperador: this.form.codigo.trim(), nombreCompleto: this.form.nombreCompleto.trim(), telefono: this.form.telefono.trim() || null,
          ...(this.editingId ? { activo: this.form.activo } : {}),
          ...(this.mobileAccountId !== this.mobileAccountOriginal
            ? (this.mobileAccountId ? { operatorUserId: this.mobileAccountId } : { clearUserLink: true }) : {}) }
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
    if (error instanceof HttpErrorResponse && error.status === 409) {
      if (error.error?.code === 'ACCOUNT_ASSIGNED') return 'La cuenta ya está vinculada a otro operador de esta compañía.';
      return 'El código ya existe o el registro no se puede modificar en este estado.';
    }
    if (error instanceof HttpErrorResponse && error.error?.code === 'ACCOUNT_UNAVAILABLE') return 'La cuenta ya no está disponible para esta compañía.';
    if (error instanceof HttpErrorResponse && error.status === 400) return 'Revisa los datos ingresados y sus límites permitidos.';
    if (error instanceof HttpErrorResponse && error.status === 403) return 'Tu sesión no tiene permiso para administrar este catálogo.';
    return 'No fue posible guardar los cambios. Verifica la conexión e inténtalo de nuevo.';
  }

  private hideModal(id: string): void {
    const element = document.getElementById(id);
    if (element) window.bootstrap?.Modal.getOrCreateInstance(element).hide();
  }
}
