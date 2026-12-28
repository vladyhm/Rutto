-- SPEC09. Operaciones de operador; todas las reglas de dominio permanecen en SQL.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Mobile_RequireOperator]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @CompanyId IS NULL OR @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N'INVALID_REQUEST', 1;

    -- The token identifies the mobile app. No web-user membership is required.
    IF NOT EXISTS (
        SELECT 1
        FROM security.Applications a
        JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.IsActive=1
        JOIN security.Users u ON u.Id=au.UserId
        JOIN security.UserRoles ur ON ur.UserId=u.Id AND ur.ApplicationId=a.Id
        JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=a.Id
        WHERE a.Id=@ApplicationId AND a.Code=N'RUTTOAPP' AND a.IsActive=1
          AND u.Id=@UserId AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0
          AND u.EmailActivated=1 AND u.SalesActivationStatus=1
          AND r.Name COLLATE Latin1_General_100_CI_AS=N'Operador'
    ) THROW 52002, N'FORBIDDEN', 1;

    -- Resolve only an unambiguous active operator/company in canonical RUTTO.
    IF (SELECT COUNT_BIG(*) FROM security.Applications
        WHERE Code=N'RUTTO' AND IsActive=1) <> 1
        THROW 52002, N'FORBIDDEN', 1;
    IF (SELECT COUNT_BIG(*)
        FROM RUTTO.Operador o
        JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
        JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1) <> 1
        THROW 52002, N'FORBIDDEN', 1;
    IF NOT EXISTS (
        SELECT 1 FROM RUTTO.Operador o
        JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
        JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1 AND o.CompanyId=@CompanyId
    ) THROW 52002, N'FORBIDDEN', 1;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Operacion_Mobile_Jornada_Actual]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    EXEC [RUTTO].[Mobile_RequireOperator] @CompanyId, @UserId, @ApplicationId;

    DECLARE @OperatorId bigint;
    SELECT @OperatorId = MIN(o.OperadorId)
    FROM [RUTTO].[Operador] o
    WHERE o.CompanyId = @CompanyId AND o.UserId = @UserId AND o.Activo = 1;

    IF (SELECT COUNT_BIG(*) FROM [RUTTO].[Operador] o
        WHERE o.CompanyId = @CompanyId AND o.UserId = @UserId AND o.Activo = 1) > 1
        THROW 52004, N'CONFLICT', 1;

    IF @OperatorId IS NOT NULL AND (
        SELECT COUNT_BIG(*) FROM [RUTTO].[Jornada] j
        WHERE j.CompanyId = @CompanyId AND j.OperadorId = @OperatorId AND j.FinEn IS NULL
    ) > 1
        THROW 52004, N'CONFLICT', 1;

    ;WITH Candidate AS (
        SELECT TOP (1)
            j.JornadaId, j.CompanyId, j.OperadorId, j.UnidadId, j.InicioEn AS ScheduledStart,
            j.FinEn, j.Estado AS JornadaState,
            v.ViajeId, v.Estado AS TripState, v.InicioRealEn, v.FinRealEn,
            u.CodigoUnidad, u.Marca, u.Modelo, u.Placas,
            ROW_NUMBER() OVER (ORDER BY v.InicioProgramadoEn, v.ViajeId) AS rn
        FROM [RUTTO].[Jornada] j
        JOIN [RUTTO].[Viaje] v ON v.CompanyId = j.CompanyId AND v.JornadaId = j.JornadaId
        JOIN [RUTTO].[Unidad] u ON u.CompanyId = j.CompanyId AND u.UnidadId = j.UnidadId
        WHERE j.CompanyId = @CompanyId AND j.OperadorId = @OperatorId
          AND j.FinEn IS NULL AND j.Estado = N'Abierta'
          AND (v.Estado = N'Programado' OR v.InicioRealEn IS NOT NULL)
        ORDER BY CASE WHEN v.InicioRealEn IS NOT NULL THEN 0 ELSE 1 END,
                 v.InicioProgramadoEn, v.ViajeId
    ), EventState AS (
        SELECT c.JornadaId, c.ViajeId,
            (SELECT TOP (1) e.OcurridoEn FROM [RUTTO].[EventoJornada] e
             WHERE e.CompanyId = c.CompanyId AND e.JornadaId = c.JornadaId
               AND e.TipoEvento = N'InicioJornada' ORDER BY e.OcurridoEn, e.EventoId) AS StartedAt,
            (SELECT TOP (1) e.OcurridoEn FROM [RUTTO].[EventoJornada] e
             WHERE e.CompanyId = c.CompanyId AND e.JornadaId = c.JornadaId
               AND e.TipoEvento = N'FinJornada' ORDER BY e.OcurridoEn, e.EventoId) AS EventFinishedAt,
            (SELECT TOP (1) e.TipoEvento FROM [RUTTO].[EventoJornada] e
             WHERE e.CompanyId = c.CompanyId AND e.JornadaId = c.JornadaId
               AND e.TipoEvento IN (N'InicioPausa', N'FinPausa') ORDER BY e.OcurridoEn DESC, e.EventoId DESC) AS LastPauseEvent,
            (SELECT TOP (1) e.TipoEvento FROM [RUTTO].[EventoJornada] e
             WHERE e.CompanyId = c.CompanyId AND e.JornadaId = c.JornadaId
               AND e.TipoEvento IN (N'InicioEspera', N'FinEspera') ORDER BY e.OcurridoEn DESC, e.EventoId DESC) AS LastWaitEvent
        FROM Candidate c
    )
    SELECT
        CONVERT(nvarchar(200), usr.[Name]) AS UserName,
        CONVERT(nvarchar(200), company.[Name]) AS CompanyName,
        CONVERT(nvarchar(20), c.JornadaId) AS JornadaId,
        CONVERT(nvarchar(20), c.ViajeId) AS ViajeId,
        c.JornadaState,
        c.TripState,
        CONVERT(nvarchar(20), c.UnidadId) AS UnitId,
        CONCAT(c.CodigoUnidad, N' · ', NULLIF(CONCAT(c.Marca, N' ', c.Modelo), N' '), N' · ', c.Placas) AS UnitLabel,
        c.ScheduledStart,
        es.StartedAt,
        COALESCE(c.FinEn, es.EventFinishedAt, c.FinRealEn) AS FinishedAt,
        CASE
            WHEN c.JornadaId IS NULL THEN N'unassigned'
            WHEN c.FinEn IS NOT NULL OR es.EventFinishedAt IS NOT NULL OR c.FinRealEn IS NOT NULL THEN N'finished'
            WHEN es.StartedAt IS NULL THEN N'assigned'
            WHEN es.LastPauseEvent = N'InicioPausa' THEN N'paused'
            WHEN es.LastWaitEvent = N'InicioEspera' THEN N'waiting'
            ELSE N'active'
        END AS FlowState,
        CAST(NULL AS int) AS IncidentCount
    FROM [security].[Users] usr
    JOIN [security].[GeneralCompanies] company ON company.Id = @CompanyId AND company.IsActive = 1
    LEFT JOIN Candidate c ON 1 = 1
    LEFT JOIN EventState es ON es.JornadaId = c.JornadaId AND es.ViajeId = c.ViajeId
    WHERE usr.Id = @UserId AND usr.IsActive = 1 AND usr.IsDeleted = 0;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Operacion_Mobile_Jornada_Apply]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @JornadaId bigint,
    @OperationId uniqueidentifier,
    @Action nvarchar(50),
    @OccurredAt datetimeoffset(3),
    @ClosePreviousState bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    EXEC [RUTTO].[Mobile_RequireOperator] @CompanyId, @UserId, @ApplicationId;

    IF @JornadaId IS NULL OR @JornadaId <= 0 OR @OperationId IS NULL OR @OperationId = '00000000-0000-0000-0000-000000000000'
       OR @OccurredAt IS NULL OR @ClosePreviousState IS NULL
       OR @Action NOT IN (N'InicioJornada', N'InicioPausa', N'FinPausa', N'InicioEspera', N'FinEspera', N'FinJornada')
        THROW 52001, N'INVALID_REQUEST', 1;

    DECLARE @OccurredAtUtc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@OccurredAt, '+00:00'));
    DECLARE @OperatorId bigint;
    SELECT @OperatorId = MIN(o.OperadorId)
    FROM [RUTTO].[Operador] o
    WHERE o.CompanyId = @CompanyId AND o.UserId = @UserId AND o.Activo = 1;
    IF @OperatorId IS NULL OR (SELECT COUNT_BIG(*) FROM [RUTTO].[Operador] o
        WHERE o.CompanyId = @CompanyId AND o.UserId = @UserId AND o.Activo = 1) <> 1
        THROW 52002, N'FORBIDDEN', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @LockResult int;
        DECLARE @LockResource nvarchar(255) = N'RUTTO.Operacion.Viaje.' + CONVERT(nvarchar(36), @CompanyId);
        EXEC @LockResult = sys.sp_getapplock
            @Resource = @LockResource, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @LockResult < 0 THROW 52005, N'UNAVAILABLE', 1;

        DECLARE @ExistingEventId bigint, @ExistingJornadaId bigint, @ExistingTripId bigint,
                @ExistingAction nvarchar(50), @ExistingOccurredAt datetime2(3);
        SELECT @ExistingEventId = e.EventoId, @ExistingJornadaId = e.JornadaId,
               @ExistingTripId = e.ViajeId, @ExistingAction = e.TipoEvento,
               @ExistingOccurredAt = e.OcurridoEn
        FROM [RUTTO].[EventoJornada] e WITH (UPDLOCK, HOLDLOCK)
        WHERE e.CompanyId = @CompanyId AND e.OperationId = @OperationId;

        IF @ExistingEventId IS NOT NULL
        BEGIN
            IF @ExistingJornadaId <> @JornadaId OR @ExistingAction <> @Action OR @ExistingOccurredAt <> @OccurredAtUtc
                THROW 52004, N'CONFLICT', 1;
            COMMIT TRANSACTION;
            SELECT CONVERT(nvarchar(20), @ExistingEventId) AS EventId,
                   CONVERT(nvarchar(20), @ExistingJornadaId) AS JornadaId,
                   CONVERT(nvarchar(20), @ExistingTripId) AS ViajeId,
                   @ExistingAction AS TipoEvento, @ExistingOccurredAt AS OcurridoEn,
                   @OperationId AS OperationId, CAST(1 AS bit) AS Replayed;
            RETURN;
        END;

        DECLARE @TripId bigint, @JourneyStartedAt datetime2(3), @JourneyFinishedAt datetime2(3),
                @LastPauseEvent nvarchar(50), @LastWaitEvent nvarchar(50), @JourneyFinEn datetime2(3);
        SELECT TOP (1) @TripId = v.ViajeId, @JourneyFinEn = j.FinEn
        FROM [RUTTO].[Jornada] j WITH (UPDLOCK, HOLDLOCK)
        JOIN [RUTTO].[Viaje] v WITH (UPDLOCK, HOLDLOCK)
          ON v.CompanyId = j.CompanyId AND v.JornadaId = j.JornadaId
        WHERE j.CompanyId = @CompanyId AND j.JornadaId = @JornadaId
          AND j.OperadorId = @OperatorId AND j.FinEn IS NULL AND j.Estado = N'Abierta'
          AND (v.Estado = N'Programado' OR v.InicioRealEn IS NOT NULL)
        ORDER BY CASE WHEN v.InicioRealEn IS NOT NULL THEN 0 ELSE 1 END, v.InicioProgramadoEn, v.ViajeId;
        IF @TripId IS NULL THROW 52003, N'NOT_FOUND', 1;

        SELECT @JourneyStartedAt = (SELECT TOP (1) OcurridoEn FROM [RUTTO].[EventoJornada]
                WHERE CompanyId=@CompanyId AND JornadaId=@JornadaId AND TipoEvento=N'InicioJornada'
                ORDER BY OcurridoEn,EventoId),
               @JourneyFinishedAt = (SELECT TOP (1) OcurridoEn FROM [RUTTO].[EventoJornada]
                WHERE CompanyId=@CompanyId AND JornadaId=@JornadaId AND TipoEvento=N'FinJornada'
                ORDER BY OcurridoEn,EventoId),
               @LastPauseEvent = (SELECT TOP (1) TipoEvento FROM [RUTTO].[EventoJornada]
                WHERE CompanyId=@CompanyId AND JornadaId=@JornadaId AND TipoEvento IN (N'InicioPausa',N'FinPausa')
                ORDER BY OcurridoEn DESC,EventoId DESC),
               @LastWaitEvent = (SELECT TOP (1) TipoEvento FROM [RUTTO].[EventoJornada]
                WHERE CompanyId=@CompanyId AND JornadaId=@JornadaId AND TipoEvento IN (N'InicioEspera',N'FinEspera')
                ORDER BY OcurridoEn DESC,EventoId DESC);

        DECLARE @IsPaused bit = IIF(@LastPauseEvent = N'InicioPausa', 1, 0);
        DECLARE @IsWaiting bit = IIF(@LastWaitEvent = N'InicioEspera', 1, 0);
        IF @JourneyFinishedAt IS NOT NULL THROW 52004, N'CONFLICT', 1;

        IF @Action = N'InicioJornada'
        BEGIN
            IF @JourneyStartedAt IS NOT NULL OR @IsPaused = 1 OR @IsWaiting = 1
                THROW 52004, N'CONFLICT', 1;
            IF (SELECT COUNT_BIG(*) FROM [RUTTO].[Jornada] j WITH (UPDLOCK, HOLDLOCK)
                WHERE j.CompanyId=@CompanyId AND j.OperadorId=@OperatorId AND j.FinEn IS NULL) > 1
                THROW 52004, N'CONFLICT', 1;
            IF NOT EXISTS (SELECT 1 FROM [RUTTO].[Viaje] v
                WHERE v.CompanyId=@CompanyId AND v.JornadaId=@JornadaId AND v.ViajeId=@TripId
                  AND v.Estado=N'Programado' AND v.InicioRealEn IS NULL)
                THROW 52004, N'CONFLICT', 1;
            UPDATE [RUTTO].[Viaje] SET InicioRealEn=@OccurredAtUtc
            WHERE CompanyId=@CompanyId AND JornadaId=@JornadaId AND ViajeId=@TripId AND InicioRealEn IS NULL;
        END
        ELSE
        BEGIN
            IF @JourneyStartedAt IS NULL OR @JourneyFinEn IS NOT NULL
                THROW 52004, N'CONFLICT', 1;

            IF @Action = N'FinJornada'
            BEGIN
                IF (@IsPaused = 1 OR @IsWaiting = 1) AND @ClosePreviousState = 0
                    THROW 52004, N'CONFLICT', 1;

                IF @IsPaused = 1
                    INSERT [RUTTO].[EventoJornada] (CompanyId,JornadaId,ViajeId,TipoEvento,OcurridoEn,RecibidoEn)
                    VALUES (@CompanyId,@JornadaId,@TripId,N'FinPausa',@OccurredAtUtc,SYSUTCDATETIME());

                IF @IsWaiting = 1
                    INSERT [RUTTO].[EventoJornada] (CompanyId,JornadaId,ViajeId,TipoEvento,OcurridoEn,RecibidoEn)
                    VALUES (@CompanyId,@JornadaId,@TripId,N'FinEspera',@OccurredAtUtc,SYSUTCDATETIME());

                UPDATE [RUTTO].[Viaje]
                SET FinRealEn = @OccurredAtUtc
                WHERE CompanyId = @CompanyId AND JornadaId = @JornadaId AND ViajeId = @TripId
                  AND FinRealEn IS NULL;
                IF @@ROWCOUNT <> 1 THROW 52004, N'CONFLICT', 1;

                UPDATE [RUTTO].[Jornada]
                SET FinEn = @OccurredAtUtc, Estado = N'Finalizada'
                WHERE CompanyId = @CompanyId AND JornadaId = @JornadaId
                  AND OperadorId = @OperatorId AND FinEn IS NULL AND Estado = N'Abierta';
                IF @@ROWCOUNT <> 1 THROW 52004, N'CONFLICT', 1;
            END
            ELSE IF @Action = N'InicioPausa'
            BEGIN
                IF @IsPaused = 1 OR (@IsWaiting = 1 AND @ClosePreviousState = 0) THROW 52004, N'CONFLICT', 1;
                IF @IsWaiting = 1
                    INSERT [RUTTO].[EventoJornada] (CompanyId,JornadaId,ViajeId,TipoEvento,OcurridoEn,RecibidoEn)
                    VALUES (@CompanyId,@JornadaId,@TripId,N'FinEspera',@OccurredAtUtc,SYSUTCDATETIME());
            END
            ELSE IF @Action = N'InicioEspera'
            BEGIN
                IF @IsWaiting = 1 OR (@IsPaused = 1 AND @ClosePreviousState = 0) THROW 52004, N'CONFLICT', 1;
                IF @IsPaused = 1
                    INSERT [RUTTO].[EventoJornada] (CompanyId,JornadaId,ViajeId,TipoEvento,OcurridoEn,RecibidoEn)
                    VALUES (@CompanyId,@JornadaId,@TripId,N'FinPausa',@OccurredAtUtc,SYSUTCDATETIME());
            END
            ELSE IF @Action = N'FinPausa' AND @IsPaused = 0 THROW 52004, N'CONFLICT', 1;
            ELSE IF @Action = N'FinEspera' AND @IsWaiting = 0 THROW 52004, N'CONFLICT', 1;
            ELSE IF @Action NOT IN (N'InicioPausa',N'FinPausa',N'InicioEspera',N'FinEspera',N'FinJornada')
                THROW 52001, N'INVALID_REQUEST', 1;
        END;

        INSERT [RUTTO].[EventoJornada] (CompanyId,JornadaId,ViajeId,TipoEvento,OcurridoEn,RecibidoEn,OperationId)
        VALUES (@CompanyId,@JornadaId,@TripId,@Action,@OccurredAtUtc,SYSUTCDATETIME(),@OperationId);
        DECLARE @EventId bigint = CONVERT(bigint, SCOPE_IDENTITY());
        COMMIT TRANSACTION;

        SELECT CONVERT(nvarchar(20), @EventId) AS EventId,
               CONVERT(nvarchar(20), @JornadaId) AS JornadaId,
               CONVERT(nvarchar(20), @TripId) AS ViajeId,
               @Action AS TipoEvento, @OccurredAtUtc AS OcurridoEn,
               @OperationId AS OperationId, CAST(0 AS bit) AS Replayed;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

