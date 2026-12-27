using Microsoft.Extensions.DependencyInjection;

using Rutto.Services;

namespace Rutto
{
    public partial class App : Application
    {
        private readonly AuthSessionService _session;

        public App(AuthSessionService session)
        {
            _session = session;
            InitializeComponent();
        }

        protected override Window CreateWindow(IActivationState? activationState)
        {
            return new Window(new AppShell(_session));
        }
    }
}
