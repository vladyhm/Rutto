import { Injectable, signal } from '@angular/core';
import { Router } from '@angular/router';
import { finalize } from 'rxjs';

import { AuthSessionService } from '../auth/auth-session.service';

@Injectable({ providedIn: 'root' })
export class RuttoShellStateService {
  readonly sidebarCollapsed = signal(false);
  readonly sidebarHovered = signal(false);
  readonly profileMenuOpen = signal(false);

  constructor(
    private readonly authSession: AuthSessionService,
    private readonly router: Router,
  ) {}

  canEditCatalog(): boolean {
    return this.authSession.session()?.roles.includes('Administrador') ?? false;
  }

  canAccessOperators(): boolean {
    return this.canEditCatalog() || this.authSession.session()?.canManageOperatorLinks === true;
  }

  toggleSidebar(): void {
    this.sidebarCollapsed.update((collapsed) => !collapsed);
    this.sidebarHovered.set(false);
  }

  expandSidebarOnHover(): void {
    if (this.sidebarCollapsed()) this.sidebarHovered.set(true);
  }

  collapseSidebarOnLeave(): void {
    this.sidebarHovered.set(false);
  }

  toggleProfileMenu(event: MouseEvent): void {
    event.stopPropagation();
    this.profileMenuOpen.update((open) => !open);
  }

  closeProfileMenu(): void {
    this.profileMenuOpen.set(false);
  }

  logout(): void {
    this.closeProfileMenu();
    this.authSession
      .logout()
      .pipe(finalize(() => void this.router.navigateByUrl('/')))
      .subscribe();
  }
}
