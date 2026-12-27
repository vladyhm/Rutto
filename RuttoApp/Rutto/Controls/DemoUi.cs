namespace Rutto.Controls;

using Microsoft.Maui.Controls.Shapes;

internal static class DemoUi
{
    public static Color Color(string key) => (Color)Application.Current!.Resources[key];

    public static Label Label(string text, double size = 16, Color? color = null, bool bold = false)
    {
        return new Label
        {
            Text = text,
            FontFamily = "InstrumentSans",
            FontSize = size,
            FontAttributes = bold ? FontAttributes.Bold : FontAttributes.None,
            TextColor = color ?? Color("RuttoInk"),
            VerticalTextAlignment = TextAlignment.Center,
            LineBreakMode = LineBreakMode.WordWrap
        };
    }

    public static Image Icon(string source, double size = 22)
    {
        return new Image
        {
            Source = source,
            WidthRequest = size,
            HeightRequest = size,
            Aspect = Aspect.AspectFit,
            HorizontalOptions = LayoutOptions.Center,
            VerticalOptions = LayoutOptions.Center
        };
    }

    public static Border Card(View content, Color? background = null, double radius = 12, Color? stroke = null, double strokeWidth = 1)
    {
        return new Border
        {
            Content = content,
            BackgroundColor = background ?? Colors.White,
            Stroke = stroke ?? Color("RuttoBorder").WithAlpha(0.55f),
            StrokeThickness = strokeWidth,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(radius) },
            Padding = 14
        };
    }

    public static Border TapCard(View content, Action tapped, Color? background = null,
        double radius = 12, Color? stroke = null, double strokeWidth = 1, Thickness? padding = null)
    {
        var border = Card(content, background, radius, stroke, strokeWidth);
        if (padding is not null)
            border.Padding = padding.Value;

        border.GestureRecognizers.Add(new TapGestureRecognizer
        {
            Command = new Command(tapped)
        });
        return border;
    }

    public static Button Button(string text, Action clicked, Color? background = null, Color? textColor = null)
    {
        var button = new Button
        {
            Text = text,
            FontFamily = "OpenSansSemibold",
            FontSize = 16,
            TextColor = textColor ?? Colors.White,
            BackgroundColor = background ?? Color("RuttoPurple"),
            CornerRadius = 12,
            HeightRequest = 48,
            HorizontalOptions = LayoutOptions.Fill
        };
        button.Clicked += (_, _) => clicked();
        return button;
    }

    public static LinearGradientBrush HeroGradient() => new(
        new GradientStopCollection
        {
            new(Color("RuttoPlum"), 0),
            new(Color("RuttoPurple"), 0.52f),
            new(Color("RuttoPlum"), 1)
        }, new Point(0, 0), new Point(1, 1));

    public static Grid BottomNavigation(bool historyActive, Action showJourney, Action showHistory)
    {
        var frame = new Border
        {
            BackgroundColor = Microsoft.Maui.Graphics.Color.FromArgb("#F2FFFFFF"),
            Stroke = Color("RuttoBorder").WithAlpha(0.72f),
            StrokeThickness = 1,
            StrokeShape = new RoundRectangle { CornerRadius = new CornerRadius(28) },
            Padding = new Thickness(5),
            HeightRequest = 56,
            Shadow = new Shadow { Brush = Colors.Black, Opacity = 0.10f, Radius = 14, Offset = new Point(0, 5) }
        };

        var tabs = new Grid { ColumnDefinitions = new ColumnDefinitionCollection { new(GridLength.Star), new(GridLength.Star) }, ColumnSpacing = 4 };
        tabs.Add(Tab(historyActive ? "history_route_tab.svg" : "jornada_tab.svg", "Jornada", !historyActive, showJourney), 0, 0);
        tabs.Add(Tab(historyActive ? "jornada_history_tab_active.svg" : "jornada_history_tab.svg", "Recorridos", historyActive, showHistory), 1, 0);
        frame.Content = tabs;

        return new Grid
        {
            Padding = new Thickness(20, 0, 20, 20),
            Children = { frame }
        };
    }

    private static Border Tab(string icon, string text, bool active, Action selected)
    {
        var row = new HorizontalStackLayout
        {
            Spacing = 6,
            HorizontalOptions = LayoutOptions.Center,
            VerticalOptions = LayoutOptions.Center,
            Children = { Icon(icon, 20), Label(text, 16, active ? Colors.White : Color("RuttoText"), true) }
        };

        var tab = TapCard(row, selected, Microsoft.Maui.Graphics.Color.FromArgb("#00FFFFFF"), 24,
            Colors.Transparent, 0, new Thickness(12, 14));
        if (active)
        {
            tab.Background = new LinearGradientBrush(new GradientStopCollection
            {
                new(Color("RuttoPlum"), 0),
                new(Color("RuttoPurple"), 1)
            }, new Point(0, 0), new Point(1, 0));
        }

        return tab;
    }
}
