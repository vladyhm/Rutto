using SQLite;
using Rutto.Models;
using System.Security.Cryptography;
using System.Text;

namespace Rutto.Services;

[Table("JornadaOperationOutbox")]
public sealed class JornadaOperationOutboxRow
{
    [PrimaryKey] public string OperationId { get; set; } = string.Empty;
    [Indexed] public string ScopeHash { get; set; } = string.Empty;
    [Indexed] public long Sequence { get; set; }
    [Indexed] public string Status { get; set; } = "Pending";
    public byte[] Nonce { get; set; } = [];
    public byte[] Ciphertext { get; set; } = [];
    public byte[] Tag { get; set; } = [];
    public DateTime CreatedAtUtc { get; set; }
}

[Table("JornadaStateCache")]
public sealed class JornadaStateCacheRow
{
    [PrimaryKey] public string ScopedCacheKey { get; set; } = string.Empty;
    [Indexed] public string ScopeHash { get; set; } = string.Empty;
    public string CacheKey { get; set; } = string.Empty;
    public byte[] Nonce { get; set; } = [];
    public byte[] Ciphertext { get; set; } = [];
    public byte[] Tag { get; set; } = [];
    public DateTime UpdatedAtUtc { get; set; }
}

public sealed record JornadaQueuedOperation(string JornadaId, JornadaActionRequest Request);

/// <summary>Durable, FIFO offline storage. Sensitive request/cache fields are AES-GCM protected.</summary>
public sealed class JornadaOfflineStore
{
    private readonly SQLiteAsyncConnection _database;
    private readonly JornadaPayloadProtector _protector;
    private readonly SemaphoreSlim _gate = new(1, 1);
    private bool _ready;

    public JornadaOfflineStore(JornadaPayloadProtector protector, string databasePath)
    {
        _protector = protector;
        _database = new SQLiteAsyncConnection(databasePath, SQLiteOpenFlags.ReadWrite | SQLiteOpenFlags.Create | SQLiteOpenFlags.SharedCache);
    }

    public async Task EnqueueAsync(string scopeId, string jornadaId, JornadaActionRequest request, CancellationToken cancellationToken = default)
    {
        var scopeHash = HashScope(scopeId);
        if (string.IsNullOrWhiteSpace(jornadaId)) throw new ArgumentException("jornadaId es obligatorio.", nameof(jornadaId));
        if (request.OperationId == Guid.Empty) throw new ArgumentException("operationId es obligatorio.", nameof(request));
        await EnsureReadyAsync();
        await _gate.WaitAsync(cancellationToken);
        try
        {
            var operationId = request.OperationId.ToString("D");
            var scopedId = $"{scopeHash}:{operationId}";
            var exists = await _database.Table<JornadaOperationOutboxRow>().Where(row => row.OperationId == scopedId).FirstOrDefaultAsync();
            if (exists is not null) return;

            var last = await _database.Table<JornadaOperationOutboxRow>().OrderByDescending(row => row.Sequence).Take(1).ToListAsync();
            var sequence = (last.FirstOrDefault()?.Sequence ?? 0) + 1;
            var encrypted = await _protector.ProtectAsync(new JornadaQueuedOperation(jornadaId, request), OutboxAssociatedData(scopeHash, scopedId, sequence), cancellationToken);
            await _database.InsertAsync(new JornadaOperationOutboxRow
            {
                OperationId = scopedId,
                ScopeHash = scopeHash,
                Sequence = sequence,
                Status = "Pending",
                Nonce = encrypted.Nonce,
                Ciphertext = encrypted.Ciphertext,
                Tag = encrypted.Tag,
                CreatedAtUtc = DateTime.UtcNow
            });
        }
        finally { _gate.Release(); }
    }

    public async Task<IReadOnlyList<JornadaQueuedOperation>> ReadPendingAsync(string scopeId, CancellationToken cancellationToken = default)
    {
        var scopeHash = HashScope(scopeId);
        await EnsureReadyAsync();
        var rows = await _database.Table<JornadaOperationOutboxRow>().Where(row => row.ScopeHash == scopeHash && row.Status == "Pending").OrderBy(row => row.Sequence).ToListAsync();
        var items = new List<JornadaQueuedOperation>(rows.Count);
        foreach (var row in rows)
        {
            cancellationToken.ThrowIfCancellationRequested();
            var expectedPrefix = $"{scopeHash}:";
            if (!row.OperationId.StartsWith(expectedPrefix, StringComparison.Ordinal))
                throw new CryptographicException("El scope de la operación offline no coincide con su scope autenticado.");
            var operation = await _protector.UnprotectAsync<JornadaQueuedOperation>(
                new(row.Nonce, row.Ciphertext, row.Tag), OutboxAssociatedData(scopeHash, row.OperationId, row.Sequence), cancellationToken);
            var idSuffix = row.OperationId[expectedPrefix.Length..];
            if (operation is not null && !string.Equals(operation.Request.OperationId.ToString("D"), idSuffix, StringComparison.OrdinalIgnoreCase))
                throw new CryptographicException("operationId del payload no coincide con su clave local.");
            if (operation is not null) items.Add(operation);
        }
        return items;
    }

    public async Task MarkAcknowledgedAsync(string scopeId, Guid operationId, CancellationToken cancellationToken = default)
    {
        var scopedId = $"{HashScope(scopeId)}:{operationId:D}";
        await EnsureReadyAsync();
        cancellationToken.ThrowIfCancellationRequested();
        await _database.DeleteAsync<JornadaOperationOutboxRow>(scopedId);
    }

    public async Task SaveStateCacheAsync(string scopeId, string cacheKey, JornadaActualResponse state, CancellationToken cancellationToken = default)
    {
        var scopeHash = HashScope(scopeId);
        if (string.IsNullOrWhiteSpace(cacheKey)) throw new ArgumentException("cacheKey es obligatorio.", nameof(cacheKey));
        await EnsureReadyAsync();
        var scopedCacheKey = $"{scopeHash}:{cacheKey}";
        var encrypted = await _protector.ProtectAsync(state, scopedCacheKey, cancellationToken);
        await _database.InsertOrReplaceAsync(new JornadaStateCacheRow
        {
            ScopedCacheKey = scopedCacheKey,
            ScopeHash = scopeHash,
            CacheKey = cacheKey,
            Nonce = encrypted.Nonce,
            Ciphertext = encrypted.Ciphertext,
            Tag = encrypted.Tag,
            UpdatedAtUtc = DateTime.UtcNow
        });
    }

    public async Task<JornadaActualResponse?> ReadStateCacheAsync(string scopeId, string cacheKey, CancellationToken cancellationToken = default)
    {
        var scopeHash = HashScope(scopeId);
        await EnsureReadyAsync();
        var row = await _database.Table<JornadaStateCacheRow>().Where(item => item.ScopeHash == scopeHash && item.CacheKey == cacheKey).FirstOrDefaultAsync();
        if (row is null) return null;
        var expectedKey = $"{scopeHash}:{cacheKey}";
        if (!string.Equals(row.ScopedCacheKey, expectedKey, StringComparison.Ordinal))
            throw new CryptographicException("El scope del cache offline no coincide con su scope autenticado.");
        return await _protector.UnprotectAsync<JornadaActualResponse>(new(row.Nonce, row.Ciphertext, row.Tag), expectedKey, cancellationToken);
    }

    private static string OutboxAssociatedData(string scopeHash, string scopedOperationId, long sequence) =>
        $"{scopeHash}|{scopedOperationId}|{sequence}";

    private static string HashScope(string scopeId)
    {
        if (string.IsNullOrWhiteSpace(scopeId)) throw new ArgumentException("El scope autenticado es obligatorio.", nameof(scopeId));
        return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(scopeId.Trim())));
    }

    public Task CloseAsync() => _database.CloseAsync();

    private async Task EnsureReadyAsync()
    {
        if (_ready) return;
        await _gate.WaitAsync();
        try
        {
            if (_ready) return;
            await _database.CreateTableAsync<JornadaOperationOutboxRow>();
            await _database.CreateTableAsync<JornadaStateCacheRow>();
            _ready = true;
        }
        finally { _gate.Release(); }
    }
}
