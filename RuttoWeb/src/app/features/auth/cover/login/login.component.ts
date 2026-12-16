import { AfterViewInit, ChangeDetectionStrategy, Component, ElementRef, OnInit, signal, ViewChild } from '@angular/core';
import { FormsModule, NgForm } from '@angular/forms';
import { Router } from '@angular/router';
import { firstValueFrom } from 'rxjs';

import { AuthSessionService } from '../../../../core/auth/auth-session.service';
import {
  GoogleIdentityService,
  GoogleSignInError,
} from '../../../../core/auth/google-identity.service';

@Component({
  selector: 'app-login',
  imports: [FormsModule],
  templateUrl: './login.component.html',
  styleUrl: './login.component.scss',
  changeDetection: ChangeDetectionStrategy.Eager,
})
export class LoginComponent implements OnInit, AfterViewInit {
  @ViewChild('googleButtonHost') private googleButtonHost?: ElementRef<HTMLDivElement>;

  readonly submitting = signal(false);
  readonly errorMessage = signal('');
  readonly googlePreparing = signal(true);
  readonly googleRetryRequiresReload = signal(false);
  readonly username = signal('');
  readonly password = signal('');
  readonly rememberSession = signal(false);

  constructor(
    private readonly auth: AuthSessionService,
    private readonly google: GoogleIdentityService,
    private readonly router: Router,
  ) {}

  ngOnInit(): void {
    void this.restoreRememberedSession();
  }

  ngAfterViewInit(): void {
    void this.prepareGoogleButton();
  }

  async submitCredentials(form: NgForm): Promise<void> {
    if (form.invalid || this.submitting()) return;

    this.submitting.set(true);
    this.errorMessage.set('');

    try {
      await firstValueFrom(
        this.auth.loginWithCredentials(
          { userName: this.username().trim(), password: this.password() },
          this.rememberSession(),
        ),
      );
      this.password.set('');
      await this.router.navigateByUrl('/principal');
    } catch (error: unknown) {
      this.password.set('');
      this.errorMessage.set(
        error instanceof Error && error.message === 'ROLE_NOT_AUTHORIZED'
          ? 'Tu cuenta no tiene el rol Administrador requerido para acceder a RUTTO.'
          : 'No fue posible iniciar sesión. Verifica tus datos e inténtalo de nuevo.',
      );
    } finally {
      this.submitting.set(false);
    }
  }

  async prepareGoogleButton(): Promise<void> {
    const host = this.googleButtonHost?.nativeElement;
    if (!host) return;
    this.googlePreparing.set(true);
    try {
      await this.google.prepareButton(
        host,
        () => this.rememberSession(),
        async () => {
          this.submitting.set(false);
          this.password.set('');
          await this.router.navigateByUrl('/principal');
        },
        (error) => this.handleGoogleLoginError(error, true),
      );
      this.errorMessage.set('');
    } catch (error: unknown) {
      this.handleGoogleLoginError(error, false);
    } finally {
      this.googlePreparing.set(false);
    }
  }

  reloadForGoogleRetry(): void {
    window.location.reload();
  }

  private handleGoogleLoginError(error: unknown, credentialWasUsed: boolean): void {
    this.submitting.set(false);
    this.password.set('');
    this.errorMessage.set(
      error instanceof GoogleSignInError && error.code === 'not-configured'
        ? 'El inicio de sesión con Google aún no está configurado para DEV.'
        : error instanceof Error && error.message === 'ROLE_NOT_AUTHORIZED'
          ? 'Tu cuenta no tiene el rol Administrador requerido para acceder a RUTTO.'
          : 'No fue posible iniciar sesión con Google. Recarga la página e inténtalo de nuevo.',
    );
    this.googleRetryRequiresReload.set(credentialWasUsed);
  }

  private async restoreRememberedSession(): Promise<void> {
    if (await this.auth.restoreSession()) {
      await this.router.navigateByUrl('/principal', { replaceUrl: true });
    }
  }
}
