namespace Rutto.Controls;

using Microsoft.Maui.Controls.Shapes;

internal sealed class SoftGlowView : ContentView
{
    private const float BlurRadius = 64f;

    public SoftGlowView(Color color, float glowWidth, float glowHeight)
    {
        var width = glowWidth + BlurRadius * 2;
        var height = glowHeight + BlurRadius * 2;
        WidthRequest = width;
        HeightRequest = height;
        InputTransparent = true;
        Content = new Ellipse
        {
            WidthRequest = width,
            HeightRequest = height,
            Stroke = Colors.Transparent,
            StrokeThickness = 0,
            Fill = new RadialGradientBrush
            {
                Center = new Point(0.5, 0.5),
                Radius = 0.5,
                GradientStops = new GradientStopCollection
                {
                    new(WithOpacity(color, 0.9f), 0),
                    new(WithOpacity(color, 0.72f), 0.38f),
                    new(WithOpacity(color, 0.28f), 0.76f),
                    new(WithOpacity(color, 0), 1)
                }
            }
        };
    }

    private static Color WithOpacity(Color color, float opacity) =>
        new(color.Red, color.Green, color.Blue, color.Alpha * opacity);
}
