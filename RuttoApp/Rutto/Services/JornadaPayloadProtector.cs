using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace Rutto.Services;

public interface IJornadaKeyProvider
{
    Task<byte[]> GetOrCreateKeyAsync(CancellationToken cancellationToken = default);
}

public sealed record EncryptedJornadaPayload(byte[] Nonce, byte[] Ciphertext, byte[] Tag);

/// <summary>Protects serialized offline records with AES-GCM. The key is held by the platform provider.</summary>
public sealed class JornadaPayloadProtector(IJornadaKeyProvider keyProvider)
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    private const int NonceSize = 12;
    private const int TagSize = 16;

    public async Task<EncryptedJornadaPayload> ProtectAsync<T>(T value, string? associatedData = null, CancellationToken cancellationToken = default)
    {
        var key = await keyProvider.GetOrCreateKeyAsync(cancellationToken);
        if (key.Length != 32) throw new CryptographicException("La llave local debe tener 256 bits.");
        var plaintext = JsonSerializer.SerializeToUtf8Bytes(value, JsonOptions);
        var nonce = RandomNumberGenerator.GetBytes(NonceSize);
        var ciphertext = new byte[plaintext.Length];
        var tag = new byte[TagSize];
        var aad = associatedData is null ? [] : Encoding.UTF8.GetBytes(associatedData);
        using (var aes = new AesGcm(key, TagSize))
            aes.Encrypt(nonce, plaintext, ciphertext, tag, aad);
        CryptographicOperations.ZeroMemory(plaintext);
        return new EncryptedJornadaPayload(nonce, ciphertext, tag);
    }

    public async Task<T?> UnprotectAsync<T>(EncryptedJornadaPayload payload, string? associatedData = null, CancellationToken cancellationToken = default)
    {
        var key = await keyProvider.GetOrCreateKeyAsync(cancellationToken);
        if (key.Length != 32 || payload.Nonce.Length != NonceSize || payload.Tag.Length != TagSize)
            throw new CryptographicException("El payload local cifrado tiene formato inválido.");
        var plaintext = new byte[payload.Ciphertext.Length];
        var aad = associatedData is null ? [] : Encoding.UTF8.GetBytes(associatedData);
        try
        {
            using var aes = new AesGcm(key, TagSize);
            aes.Decrypt(payload.Nonce, payload.Ciphertext, payload.Tag, plaintext, aad);
            return JsonSerializer.Deserialize<T>(plaintext, JsonOptions);
        }
        finally { CryptographicOperations.ZeroMemory(plaintext); }
    }
}
