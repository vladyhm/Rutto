using Microsoft.Maui.Storage;
using System.Security.Cryptography;

namespace Rutto.Services;

/// <summary>Persists a 256-bit local queue key in the platform secure storage.</summary>
public sealed class SecureStorageJornadaKeyProvider : IJornadaKeyProvider
{
    private const string KeyName = "rutto.jornada.offline.aes256.v1";
    private readonly SemaphoreSlim _gate = new(1, 1);

    public async Task<byte[]> GetOrCreateKeyAsync(CancellationToken cancellationToken = default)
    {
        await _gate.WaitAsync(cancellationToken);
        try
        {
            var stored = await SecureStorage.Default.GetAsync(KeyName);
            if (!string.IsNullOrWhiteSpace(stored))
            {
                var key = Convert.FromBase64String(stored);
                if (key.Length == 32) return key;
                CryptographicOperations.ZeroMemory(key);
                SecureStorage.Default.Remove(KeyName);
            }

            var created = RandomNumberGenerator.GetBytes(32);
            await SecureStorage.Default.SetAsync(KeyName, Convert.ToBase64String(created));
            return created;
        }
        finally { _gate.Release(); }
    }
}
