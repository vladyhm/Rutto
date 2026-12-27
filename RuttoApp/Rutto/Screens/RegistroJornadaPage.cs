using Microsoft.Maui.Controls.Shapes;
using Microsoft.Extensions.DependencyInjection;
using Rutto.Controls;
using Rutto.Models;
using Rutto.Services;

namespace Rutto.Screens;

/// <summary>Registro de jornada basado en el contexto autorizado de la API.</summary>
public sealed class RegistroJornadaPage : ContentPage
{
    private JornadaActualResponse? _context;
    private readonly JornadaApiService _api;
    private readonly AuthSessionService _session;
    private readonly IDispatcherTimer _elapsedTimer;
    private Label? _elapsedLabel;
    private string? _loadMessage = "Cargando tu jornada…";

    public RegistroJornadaPage()
    {
        var services = Application.Current?.Handler?.MauiContext?.Services ?? throw new InvalidOperationException("Servicios no disponibles.");
        _api = services.GetRequiredService<JornadaApiService>();
        _session = services.GetRequiredService<AuthSessionService>();
        _elapsedTimer = Dispatcher.CreateTimer();
        _elapsedTimer.Interval = TimeSpan.FromSeconds(1);
        _elapsedTimer.Tick += (_, _) => UpdateElapsedLabel();
        Title = "Registro de jornada";
        Shell.SetNavBarIsVisible(this, false);
        SafeAreaEdges = SafeAreaEdges.None;
        BackgroundColor = Colors.White;
        Render();
    }

    protected override async void OnAppearing()
    {
        base.OnAppearing();
        await LoadAsync();
    }

    protected override void OnDisappearing()
    {
        _elapsedTimer.Stop();
        base.OnDisappearing();
    }

    private void Render()
    {
        
        var body = new VerticalStackLayout
        {
            Padding = new Thickness(20, 16, 20, 24),
            Spacing = 16,
            Children = { Hero(), RouteActions(), StatusPanel() }
        };
        var footer = DemoUi.BottomNavigation(false, () => { }, async () => await Shell.Current.GoToAsync("jornadas-registradas"));
        var mic = MicButton();
        var micDock = new Grid
        {
            Padding = new Thickness(0, 0, 20, 12),
            HeightRequest = 72,
            VerticalOptions = LayoutOptions.End,
            ZIndex = 1,
            Children = { mic }
        };
        mic.HorizontalOptions = LayoutOptions.End;
        mic.VerticalOptions = LayoutOptions.End;

        var root = new Grid
        {
            RowDefinitions = new RowDefinitionCollection { new(GridLength.Auto), new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto) },
            Children = { Header(), CompanyBar(), new ScrollView { Content = body }, footer, micDock }
        };
        root.SetRow(root.Children[1], 1);
        root.SetRow(root.Children[2], 2);
        root.SetRow(footer, 3);
        root.SetRow(micDock, 2);
        Content = root;
        SyncElapsedTimer();
    }

    private View Header()
    {
        var unit = _context?.Assignment?.Unit?.Label ?? "Sin unidad asignada al momento";
        var title = new VerticalStackLayout
        {
            Spacing = 1,
            Children =
            {
                DemoUi.Label($"Hola, {_context?.User?.Name ?? "Operador"}", 18, DemoUi.Color("RuttoInk"), true),
                DemoUi.Label(unit, 13, DemoUi.Color("RuttoPurple"), true)
            }
        };
        var logout = new ImageButton { Source = "jornada_logout.svg", WidthRequest = 44, HeightRequest = 44, Padding = 10, BackgroundColor = Colors.White, BorderColor = DemoUi.Color("RuttoBorder"), BorderWidth = 1, CornerRadius = 22 };
        logout.Clicked += async (_, _) => await ((AppShell)Shell.Current).LogoutAsync();
        var grid = new Grid
        {
            Padding = new Thickness(20, 12),
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            Children = { title, logout }
        };
        grid.SetColumn(logout, 1);
        return grid;
    }

    private View CompanyBar() => new HorizontalStackLayout
    {
        Spacing = 8,
        Padding = new Thickness(20, 8),
        BackgroundColor = DemoUi.Color("RuttoSurface"),
        Children = { DemoUi.Icon("jornada_company.svg", 20), DemoUi.Label(_context?.Company?.Name ?? "Empresa", 16, DemoUi.Color("RuttoInk"), true) }
    };

    private View Hero()
    {
        var assignment = _context?.Assignment;
        var flow = assignment?.FlowState;
        var stateText = flow switch
        {
            "assigned" => "Jornada programada",
            "active" => "Jornada activa",
            "paused" => "En pausa",
            "waiting" => "En espera",
            "finished" => "Jornada finalizada",
            _ => _context is null ? "Jornada no disponible" : "Sin jornada asignada"
        };
        var statusColor = flow is "assigned" or null ? DemoUi.Color("RuttoPurple") : DemoUi.Color("RuttoSuccess");
        var status = new Border
        {
            Content = new HorizontalStackLayout { Spacing = 5, Children = { DemoUi.Icon("jornada_active.svg", 16), DemoUi.Label(stateText, 13, Colors.White, true) } },
            BackgroundColor = statusColor,
            HorizontalOptions = LayoutOptions.Start,
            Stroke = Colors.Transparent,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(18) },
            Padding = new Thickness(12, 4)
        };
        var scheduled = assignment?.ScheduledStart?.ToString("hh:mm tt") ?? "—";
        var started = assignment?.StartedAt?.ToString("hh:mm tt");
        var card = new VerticalStackLayout { Spacing = 5 };
        var statusRow = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            Children = { status, DemoUi.Label(flow == "assigned" ? $"Inicio {scheduled}" : started is null ? string.Empty : $"Inicio {started}", 12, Color.FromArgb("#D9CEE8"), true) }
        };
        statusRow.SetColumn(statusRow.Children[1], 1);
        card.Add(statusRow);
        _elapsedLabel = DemoUi.Label(
            flow == "assigned" ? "Pendiente" : JornadaElapsedTime.Format(assignment?.StartedAt, assignment?.FinishedAt, DateTimeOffset.Now),
            30,
            Colors.White,
            true);
        var timerRow = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            Children = { _elapsedLabel, DemoUi.Label(string.Empty, 13, Color.FromArgb("#D9CEE8"), true) }
        };
        timerRow.SetColumn(timerRow.Children[1], 1);
        card.Add(timerRow);

        var metrics = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Star), new(GridLength.Star) }, ColumnSpacing = 4 };
        metrics.Add(Metric("Pausas", "00m"), 0, 0);
        metrics.Add(Metric("Esperas", "00m"), 1, 0);
        var canReportIncident = _context?.Assignment?.FlowState is "active" or "paused" or "waiting";
        var incidentMetric = IncidentMetric(_context?.IncidentCount?.ToString() ?? "—", canReportIncident);
        metrics.Add(incidentMetric, 2, 0);
        card.Add(metrics);

        return new Border
        {
            Content = card,
            Background = DemoUi.HeroGradient(),
            Stroke = Colors.Transparent,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(20) },
            Padding = new Thickness(16, 14, 16, 24),
            Shadow = new Shadow { Brush = Colors.Black, Opacity = 0.16f, Radius = 7, Offset = new Point(0, 3) }
        };
    }

    private View RouteActions()
    {
        var section = new VerticalStackLayout { Spacing = 6 };
        section.Add(new HorizontalStackLayout { Spacing = 4, Children = { DemoUi.Icon("jornada_route.svg", 18), DemoUi.Label("Acciones de ruta", 18, DemoUi.Color("RuttoInk"), true) } });
        var allowed = _context?.AllowedActions ?? [];
        if (allowed.Contains(JornadaAction.InicioJornada))
            section.Add(ActionRow("jornada_active.svg", "Iniciar jornada", "Viaje programado", Color.FromArgb("#E6DEFF"), () => ApplyAction(JornadaAction.InicioJornada)));
        else if (allowed.Count > 0)
        {
            if (allowed.Contains(JornadaAction.InicioPausa)) section.Add(ActionRow("jornada_pause.svg", "Iniciar pausa", "Descanso o comida", Color.FromArgb("#E6DEFF"), () => ApplyAction(JornadaAction.InicioPausa)));
            if (allowed.Contains(JornadaAction.FinPausa)) section.Add(ActionRow("jornada_pause.svg", "Terminar pausa", "Volver a jornada activa", Color.FromArgb("#E6DEFF"), () => ApplyAction(JornadaAction.FinPausa)));
            if (allowed.Contains(JornadaAction.InicioEspera)) section.Add(ActionRow("jornada_wait.svg", "Iniciar espera", "Carga, descarga o fila", Color.FromArgb("#FFF1C2"), () => ApplyAction(JornadaAction.InicioEspera)));
            if (allowed.Contains(JornadaAction.FinEspera)) section.Add(ActionRow("jornada_wait.svg", "Terminar espera", "Volver a jornada activa", Color.FromArgb("#FFF1C2"), () => ApplyAction(JornadaAction.FinEspera)));
            if (allowed.Contains(JornadaAction.FinJornada)) section.Add(ActionRow("history_event_end.svg", "Finalizar jornada", "Cerrar jornada activa", Color.FromArgb("#FFDAD6"), () => ApplyAction(JornadaAction.FinJornada)));
        }
        else
            section.Add(DemoUi.Label(_loadMessage ?? "Sin acciones disponibles.", 14, DemoUi.Color("RuttoText")));
        return section;
    }

    private async Task LoadAsync()
    {
        _loadMessage = "Cargando tu jornada…";
        Render();
        var result = await _api.GetCurrentAsync(_session);
        _context = result.IsSuccess ? result.Value : null;
        _loadMessage = result.Failure switch
        {
            JornadaApiFailure.None => null,
            JornadaApiFailure.Unauthorized => "Tu sesión expiró. Vuelve a iniciar sesión.",
            JornadaApiFailure.Forbidden => "Tu cuenta no tiene acceso a Registro de jornada.",
            JornadaApiFailure.NotFound => "La API DEV aún no publica el servicio de jornada.",
            JornadaApiFailure.Network or JornadaApiFailure.Unavailable => "No se pudo conectar con la API DEV. Reintenta en unos momentos.",
            _ => "No fue posible cargar los datos de jornada desde la API DEV."
        };
        Render();
    }

    private void SyncElapsedTimer()
    {
        var assignment = _context?.Assignment;
        if (assignment?.StartedAt is null || assignment.FlowState is not ("active" or "paused" or "waiting"))
        {
            _elapsedTimer.Stop();
            UpdateElapsedLabel();
            return;
        }

        UpdateElapsedLabel();
        if (!_elapsedTimer.IsRunning) _elapsedTimer.Start();
    }

    private void UpdateElapsedLabel()
    {
        var assignment = _context?.Assignment;
        if (assignment is null)
        {
            if (_elapsedLabel is not null) _elapsedLabel.Text = "00:00:00";
            return;
        }

        if (assignment.FlowState == "assigned")
        {
            if (_elapsedLabel is not null) _elapsedLabel.Text = "Pendiente";
            return;
        }

        if (_elapsedLabel is not null)
            _elapsedLabel.Text = JornadaElapsedTime.Format(assignment.StartedAt, assignment.FinishedAt, DateTimeOffset.Now);
    }

    private async void ApplyAction(JornadaAction action)
    {
        if (_context?.Assignment?.JornadaId is not { Length: > 0 } id) return;
        var state = _context.Assignment.FlowState;
        var needsClose = action == JornadaAction.FinJornada && state is "paused" or "waiting"
            || action == JornadaAction.InicioPausa && state == "waiting"
            || action == JornadaAction.InicioEspera && state == "paused";
        if (needsClose && !await DisplayAlertAsync("Confirmar cierre", "Se cerrará el estado actual antes de continuar.", "Continuar", "Cancelar"))
            return;
        var result = await _api.PostActionAsync(id, _session, new JornadaActionRequest { OperationId = Guid.NewGuid(), Action = action, OccurredAt = DateTimeOffset.Now, ClosePreviousState = needsClose });
        if (!result.IsSuccess) await DisplayAlertAsync("No se guardó el cambio", "La API no confirmó la acción. Se volverá a consultar el estado.", "Entendido");
        await LoadAsync();
    }

    private View StatusPanel()
    {
        if (_loadMessage is null) return new ContentView();
        return DemoUi.Card(DemoUi.Label(_loadMessage, 13, DemoUi.Color("RuttoText")), DemoUi.Color("RuttoSurface"), 12, DemoUi.Color("RuttoBorder").WithAlpha(0.65f), 1);
    }

    private static Border Metric(string name, string value) => DemoUi.Card(
        new VerticalStackLayout { Spacing = 0, HorizontalOptions = LayoutOptions.Center, Children = { DemoUi.Label(name, 13, Color.FromArgb("#CCFFFFFF"), true), DemoUi.Label(value, 15, Colors.White, true) } },
        Color.FromArgb("#1AFFFFFF"), 12, Color.FromArgb("#26FFFFFF"), 1);

    private static Border IncidentMetric(string value, bool canReportIncident)
    {
        var titleRow = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            ColumnSpacing = 3,
            Children = { DemoUi.Label("Incidencias", 13, Color.FromArgb("#145A46"), true), DemoUi.Icon("jornada_next.svg", 12) }
        };
        titleRow.SetColumn(titleRow.Children[1], 1);

        var content = new VerticalStackLayout
        {
            Spacing = 0,
            HorizontalOptions = LayoutOptions.Center,
            Children = { titleRow, DemoUi.Label(value, 15, Color.FromArgb("#145A46"), true) }
        };
        var card = DemoUi.Card(content, Color.FromArgb("#A7F3D0"), 12, Color.FromArgb("#6EE7B7"), 1);
        card.AutomationId = "open-incidents";
        SemanticProperties.SetDescription(card, canReportIncident
            ? "Incidencias. Toca para reportar una incidencia."
            : "Incidencias. Disponible al iniciar una jornada.");
        if (canReportIncident)
            card.GestureRecognizers.Add(new TapGestureRecognizer { Command = new Command(async () => await Shell.Current.GoToAsync("incidencias")) });
        return card;
    }

    private static Border ActionRow(string icon, string title, string subtitle, Color tint, Action action)
    {
        var content = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto) },
            ColumnSpacing = 12,
            Children =
            {
                new Border { Content = DemoUi.Icon(icon, 24), BackgroundColor = tint, Stroke = Colors.Transparent, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(8) }, WidthRequest = 44, HeightRequest = 44, Padding = 8 },
                new VerticalStackLayout { Spacing = 1, Children = { DemoUi.Label(title, 18, DemoUi.Color("RuttoInk"), true), DemoUi.Label(subtitle, 13, DemoUi.Color("RuttoText"), true) } },
                DemoUi.Icon("jornada_next.svg", 16)
            }
        };
        content.SetColumn(content.Children[1], 1);
        content.SetColumn(content.Children[2], 2);
        return DemoUi.TapCard(content, action, Colors.White, 12, DemoUi.Color("RuttoBorder").WithAlpha(0.55f), 1, new Thickness(12));
    }

    private static Border MicButton() => new()
    {
        Content = DemoUi.Icon("jornada_mic.svg", 22),
        BackgroundColor = Color.FromArgb("#8C54FB"),
        Stroke = DemoUi.Color("RuttoCyan"),
        StrokeThickness = 2,
        StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(30) },
        WidthRequest = 60,
        HeightRequest = 60,
        Padding = 16
    };
}
