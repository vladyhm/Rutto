import { ComponentFixture, TestBed } from '@angular/core/testing';

import { LoginComponent } from './login.component';

describe('LoginComponent', () => {
  let fixture: ComponentFixture<LoginComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [LoginComponent],
    }).compileComponents();

    fixture = TestBed.createComponent(LoginComponent);
    fixture.detectChanges();
  });

  it('shows only the Google social sign-in icon', () => {
    const element: HTMLElement = fixture.nativeElement;

    expect(element.querySelectorAll('.google-login').length).toBe(1);
    expect(element.textContent).not.toContain('Facebook');
    expect(element.textContent).not.toContain('Apple');
  });

  it('keeps the form and Google button from submitting', () => {
    const element: HTMLElement = fixture.nativeElement;
    const form = element.querySelector('form');
    const googleButton = element.querySelector('.google-login');

    const submit = new Event('submit', { bubbles: true, cancelable: true });
    expect(form?.dispatchEvent(submit)).toBeFalse();
    expect(submit.defaultPrevented).toBeTrue();
    expect(element.querySelector('button[type="submit"]')).not.toBeNull();
    expect(googleButton?.getAttribute('type')).toBe('button');
    expect(element.querySelector('a[href]')).toBeNull();
  });

  it('uses the RUTTO brand asset', () => {
    const element: HTMLElement = fixture.nativeElement;
    const logo = element.querySelector<HTMLImageElement>('.rutto-logo');

    expect(logo?.getAttribute('src')).toBe('assets/img/branding/rutto.png');
    expect(logo?.getAttribute('alt')).toBe('RUTTO');
  });
});
