using Microsoft.Extensions.Logging;
using Rutto.Services;

namespace Rutto
{
    public static class MauiProgram
    {
        public static MauiApp CreateMauiApp()
        {
            var builder = MauiApp.CreateBuilder();
            builder
                .UseMauiApp<App>()
                .ConfigureFonts(fonts =>
                {
                    fonts.AddFont("OpenSans-Regular.ttf", "OpenSansRegular");
                    fonts.AddFont("OpenSans-Semibold.ttf", "OpenSansSemibold");
                    fonts.AddFont("Mulish-Variable.ttf", "Mulish");
                    fonts.AddFont("InstrumentSans-Variable.ttf", "InstrumentSans");
                    fonts.AddFont("SourceCodePro-Variable.ttf", "SourceCodePro");
                });

            builder.Services.AddSingleton(new AuthApiOptions());
            builder.Services.AddSingleton(_ => new HttpClient { Timeout = TimeSpan.FromSeconds(20) });
            builder.Services.AddSingleton<AuthApiService>();
            builder.Services.AddSingleton<JornadaApiService>();
            builder.Services.AddSingleton<AuthSessionService>();
            builder.Services.AddSingleton<IJornadaKeyProvider, SecureStorageJornadaKeyProvider>();
            builder.Services.AddSingleton<JornadaPayloadProtector>();
            builder.Services.AddSingleton(sp => new JornadaOfflineStore(
                sp.GetRequiredService<JornadaPayloadProtector>(),
                Path.Combine(Microsoft.Maui.Storage.FileSystem.AppDataDirectory, "rutto-jornada.db3")));
            builder.Services.AddSingleton<JornadaDemoWorkflowService>();
            builder.Services.AddSingleton<JornadaSyncService>();
            builder.Services.AddTransient<Screens.LoginPage>();

#if DEBUG
    		builder.Logging.AddDebug();
#endif

            return builder.Build();
        }
    }
}


