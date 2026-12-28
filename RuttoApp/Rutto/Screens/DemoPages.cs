using Rutto.Controls;
using Rutto.Models;
using Microsoft.Maui.Controls.Shapes;
using Rutto.Services;

namespace Rutto.Screens;

public sealed class LoginPage : ContentPage
{
    private readonly Entry _operatorEntry;
    private readonly Entry _pinEntry;
    private readonly AuthSessionService _session;
    private Border _enterButton = null!;
    private readonly Label _errorLabel;

    public LoginPage(AuthSessionService session)
    {
        _session = session;
        Title = "Iniciar sesión";
        Shell.SetNavBarIsVisible(this, false);
        SafeAreaEdges = SafeAreaEdges.None;
        Background = CreateLoginGradient();
        var backdrop = new Grid
        {
            Background = CreateLoginGradient()
        };

        var topGlow = new SoftGlowView(Color.FromArgb("#4D44299E"), 260, 260)
        {
            HorizontalOptions = LayoutOptions.End,
            VerticalOptions = LayoutOptions.Start,
            TranslationX = 144,
            TranslationY = -144
        };
        var middleGlow = new SoftGlowView(Color.FromArgb("#338C54FB"), 220, 220)
        {
            HorizontalOptions = LayoutOptions.End,
            VerticalOptions = LayoutOptions.Start,
            TranslationX = 112,
            TranslationY = 343
        };
        var bottomGlow = new SoftGlowView(Color.FromArgb("#2662CAE5"), 280, 280)
        {
            HorizontalOptions = LayoutOptions.Start,
            VerticalOptions = LayoutOptions.End,
            TranslationX = -144,
            TranslationY = 144
        };
        backdrop.Add(topGlow);
        backdrop.Add(middleGlow);
        backdrop.Add(bottomGlow);
        

        _operatorEntry = CreateEntry("", "Correo o usuario", Keyboard.Email);
        _pinEntry = CreateEntry("", "Contraseña", Keyboard.Default, isPassword: true);
        _errorLabel = LoginText("", 13, Color.FromArgb("#FFFFC4C4"));

        var content = new VerticalStackLayout
        {
            Padding = new Thickness(20, 0, 20, 0),
            Spacing = 16,
            VerticalOptions = LayoutOptions.Center,
            TranslationY = -8,
            Children =
            {
                new VerticalStackLayout
                {
                    Spacing = 4,
                    Padding = new Thickness(0, 8),
                    HorizontalOptions = LayoutOptions.Center,
                    Children =
                    {
                        new Image { Source = "rutto_logo_figma.png", HeightRequest = 110.77, WidthRequest = 120, Aspect = Aspect.AspectFit },
                        CenteredLabel("RUTTO", 32, Colors.White, true),
                        CenteredLabel("Control de jornada", 17, DemoUi.Color("RuttoCyan"))
                    }
                },
                LoginCard()
            }
        };

        var scroll = new ScrollView { Content = content, VerticalOptions = LayoutOptions.Fill };
        var root = new Grid
        {
            Background = CreateLoginGradient(),
            RowDefinitions = new RowDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            Children = { backdrop, scroll }
        };
        root.SetRowSpan(backdrop, 2);
        root.SetRow(scroll, 0);

        var offline = new Border
        {
            Content = new HorizontalStackLayout
            {
                Spacing = 7,
                HorizontalOptions = LayoutOptions.Center,
                Children = { DemoUi.Icon("login_enter.svg", 16), LoginText("Conexión segura", 13, Colors.White, true) }
            },
            BackgroundColor = Color.FromArgb("#8C141219"),
            Stroke = Color.FromArgb("#598C54FB"),
            StrokeThickness = 1,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(18) },
            Padding = new Thickness(13, 5),
            Margin = new Thickness(0, 0, 0, 24),
            HorizontalOptions = LayoutOptions.Center
        };
        root.Add(offline, 0, 1);
        Content = root;
    }

    private static LinearGradientBrush CreateLoginGradient() =>
        new(new GradientStopCollection
        {
            new(Color.FromArgb("#602078"), 0),
            new(Color.FromArgb("#40164F"), 0.46f),
            new(Color.FromArgb("#141219"), 1)
        }, new Point(0, 0), new Point(0, 1));

    private static Label CenteredLabel(string text, double size, Color color, bool bold = false)
    {
        var label = DemoUi.Label(text, size, color, bold);
        label.FontFamily = text == "RUTTO" ? "Mulish" : "InstrumentSans";
        label.FontAttributes = bold ? FontAttributes.Bold : FontAttributes.None;
        label.HorizontalTextAlignment = TextAlignment.Center;
        if (text == "RUTTO")
            EnsureAndroidTypeface(label, "Mulish-Variable.ttf", 800);
        return label;
    }

    private static Label LoginText(string text, double size, Color color, bool bold = false)
    {
        var label = DemoUi.Label(text, size, color);
        label.FontFamily = "InstrumentSans";
        label.FontAttributes = bold ? FontAttributes.Bold : FontAttributes.None;
        label.LineHeight = 1.25;
        if (bold)
            EnsureAndroidTypeface(label, "InstrumentSans-Variable.ttf", 600);
        return label;
    }

    private Border LoginCard()
    {
        var card = new VerticalStackLayout { Spacing = 12 };
        card.Add(Field("Correo o usuario", _operatorEntry, "login_operator.svg"));
        card.Add(Field("Contraseña", _pinEntry, "login_pin.svg"));

        _enterButton = new Border
        {
            Content = new HorizontalStackLayout
            {
                Spacing = 8,
                HorizontalOptions = LayoutOptions.Center,
                Children = { DemoUi.Icon("login_enter.svg", 24), LoginText("Entrar", 16, Colors.White, true) }
            },
            Background = new LinearGradientBrush(new GradientStopCollection
            {
                new(Color.FromArgb("#451868"), 0),
                new(Color.FromArgb("#44299E"), 0.38f),
                new(Color.FromArgb("#8C54FB"), 0.72f),
                new(Color.FromArgb("#62CAE5"), 1)
            }, new Point(0, 0), new Point(1, 0)),
            Stroke = Color.FromArgb("#40FFFFFF"),
            StrokeThickness = 1,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(12) },
            Padding = new Thickness(25, 18),
            HeightRequest = 60,
            Margin = new Thickness(0, 2, 0, 0)
        };
        _enterButton.GestureRecognizers.Add(new TapGestureRecognizer { Command = new Command(async () => await SignInAsync()) });
        card.Add(_errorLabel);
        card.Add(_enterButton);

        return new Border
        {
            Content = card,
            BackgroundColor = Color.FromArgb("#1AFFFFFF"),
            Stroke = Color.FromArgb("#40FFFFFF"),
            StrokeThickness = 1,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(16) },
            Padding = 25,
            Shadow = new Shadow { Brush = Colors.Black, Opacity = 0.25f, Radius = 25, Offset = new Point(0, 25) }
        };
    }

    private static View Field(string title, Entry entry, string icon)
    {
        var clearButton = new Border
        {
            Content = new Label
            {
                Text = "×",
                FontSize = 22,
                TextColor = Color.FromArgb("#D8D2DF"),
                HorizontalTextAlignment = TextAlignment.Center,
                VerticalTextAlignment = TextAlignment.Center,
                WidthRequest = 30,
                HeightRequest = 36
            },
            BackgroundColor = Colors.Transparent,
            Stroke = Colors.Transparent,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(18) },
            HorizontalOptions = LayoutOptions.End,
            VerticalOptions = LayoutOptions.Center,
            IsVisible = !string.IsNullOrEmpty(entry.Text)
        };
        SemanticProperties.SetDescription(clearButton, $"Borrar {title.ToLowerInvariant()}");
        clearButton.GestureRecognizers.Add(new TapGestureRecognizer
        {
            Command = new Command(() =>
            {
                entry.Text = string.Empty;
                entry.Focus();
            })
        });
        entry.TextChanged += (_, args) => clearButton.IsVisible = !string.IsNullOrEmpty(args.NewTextValue);

        var input = new Border
        {
            Content = new Grid
            {
                ColumnDefinitions = new ColumnDefinitionCollection
                {
                    new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto)
                },
                ColumnSpacing = 12,
                Children = { DemoUi.Icon(icon, 22), entry, clearButton }
            },
            BackgroundColor = Color.FromArgb("#73141219"),
            Stroke = Color.FromArgb("#33FFFFFF"),
            StrokeThickness = 1,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(12) },
            Padding = new Thickness(16, 0, 10, 0),
            HeightRequest = 56
        };
        ((Grid)input.Content).SetColumn(entry, 1);
        ((Grid)input.Content).SetColumn(clearButton, 2);

        return new VerticalStackLayout
        {
            Spacing = 4,
            Children = { LoginText(title, 16, Colors.White, true), input }
        };
    }

    private static Entry CreateEntry(string text, string placeholder, Keyboard keyboard, bool isPassword = false)
    {
        var entry = new Entry
        {
            Text = text,
            Placeholder = placeholder,
            Keyboard = keyboard,
            IsPassword = isPassword,
            TextColor = Color.FromArgb("#E6E0EB"),
            PlaceholderColor = Color.FromArgb("#B9B2C2"),
            FontFamily = "SourceCodePro",
            FontSize = 15,
            FontAttributes = FontAttributes.Bold,
            CharacterSpacing = placeholder.StartsWith("PIN", StringComparison.Ordinal) ? 0.1 : 0,
            BackgroundColor = Colors.Transparent,
            HorizontalOptions = LayoutOptions.Fill,
            VerticalOptions = LayoutOptions.Center,
            ClearButtonVisibility = ClearButtonVisibility.Never
        };
        EnsureAndroidTypeface(entry, "SourceCodePro-Variable.ttf", 600);
        RemoveNativeEntryUnderline(entry);
        return entry;
    }

    private static void RemoveNativeEntryUnderline(Entry entry)
    {
        entry.HandlerChanged += (_, _) =>
        {
#if ANDROID
            if (entry.Handler?.PlatformView is Android.Widget.EditText nativeEntry)
                nativeEntry.Background = null;
#elif IOS || MACCATALYST
            if (entry.Handler?.PlatformView is UIKit.UITextField nativeEntry)
                nativeEntry.BorderStyle = UIKit.UITextBorderStyle.None;
#endif
        };
    }

    private static void EnsureAndroidTypeface(View view, string assetName, int weight)
    {
#if ANDROID
        view.HandlerChanged += (_, _) =>
        {
            if (view.Handler?.PlatformView is Android.Widget.TextView nativeText)
            {
                if (OperatingSystem.IsAndroidVersionAtLeast(26) && nativeText.Context?.Assets is { } assets)
                {
#pragma warning disable CS8602 // The Android binding's Builder annotation remains nullable despite the guarded API and AssetManager.
                    nativeText.Typeface = new Android.Graphics.Typeface.Builder(assets, assetName)
                        .SetFontVariationSettings($"'wght' {weight}")
                        .Build()!;
#pragma warning restore CS8602
                }
                else
                {
                    nativeText.Typeface = Android.Graphics.Typeface.Create(nativeText.Typeface ?? Android.Graphics.Typeface.Default, Android.Graphics.TypefaceStyle.Bold);
                }
            }
        };
#endif
    }

    private async Task SignInAsync()
    {
        if (!_enterButton.IsEnabled) return;
        if (string.IsNullOrWhiteSpace(_operatorEntry.Text) || string.IsNullOrWhiteSpace(_pinEntry.Text))
        {
            _errorLabel.Text = "Captura tu usuario y contraseña.";
            return;
        }

        _enterButton.IsEnabled = false;
        try
        {
#if ANDROID
            if (OperatingSystem.IsAndroidVersionAtLeast(37)
                && await Permissions.RequestAsync<LocalNetworkPermission>() != PermissionStatus.Granted)
            {
                _pinEntry.Text = string.Empty;
                _errorLabel.Text = "Permite el acceso a la red local en Ajustes para iniciar sesión.";
                return;
            }
#endif
            _errorLabel.Text = "Verificando acceso…";
            var failure = await _session.SignInAsync(_operatorEntry.Text.Trim(), _pinEntry.Text);
            _pinEntry.Text = string.Empty;
            if (failure != AuthFailure.None)
            {
                _errorLabel.Text = failure is AuthFailure.InvalidCredentials or AuthFailure.Unauthorized
                    ? "No fue posible validar el acceso. Revisa tus datos o permisos."
                    : "No se pudo conectar. Intenta nuevamente.";
                _session.Clear();
                return;
            }

            DemoState.StartFreshSession();
            _errorLabel.Text = string.Empty;
            var initialRoute = new[] { "registro-jornada", "incidencias", "jornadas-registradas" }.First(_session.IsAllowed);
            await Shell.Current.GoToAsync(initialRoute);
        }
        finally { _enterButton.IsEnabled = true; }
    }
}

public sealed class IncidenciasPage : ContentPage
{
    private readonly string[] _categories = { "Falla mecánica", "Accidente", "Bloqueo / tráfico", "Con cliente", "Otro" };
    private readonly string[] _icons = { "incident_mechanical.svg", "incident_accident.svg", "incident_traffic.svg", "incident_customer.svg", "incident_other.svg" };
    private VerticalStackLayout _categoryList = new() { Spacing = 8 };
    private Label _selectionCount = null!;
    private Label _photoStatus = null!;

    public IncidenciasPage()
    {
        Title = "Reportar incidencia";
        Shell.SetNavBarIsVisible(this, false);
        BackgroundColor = Colors.White;
        Render();
    }

    private void Render()
    {
        _categoryList = new VerticalStackLayout { Spacing = 8 };
        foreach (var item in _categories)
            _categoryList.Add(Category(item));

        var header = new Grid
        {
            Padding = new Thickness(20, 12),
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Auto), new(GridLength.Star) },
            Children =
            {
                new ImageButton { Source = "incident_back.svg", WidthRequest = 44, HeightRequest = 44, Padding = 11, BackgroundColor = Colors.White, BorderColor = DemoUi.Color("RuttoBorder"), BorderWidth = 1, CornerRadius = 22 },
                new VerticalStackLayout { Spacing = 0, HorizontalOptions = LayoutOptions.Start, VerticalOptions = LayoutOptions.Center, Margin = new Thickness(16, 0, 0, 0), Children = { DemoUi.Label("Reportar incidencia", 18, DemoUi.Color("RuttoInk"), true), DemoUi.Label("Tu jornada sigue igual", 13, DemoUi.Color("RuttoPurple"), true) } }
            }
        };
        var back = (ImageButton)header.Children[0];
        back.Clicked += async (_, _) => await Shell.Current.GoToAsync("registro-jornada");
        header.SetColumn(header.Children[1], 1);

        _selectionCount = DemoUi.Label("1 selección", 13, DemoUi.Color("RuttoText"), true);
        var categoriesHeading = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            Children = { new HorizontalStackLayout { Spacing = 4, Children = { DemoUi.Icon("incident_heading.svg", 18), DemoUi.Label("Toca lo que pasó", 16, DemoUi.Color("RuttoInk"), true) } }, _selectionCount }
        };
        categoriesHeading.SetColumn(_selectionCount, 1);

        _photoStatus = DemoUi.Label(DemoState.HasDemoPhoto ? "1 foto lista" : "Sin foto · dato demo", 13,
            DemoState.HasDemoPhoto ? DemoUi.Color("RuttoSuccess") : DemoUi.Color("RuttoText"), true);
        var photoButton = DemoUi.TapCard(new HorizontalStackLayout { Spacing = 8, HorizontalOptions = LayoutOptions.Center, VerticalOptions = LayoutOptions.Center, Children = { DemoUi.Icon("incident_photo.svg", 22), DemoUi.Label("Tomar foto", 16, DemoUi.Color("RuttoPurple"), true) } }, () =>
        {
            DemoState.HasDemoPhoto = !DemoState.HasDemoPhoto;
            Dispatcher.DispatchDelayed(TimeSpan.FromMilliseconds(1), Render);
        }, Colors.White, 12, DemoUi.Color("RuttoBorder"), 1, new Thickness(10));
        photoButton.HeightRequest = 58;
        photoButton.HorizontalOptions = LayoutOptions.Fill;
        var photoPreview = new Grid { Children = { DemoUi.Icon("incident_photo_check.svg", 28) } };
        if (DemoState.HasDemoPhoto)
        {
            var photoCheck = new Border { Content = DemoUi.Icon("incident_register.svg", 14), BackgroundColor = DemoUi.Color("RuttoSuccess"), Stroke = Colors.Transparent, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(10) }, WidthRequest = 20, HeightRequest = 20, Padding = 3, HorizontalOptions = LayoutOptions.End, VerticalOptions = LayoutOptions.Start };
            photoPreview.Add(photoCheck);
        }
        var photoTile = DemoUi.TapCard(photoPreview, () =>
        {
            DemoState.HasDemoPhoto = !DemoState.HasDemoPhoto;
            Dispatcher.DispatchDelayed(TimeSpan.FromMilliseconds(1), Render);
        }, Colors.White, 12, DemoUi.Color("RuttoBorder"), 1, new Thickness(10));
        photoTile.WidthRequest = 64;
        photoTile.HeightRequest = 64;

        var photoHeader = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) }, Children = { DemoUi.Label("Evidencia (opcional)", 16, DemoUi.Color("RuttoInk"), true), _photoStatus } };
        photoHeader.SetColumn(_photoStatus, 1);
        var photoControls = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) }, ColumnSpacing = 10, Children = { photoButton, photoTile } };
        photoControls.SetColumn(photoTile, 1);
        var photoSection = new VerticalStackLayout
        {
            Spacing = 8,
            Margin = new Thickness(0, 7, 0, 0),
            Children =
            {
                photoHeader,
                photoControls
            }
        };

        var content = new VerticalStackLayout
        {
            Padding = new Thickness(20, 14, 20, 18),
            Spacing = 14,
            Children = { categoriesHeading, _categoryList, photoSection }
        };

        var registerButton = DemoUi.Button("Registrar", () =>
        {
            DemoState.RegisterIncident();
            MainThread.BeginInvokeOnMainThread(async () => await Shell.Current.GoToAsync("registro-jornada"));
        }, DemoUi.Color("RuttoPurple"));
        registerButton.ImageSource = "incident_cancel.svg";

        var cancelButton = DemoUi.Button("Cancelar", async () => await Shell.Current.GoToAsync("registro-jornada"), DemoUi.Color("RuttoSurface"), DemoUi.Color("RuttoInk"));

        var footerActions = new VerticalStackLayout
        {
            Spacing = 8,
            Padding = new Thickness(20, 10, 20, 12),
            Children = { registerButton, cancelButton }
        };
        var footer = new Border
        {
            BackgroundColor = Colors.White,
            Stroke = Colors.Transparent,
            Margin = new Thickness(0, 16, 0, 0),
            Content = footerActions
        };
        var micFab = MicButton();
        var micOverlay = new Grid
        {
            Padding = new Thickness(0, 0, 20, 0),
            HeightRequest = 60,
            HorizontalOptions = LayoutOptions.Fill,
            VerticalOptions = LayoutOptions.Start,
            TranslationY = -72,
            ZIndex = 1,
            Children = { micFab }
        };
        micFab.HorizontalOptions = LayoutOptions.End;
        micFab.VerticalOptions = LayoutOptions.Start;
        var bodyScroll = new ScrollView { Content = content };
        var root = new Grid
        {
            RowDefinitions = new RowDefinitionCollection { new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto) },
            Children = { header, bodyScroll, footer, micOverlay }
        };
        root.SetRow(bodyScroll, 1);
        root.SetRow(footer, 2);
        root.SetRow(micOverlay, 2);
        Content = root;
    }

    private Border Category(string name)
    {
        var selected = DemoState.SelectedIncident == name;
        var index = Array.IndexOf(_categories, name);
        var backgrounds = new[] { "#FFDAD6", "#FFE6E3", "#FFF1C2", "#E6DEFF", "#F0EBF4" };
        var row = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto) },
            ColumnSpacing = 12,
            Children =
            {
                new Border { Content = DemoUi.Icon(_icons[index], 20), BackgroundColor = Color.FromArgb(backgrounds[index]), Stroke = Colors.Transparent, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(8) }, WidthRequest = 36, HeightRequest = 36, Padding = 8 },
                DemoUi.Label(name, 14, DemoUi.Color("RuttoInk"), true),
                selected ? DemoUi.Icon("incident_radio_selected.svg", 22) : DemoUi.Label("◯", 22, DemoUi.Color("RuttoText"), true)
            }
        };
        row.SetColumn(row.Children[1], 1);
        row.SetColumn(row.Children[2], 2);
        return DemoUi.TapCard(row, () =>
        {
            DemoState.SelectedIncident = name;
            Dispatcher.DispatchDelayed(TimeSpan.FromMilliseconds(1), Render);
        }, Colors.White, 12, selected ? DemoUi.Color("RuttoPurple") : DemoUi.Color("RuttoBorder").WithAlpha(0.55f), selected ? 2 : 1, new Thickness(12, 7));
    }

    private static Border MicButton() => new()
    {
        Content = DemoUi.Icon("incident_mic.svg", 22),
        BackgroundColor = Color.FromArgb("#8C54FB"),
        Stroke = DemoUi.Color("RuttoCyan"),
        StrokeThickness = 2,
        StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(30) },
        WidthRequest = 60,
        HeightRequest = 60,
        Padding = 16
    };
}

public sealed class JornadasRegistradasPage : ContentPage
{
    private int _dayIndex = 1;
    private readonly string[] _dates = { "Ayer · 21 dic", "Hoy · 22 dic" };

    public JornadasRegistradasPage()
    {
        Title = "Jornadas registradas";
        Shell.SetNavBarIsVisible(this, false);
        SafeAreaEdges = SafeAreaEdges.None;
        BackgroundColor = Colors.White;
        Render();
    }

    private void Render()
    {
        var header = new Grid
        {
            Padding = new Thickness(20, 8),
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            Children =
            {
                new VerticalStackLayout { Spacing = 0, Children = { DemoUi.Label("Resumen", 18, DemoUi.Color("RuttoInk"), true), DemoUi.Label($"{DemoState.OperatorName} · {DemoState.Unit}", 13, DemoUi.Color("RuttoPurple"), true) } },
                new Border { Content = new HorizontalStackLayout { Spacing = 5, Children = { DemoUi.Icon("history_synced.svg", 16), DemoUi.Label("Sincronizado", 13, Colors.White, true) } }, BackgroundColor = DemoUi.Color("RuttoSuccess"), Stroke = Colors.Transparent, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(20) }, Padding = new Thickness(10, 5), VerticalOptions = LayoutOptions.Center }
            }
        };
        header.SetColumn(header.Children[1], 1);
        header.TranslationY = 0;

        var dateButton = new Border { Content = new HorizontalStackLayout { Spacing = 5, HorizontalOptions = LayoutOptions.Center, VerticalOptions = LayoutOptions.Center, Children = { DemoUi.Icon("history_calendar.svg", 16), DemoUi.Label(_dates[_dayIndex], 12, DemoUi.Color("RuttoInk"), true), DemoUi.Icon("history_calendar_chevron.svg", 16) } }, BackgroundColor = DemoUi.Color("RuttoSurface"), Stroke = DemoUi.Color("RuttoBorder"), StrokeThickness = 1, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(12) }, Padding = new Thickness(10, 8), HeightRequest = 44 };
        dateButton.GestureRecognizers.Add(new TapGestureRecognizer { Command = new Command(() => { _dayIndex = 1 - _dayIndex; Render(); }) });
        dateButton.HeightRequest = 44;
        var dateRow = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto) },
            ColumnSpacing = 6,
            Children =
            {
                IconButton("history_prev.svg", () => { _dayIndex = Math.Max(0, _dayIndex - 1); Render(); }, false),
                dateButton,
                IconButton("history_next.svg", () => { _dayIndex = Math.Min(_dates.Length - 1, _dayIndex + 1); Render(); }, _dayIndex == _dates.Length - 1)
            }
        };
        dateRow.SetColumn(dateButton, 1);
        dateRow.SetColumn(dateRow.Children[2], 2);
        dateRow.Margin = Thickness.Zero;

        var summaryMetrics = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Star), new(GridLength.Star) }, ColumnSpacing = 8 };
        summaryMetrics.Add(SummaryMetric("Pausas", "00h 45m"), 0, 0);
        summaryMetrics.Add(SummaryMetric("Esperas", "01h 10m"), 1, 0);
        summaryMetrics.Add(SummaryMetric("Incidencias", "1"), 2, 0);
        var summary = new VerticalStackLayout
        {
            Spacing = 6,
            Children =
            {
                new HorizontalStackLayout { Spacing = 5, Children = { DemoUi.Icon("history_finished.svg", 16), DemoUi.Label("Jornada finalizada", 13, Colors.White, true) } },
                CreateSummaryDuration(),
                summaryMetrics
            }
        };
        var summaryCard = new Border { Content = summary, Background = DemoUi.HeroGradient(), Stroke = Colors.Transparent, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(20) }, Padding = new Thickness(12, 11) };

        var events = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Auto), new(GridLength.Star) }, ColumnSpacing = 20 };
        var timelineItems = new VerticalStackLayout { Spacing = 12 };
        var eventRows = new VerticalStackLayout { Spacing = 12 };
        AddTimelineEvent(timelineItems, eventRows, "history_tab.svg", "Inicio de jornada", "08:00 a. m.", Color.FromArgb("#DCFCE7"));
        AddTimelineEvent(timelineItems, eventRows, "history_event_start.svg", "Pausa (45m)", "12:00 p. m.", Color.FromArgb("#FFF1C2"));
        AddTimelineEvent(timelineItems, eventRows, "incident_heading.svg", "Bloqueo / tráfico", "02:05 p. m.", Color.FromArgb("#FFDADA"));
        AddTimelineEvent(timelineItems, eventRows, "history_event_traffic.svg", "Fin de jornada", "04:16 p. m.", Color.FromArgb("#FFDADA"));
        events.Add(new BoxView { WidthRequest = 3, HeightRequest = 180, BackgroundColor = DemoUi.Color("RuttoPurple").WithAlpha(0.45f), HorizontalOptions = LayoutOptions.Center, VerticalOptions = LayoutOptions.Center }, 0, 0);
        events.Add(timelineItems, 0, 0);
        events.Add(eventRows, 1, 0);
        var body = new VerticalStackLayout
        {
            Padding = new Thickness(20, 8, 20, 24),
            Spacing = 16,
            Children =
            {
                dateRow,
                summaryCard,
                new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) }, Children = { new HorizontalStackLayout { Spacing = 5, Children = { DemoUi.Icon("history_event_end.svg", 18), DemoUi.Label("Bitácora del día", 16, DemoUi.Color("RuttoInk"), true) } }, DemoUi.Label("4 eventos", 13, DemoUi.Color("RuttoText"), true) } },
                events
            }
        };
        ((Grid)body.Children[2]).SetColumn(((Grid)body.Children[2]).Children[1], 1);

        var footer = DemoUi.BottomNavigation(true, async () => await Shell.Current.GoToAsync("registro-jornada"), () => { });
        var bodyScroll = new ScrollView { Content = body };
        var root = new Grid
        {
            RowDefinitions = new RowDefinitionCollection { new(GridLength.Auto), new(GridLength.Star), new(GridLength.Auto) },
            Children = { header, bodyScroll, footer }
        };
        root.SetRow(bodyScroll, 1);
        root.SetRow(footer, 2);
        Content = root;
    }

    private static View IconButton(string icon, Action onTapped, bool disabled)
    {
        var button = new ImageButton
        {
            Source = icon,
            WidthRequest = 44,
            HeightRequest = 44,
            Padding = 11,
            BackgroundColor = DemoUi.Color("RuttoSurface"),
            BorderColor = DemoUi.Color("RuttoBorder"),
            BorderWidth = 1,
            CornerRadius = 12,
            Opacity = disabled ? 0.4 : 1,
            IsEnabled = !disabled
        };
        button.Clicked += (_, _) => onTapped();
        return button;
    }

    private static Grid CreateSummaryDuration()
    {
        var duration = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) }, ColumnSpacing = 8 };
        duration.Add(DemoUi.Label("08h 16m", 28, Colors.White, true), 0, 0);
        duration.Add(new Border { Content = DemoUi.Icon("history_truck.svg", 22), BackgroundColor = Color.FromRgba(255, 255, 255, 0.16f), Stroke = Color.FromRgba(255, 255, 255, 0.18f), StrokeThickness = 1, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(24) }, WidthRequest = 40, HeightRequest = 40, Padding = 9, HorizontalOptions = LayoutOptions.End, VerticalOptions = LayoutOptions.Center }, 1, 0);
        return duration;
    }

    private static Border SummaryMetric(string title, string value) => DemoUi.Card(
        new VerticalStackLayout { Spacing = 3, HorizontalOptions = LayoutOptions.Center, Children = { DemoUi.Label(title, 12, Color.FromArgb("#E6DDF4"), true), DemoUi.Label(value, 14, Colors.White, true) } },
        Color.FromRgba(255, 255, 255, 0.13f), 12, Color.FromRgba(255, 255, 255, 0.20f));

    private static void AddTimelineEvent(VerticalStackLayout timelineItems, VerticalStackLayout eventRows, string icon, string title, string time, Color tint)
    {
        timelineItems.Add(new Border { Content = DemoUi.Icon(icon, 20), BackgroundColor = tint, Stroke = Colors.Transparent, StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(20) }, WidthRequest = 36, HeightRequest = 36, Padding = 8 });
        var titleLabel = DemoUi.Label(title, 18, DemoUi.Color("RuttoInk"), true);
        var timeLabel = DemoUi.Label(time, 14, DemoUi.Color("RuttoText"), true);
        titleLabel.VerticalOptions = LayoutOptions.Center;
        timeLabel.VerticalOptions = LayoutOptions.Center;
        var row = new Grid
        {
            ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Auto) },
            ColumnSpacing = 8,
            HeightRequest = 36,
            Children =
            {
                titleLabel,
                timeLabel
            }
        };
        row.SetColumn(row.Children[0], 0);
        row.SetColumn(row.Children[1], 1);
        eventRows.Add(row);
    }
}












