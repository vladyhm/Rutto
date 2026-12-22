import { Component, EventEmitter, Input, OnChanges, OnDestroy, Output, SimpleChanges } from '@angular/core';

export type RuttoAlertVariant = 'danger' | 'success' | 'warning' | 'info';

@Component({
  selector: 'rutto-transient-alert',
  template: `
    @if (visible && message) {
      <div class="alert d-flex align-items-start justify-content-between gap-3" [class.alert-danger]="variant === 'danger'" [class.alert-success]="variant === 'success'" [class.alert-warning]="variant === 'warning'" [class.alert-info]="variant === 'info'" [attr.role]="variant === 'danger' ? 'alert' : 'status'" aria-live="polite">
        <span class="flex-grow-1">{{ message }}</span>
        <div class="d-flex align-items-center gap-2">
          <ng-content></ng-content>
          <button class="btn-close" type="button" aria-label="Cerrar alerta" title="Cerrar alerta" (click)="close()"></button>
        </div>
      </div>
    }
  `,
  styles: [`
    :host { display: block; }
    .alert { margin-bottom: 0; }
    .btn-close { flex: 0 0 auto; padding: 0.45rem; }
  `],
})
export class TransientAlertComponent implements OnChanges, OnDestroy {
  @Input() message = '';
  @Input() variant: RuttoAlertVariant = 'danger';
  @Input() durationMs = 6000;
  @Output() dismissed = new EventEmitter<void>();

  visible = false;
  private dismissTimer: ReturnType<typeof setTimeout> | null = null;

  ngOnChanges(changes: SimpleChanges): void {
    if (changes['message'] || changes['durationMs']) this.startTimer();
  }

  ngOnDestroy(): void {
    this.clearTimer();
  }

  close(): void {
    this.clearTimer();
    if (!this.visible) return;
    this.visible = false;
    this.dismissed.emit();
  }

  private startTimer(): void {
    this.clearTimer();
    this.visible = Boolean(this.message);
    if (!this.visible || this.durationMs <= 0) return;
    this.dismissTimer = setTimeout(() => this.close(), this.durationMs);
  }

  private clearTimer(): void {
    if (this.dismissTimer !== null) clearTimeout(this.dismissTimer);
    this.dismissTimer = null;
  }
}
