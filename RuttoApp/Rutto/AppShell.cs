namespace Rutto
{
    public class AppShell : Shell
    {
        private readonly Rutto.Services.AuthSessionService _session;
        private readonly IDispatcherTimer _sessionTimer;

        public AppShell(Rutto.Services.AuthSessionService session)
        {
            _session = session;
            Title = "RUTTO";
            FlyoutBehavior = FlyoutBehavior.Disabled;
            Shell.SetNavBarIsVisible(this, false);

            Routing.RegisterRoute("registro-jornada", typeof(Screens.RegistroJornadaPage));
            Routing.RegisterRoute("incidencias", typeof(Screens.IncidenciasPage));
            Routing.RegisterRoute("jornadas-registradas", typeof(Screens.JornadasRegistradasPage));

            Items.Add(new ShellContent
            {
                Title = "Iniciar sesión",
                Route = "login",
                ContentTemplate = new DataTemplate(() => App.Current!.Handler!.MauiContext!.Services.GetRequiredService<Screens.LoginPage>())
            });
            Navigating += OnNavigating;
            _sessionTimer = Dispatcher.CreateTimer();
            _sessionTimer.Interval = TimeSpan.FromSeconds(30);
            _sessionTimer.IsRepeating = true;
            _sessionTimer.Tick += async (_, _) =>
            {
                var current = CurrentState.Location.OriginalString.Trim('/').Split('/', StringSplitOptions.RemoveEmptyEntries).LastOrDefault();
                var sessionValid = await _session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));
                if (!sessionValid && current is "registro-jornada" or "incidencias" or "jornadas-registradas")
                    await GoToAsync("//login");
            };
            _sessionTimer.Start();
        }

        private void OnNavigating(object? sender, ShellNavigatingEventArgs args)
        {
            if (!Rutto.Services.AuthRoutePolicy.CanNavigate(
                    args.Target.Location.OriginalString,
                    _session.IsAuthenticated,
                    _session.IsAllowed))
                args.Cancel();
        }

        public async Task LogoutAsync()
        {
            await _session.SignOutAsync();
            await GoToAsync("//login");
        }
    }
}
