import { Injectable } from '@angular/core';
import { firstValueFrom } from 'rxjs';

import { environment } from '../../../environments/environment';
import { AuthSessionService } from './auth-session.service';

interface GoogleCredentialResponse {
  credential?: string;
}

interface GoogleIdentityApi {
  initialize(options: {
    client_id: string;
    nonce: string;
    callback: (response: GoogleCredentialResponse) => void;
  }): void;
  renderButton(parent: HTMLElement, options: {
    type: 'icon';
    theme: 'outline';
    size: 'large';
    shape: 'rectangular';
    width: number;
  }): void;
  cancel(): void;
}

declare global {
  interface Window {
    google?: { accounts?: { id?: GoogleIdentityApi } };
  }
}

let googleScriptPromise: Promise<void> | null = null;

export type GoogleSignInErrorCode = 'not-configured' | 'provider-unavailable';

export class GoogleSignInError extends Error {
  constructor(readonly code: GoogleSignInErrorCode) {
    super(code);
    this.name = 'GoogleSignInError';
  }
}

@Injectable({ providedIn: 'root' })
export class GoogleIdentityService {
  constructor(private readonly auth: AuthSessionService) {}

  async prepareButton(
    host: HTMLElement,
    remember: () => boolean,
    onAuthenticated: () => void | Promise<void>,
    onError: (error: unknown) => void,
  ): Promise<void> {
    const clientId = environment.googleClientId.trim();
    if (!clientId) throw new GoogleSignInError('not-configured');

    // Get a fresh, single-use nonce before rendering Google's own user-activated button.
    const challenge = await firstValueFrom(this.auth.createGoogleChallenge());
    await this.loadGoogleIdentityScript();

    const google = window.google?.accounts?.id;
    if (!google || !challenge.nonce) throw new GoogleSignInError('provider-unavailable');

    host.replaceChildren();
    google.initialize({
      client_id: clientId,
      nonce: challenge.nonce,
      callback: (response) => {
        if (!response.credential) {
          onError(new GoogleSignInError('provider-unavailable'));
          return;
        }

        void firstValueFrom(this.auth.loginWithGoogle(response.credential, remember()))
          .then(onAuthenticated)
          .catch(onError);
      },
    });

    google.renderButton(host, {
      type: 'icon',
      theme: 'outline',
      size: 'large',
      shape: 'rectangular',
      width: 44,
    });
  }

  cancel(): void {
    window.google?.accounts?.id?.cancel();
  }

  private loadGoogleIdentityScript(): Promise<void> {
    if (window.google?.accounts?.id) return Promise.resolve();
    if (googleScriptPromise) return googleScriptPromise;

    googleScriptPromise = new Promise<void>((resolve, reject) => {
      const script = document.createElement('script');
      script.src = 'https://accounts.google.com/gsi/client';
      script.async = true;
      script.defer = true;
      script.onload = () => resolve();
      script.onerror = () => {
        googleScriptPromise = null;
        reject(new GoogleSignInError('provider-unavailable'));
      };
      document.head.appendChild(script);
    });

    return googleScriptPromise;
  }
}
