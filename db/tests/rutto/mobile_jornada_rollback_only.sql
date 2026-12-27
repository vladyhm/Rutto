/*
   SPEC09 / T013 technical regression, rollback-only.
   Creates a fully synthetic security identity, operator and journeys in DEV.
   Run only against MarVirtualDb_Dev. Do not run migration 004.

   SQL Server IDENTITY values can advance despite the outer ROLLBACK and leave
   gaps. The test requires every table row count to return to its prior value.
*/
SET NOCOUNT ON;
SET XACT_ABORT OFF;

IF DB_NAME() <> N'MarVirtualDb_Dev'
    THROW 51990, N'WRONG_DATABASE', 1;

DECLARE @ApplicationId uniqueidentifier,
        @RuttoApplicationId uniqueidentifier,
        @CompanyId uniqueidentifier,
        @RoleId int,
        @UnitId bigint,
        @RouteId bigint;

SELECT TOP (1) @ApplicationId = a.Id
FROM security.Applications a
JOIN security.Roles r ON r.ApplicationId = a.Id
WHERE a.Code = N'RUTTOAPP' AND a.IsActive = 1
  AND r.Name COLLATE Latin1_General_100_CI_AS = N'Operador'
ORDER BY a.CreatedAt;

SELECT TOP (1) @RuttoApplicationId = a.Id
FROM security.Applications a
WHERE a.Code = N'RUTTO' AND a.IsActive = 1
ORDER BY a.CreatedAt;

SELECT TOP (1) @RoleId = r.Id
FROM security.Roles r
WHERE r.ApplicationId = @ApplicationId
  AND r.Name COLLATE Latin1_General_100_CI_AS = N'Operador'
ORDER BY r.Id;

SELECT TOP (1) @CompanyId = c.Id, @UnitId = u.UnidadId, @RouteId = rt.RutaId
FROM security.GeneralCompanies c
JOIN security.CompanyApplications ca ON ca.GeneralCompanyId = c.Id
JOIN RUTTO.Unidad u ON u.CompanyId = c.Id AND u.Activa = 1
JOIN RUTTO.Ruta rt ON rt.CompanyId = c.Id AND rt.Activa = 1
WHERE ca.ApplicationId = @RuttoApplicationId AND ca.IsActive = 1 AND c.IsActive = 1
ORDER BY c.CreatedAt, u.UnidadId, rt.RutaId;

IF @ApplicationId IS NULL OR @RuttoApplicationId IS NULL OR @CompanyId IS NULL OR @RoleId IS NULL OR @UnitId IS NULL OR @RouteId IS NULL
    THROW 51991, N'NO_ELIGIBLE_SYNTHETIC_CONTEXT', 1;

DECLARE @UsersBefore bigint = (SELECT COUNT_BIG(*) FROM security.Users),
        @ApplicationUsersBefore bigint = (SELECT COUNT_BIG(*) FROM security.ApplicationUsers),
        @UserRolesBefore bigint = (SELECT COUNT_BIG(*) FROM security.UserRoles),
        @OperatorsBefore bigint = (SELECT COUNT_BIG(*) FROM RUTTO.Operador),
        @JourneysBefore bigint = (SELECT COUNT_BIG(*) FROM RUTTO.Jornada),
        @TripsBefore bigint = (SELECT COUNT_BIG(*) FROM RUTTO.Viaje),
        @EventsBefore bigint = (SELECT COUNT_BIG(*) FROM RUTTO.EventoJornada);

DECLARE @SyntheticUserId uniqueidentifier = NEWID(),
        @SyntheticOperatorId bigint,
        @JourneyA bigint, @JourneyB bigint, @JourneyC bigint, @JourneyD bigint, @JourneyE bigint, @JourneyF bigint, @JourneyG bigint,
        @Now datetimeoffset(3) = SYSDATETIMEOFFSET(),
        @OccurredAt datetimeoffset(3),
        @NormalFinishAt datetime2(3),
        @Passed bit = 0,
        @ReplayVerified bit = 0,
        @AllSixActions bit = 0,
        @NormalFinishVerified bit = 0,
        @PauseCompoundClose bit = 0,
        @WaitCompoundClose bit = 0,
        @PauseToWaitWithClose bit = 0,
        @WaitToPauseWithClose bit = 0,
        @PauseToWaitRejected bit = 0,
        @WaitToPauseRejected bit = 0,
        @DoubleOpenRejected bit = 0,
        @RequireOperatorAccepted bit = 0,
        @OperationId uniqueidentifier,
        @StartOperationId uniqueidentifier,
        @EventsBeforeRejectedTransition bigint = NULL,
        @RejectedEventCount bigint = NULL,
        @RejectedResultRowsBefore int = NULL,
        @RejectedResultRowsAfter int = NULL,
        @PauseToWaitRejectedError int = NULL,
        @WaitToPauseRejectedError int = NULL,
        @PauseToWaitEventsBefore bigint = NULL,
        @WaitToPauseEventsBefore bigint = NULL,
        @PauseToWaitAt datetime2(3) = NULL,
        @WaitToPauseAt datetime2(3) = NULL,
        @RejectedErrorNumber int = NULL,
        @ErrorNumber int = NULL;

DECLARE @Results TABLE
(
    EventId nvarchar(20) NOT NULL,
    JornadaId nvarchar(20) NOT NULL,
    ViajeId nvarchar(20) NOT NULL,
    TipoEvento nvarchar(50) NOT NULL,
    OcurridoEn datetime2(3) NOT NULL,
    OperationId uniqueidentifier NOT NULL,
    Replayed bit NOT NULL
);

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT security.Users
        (Id, UserName, Email, PasswordHash, PasswordSalt, IsActive, MustChangePass,
         CreatedAt, Name, EmailActivated, IsBlocked, IsDeleted, SalesActivationStatus)
    VALUES
        (@SyntheticUserId, CONCAT(N'spec09-', CONVERT(nvarchar(36), @SyntheticUserId)),
         CONCAT(CONVERT(nvarchar(36), @SyntheticUserId), N'@invalid.example'),
         HASHBYTES('SHA2_256', CONVERT(varbinary(16), @SyntheticUserId)),
         HASHBYTES('SHA2_256', CONVERT(varbinary(16), NEWID())),
         1, 0, SYSUTCDATETIME(), N'SPEC09 synthetic rollback test', 1, 0, 0, 1);

    INSERT security.ApplicationUsers (ApplicationId, UserId, IsActive)
    VALUES (@ApplicationId, @SyntheticUserId, 1);
    INSERT security.UserRoles (UserId, RoleId, ApplicationId)
    VALUES (@SyntheticUserId, @RoleId, @ApplicationId);
    INSERT RUTTO.Operador (CompanyId, CodigoOperador, NombreCompleto, Activo, UserId)
    VALUES (@CompanyId, CONCAT(N'SPEC09-', CONVERT(nvarchar(36), @SyntheticUserId)),
            N'SPEC09 synthetic rollback test', 1, @SyntheticUserId);
    SET @SyntheticOperatorId = CONVERT(bigint, SCOPE_IDENTITY());

    EXEC RUTTO.Mobile_RequireOperator
         @CompanyId = @CompanyId, @UserId = @SyntheticUserId, @ApplicationId = @ApplicationId;
    SET @RequireOperatorAccepted = 1;

    /* Scenario A: all six allowed events in order. */
    INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
    VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, CONVERT(datetime2(3), @Now), N'Abierta');
    SET @JourneyA = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT RUTTO.Viaje
        (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
    VALUES (@CompanyId, @JourneyA, @RouteId, N'Programado', CONVERT(datetime2(3), @Now),
            DATEADD(hour, 8, CONVERT(datetime2(3), @Now)));

    SET @StartOperationId = NEWID();
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @StartOperationId, N'InicioJornada', @Now, 0;
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @StartOperationId, N'InicioJornada', @Now, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 5, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioPausa', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 10, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'FinPausa', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 15, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioEspera', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 20, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'FinEspera', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 25, @Now);
    SET @NormalFinishAt = CONVERT(datetime2(3), SWITCHOFFSET(@OccurredAt, '+00:00'));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'FinJornada', @OccurredAt, 0;

    IF (SELECT COUNT(*) FROM @Results) = 7
       AND (SELECT COUNT(DISTINCT EventId) FROM @Results) = 6
       AND NOT EXISTS (SELECT 1 FROM @Results WHERE Replayed = 1 AND OperationId <> @StartOperationId)
       AND NOT EXISTS
       (
           SELECT expected.TipoEvento FROM
           (VALUES (N'InicioJornada'), (N'InicioPausa'), (N'FinPausa'),
                   (N'InicioEspera'), (N'FinEspera'), (N'FinJornada')) expected(TipoEvento)
           EXCEPT SELECT DISTINCT TipoEvento FROM @Results
       )
       AND NOT EXISTS
       (
           SELECT DISTINCT TipoEvento FROM @Results
           EXCEPT
           SELECT expected.TipoEvento FROM
           (VALUES (N'InicioJornada'), (N'InicioPausa'), (N'FinPausa'),
                   (N'InicioEspera'), (N'FinEspera'), (N'FinJornada')) expected(TipoEvento)
       )
        SET @AllSixActions = 1;

    IF (SELECT COUNT(*) FROM @Results WHERE OperationId = @StartOperationId) = 2
       AND (SELECT COUNT(DISTINCT EventId) FROM @Results WHERE OperationId = @StartOperationId) = 1
       AND (SELECT MIN(CONVERT(int, Replayed)) FROM @Results WHERE OperationId = @StartOperationId) = 0
       AND (SELECT MAX(CONVERT(int, Replayed)) FROM @Results WHERE OperationId = @StartOperationId) = 1
       AND (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyA) = 6
       AND (SELECT COUNT(DISTINCT OperationId) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyA) = 6
        SET @ReplayVerified = 1;

    IF EXISTS
    (
        SELECT 1
        FROM RUTTO.Jornada j
        JOIN RUTTO.Viaje v ON v.CompanyId=j.CompanyId AND v.JornadaId=j.JornadaId
        WHERE j.CompanyId=@CompanyId AND j.JornadaId=@JourneyA AND v.ViajeId =
              (SELECT TOP (1) ViajeId FROM RUTTO.EventoJornada
               WHERE CompanyId=@CompanyId AND JornadaId=@JourneyA AND TipoEvento=N'FinJornada'
               ORDER BY OcurridoEn DESC, EventoId DESC)
          AND j.Estado=N'Finalizada' AND j.FinEn=@NormalFinishAt AND v.FinRealEn=@NormalFinishAt
    )
        SET @NormalFinishVerified = 1;

    /* Scenario B: finalization closes an open pause and emits FinPausa + FinJornada. */
    INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
    VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, DATEADD(hour, 1, CONVERT(datetime2(3), @Now)), N'Abierta');
    SET @JourneyB = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
    VALUES (@CompanyId, @JourneyB, @RouteId, N'Programado', DATEADD(hour, 1, CONVERT(datetime2(3), @Now)), DATEADD(hour, 9, CONVERT(datetime2(3), @Now)));
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(hour, 1, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyB, @OperationId, N'InicioJornada', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 5, DATEADD(hour, 1, @Now));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyB, @OperationId, N'InicioPausa', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 10, DATEADD(hour, 1, @Now));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyB, @OperationId, N'FinJornada', @OccurredAt, 1;
    IF (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyB
        AND TipoEvento IN (N'FinPausa',N'FinJornada')) = 2
       AND (SELECT Estado FROM RUTTO.Jornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyB) = N'Finalizada'
        SET @PauseCompoundClose = 1;

    /* Scenario C: finalization closes an open wait and emits FinEspera + FinJornada. */
    INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
    VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, DATEADD(hour, 2, CONVERT(datetime2(3), @Now)), N'Abierta');
    SET @JourneyC = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
    VALUES (@CompanyId, @JourneyC, @RouteId, N'Programado', DATEADD(hour, 2, CONVERT(datetime2(3), @Now)), DATEADD(hour, 10, CONVERT(datetime2(3), @Now)));
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(hour, 2, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyC, @OperationId, N'InicioJornada', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 5, DATEADD(hour, 2, @Now));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyC, @OperationId, N'InicioEspera', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 10, DATEADD(hour, 2, @Now));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyC, @OperationId, N'FinJornada', @OccurredAt, 1;
    IF (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyC
        AND TipoEvento IN (N'FinEspera',N'FinJornada')) = 2
       AND (SELECT Estado FROM RUTTO.Jornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyC) = N'Finalizada'
        SET @WaitCompoundClose = 1;

    /* Scenario D: pause/wait crossovers close the previous state when confirmed. */
    INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
    VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, DATEADD(hour, 3, CONVERT(datetime2(3), @Now)), N'Abierta');
    SET @JourneyD = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
    VALUES (@CompanyId, @JourneyD, @RouteId, N'Programado', DATEADD(hour, 3, CONVERT(datetime2(3), @Now)), DATEADD(hour, 11, CONVERT(datetime2(3), @Now)));
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(hour, 3, @Now);
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyD, @OperationId, N'InicioJornada', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 5, DATEADD(hour, 3, @Now));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyD, @OperationId, N'InicioPausa', @OccurredAt, 0;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 10, DATEADD(hour, 3, @Now));
    SET @PauseToWaitAt = CONVERT(datetime2(3), SWITCHOFFSET(@OccurredAt, '+00:00'));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyD, @OperationId, N'InicioEspera', @OccurredAt, 1;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 15, DATEADD(hour, 3, @Now));
    SET @WaitToPauseAt = CONVERT(datetime2(3), SWITCHOFFSET(@OccurredAt, '+00:00'));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyD, @OperationId, N'InicioPausa', @OccurredAt, 1;
    SET @OperationId = NEWID();
    SET @OccurredAt = DATEADD(minute, 20, DATEADD(hour, 3, @Now));
    INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
        @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyD, @OperationId, N'FinJornada', @OccurredAt, 1;

    IF (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD) = 8
       AND (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'FinPausa') = 2
       AND (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'FinEspera') = 1
       AND (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'InicioEspera') = 1
       AND (SELECT COUNT(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'InicioPausa') = 2
       AND (SELECT Estado FROM RUTTO.Jornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD)=N'Finalizada'
       AND EXISTS (SELECT 1 FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'FinPausa' AND OcurridoEn=@PauseToWaitAt)
       AND EXISTS (SELECT 1 FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'InicioEspera' AND OcurridoEn=@PauseToWaitAt)
        SET @PauseToWaitWithClose = 1;
    IF @PauseToWaitWithClose=1
       AND EXISTS (SELECT 1 FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'FinEspera' AND OcurridoEn=@WaitToPauseAt)
       AND EXISTS (SELECT 1 FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyD AND TipoEvento=N'InicioPausa' AND OcurridoEn=@WaitToPauseAt)
        SET @WaitToPauseWithClose = 1;

    /* Scenario E/F: two simultaneously open synthetic journeys must be rejected by Current. */
    INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
    VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, DATEADD(hour, 4, CONVERT(datetime2(3), @Now)), N'Abierta');
    SET @JourneyF = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
    VALUES (@CompanyId, @JourneyF, @RouteId, N'Programado', DATEADD(hour, 4, CONVERT(datetime2(3), @Now)), DATEADD(hour, 12, CONVERT(datetime2(3), @Now)));
    INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
    VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, DATEADD(hour, 5, CONVERT(datetime2(3), @Now)), N'Abierta');
    SET @JourneyG = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
    VALUES (@CompanyId, @JourneyG, @RouteId, N'Programado', DATEADD(hour, 5, CONVERT(datetime2(3), @Now)), DATEADD(hour, 13, CONVERT(datetime2(3), @Now)));

    BEGIN TRY
        EXEC RUTTO.Operacion_Mobile_Jornada_Actual
             @CompanyId = @CompanyId, @UserId = @SyntheticUserId, @ApplicationId = @ApplicationId;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 52004 SET @DoubleOpenRejected = 1;
        ELSE THROW;
    END CATCH;

    IF @ReplayVerified=1 AND @AllSixActions = 1 AND @NormalFinishVerified=1
       AND @PauseCompoundClose = 1 AND @WaitCompoundClose = 1
       AND @PauseToWaitWithClose=1 AND @WaitToPauseWithClose=1
       AND @DoubleOpenRejected = 1 AND @RequireOperatorAccepted = 1
        SET @Passed = 1;

    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SET @ErrorNumber = ERROR_NUMBER();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;

/* Expected conflict phase: pausing -> waiting without confirmation. The SP error
   rolls back the caller's outer transaction too, so this is isolated from the
   successful scenarios above. */
IF @ErrorNumber IS NULL
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        SET @SyntheticUserId = NEWID();
        INSERT security.Users
            (Id, UserName, Email, PasswordHash, PasswordSalt, IsActive, MustChangePass,
             CreatedAt, Name, EmailActivated, IsBlocked, IsDeleted, SalesActivationStatus)
        VALUES
            (@SyntheticUserId, CONCAT(N'spec09-reject-', CONVERT(nvarchar(36), @SyntheticUserId)),
             CONCAT(CONVERT(nvarchar(36), @SyntheticUserId), N'@invalid.example'),
             HASHBYTES('SHA2_256', CONVERT(varbinary(16), @SyntheticUserId)),
             HASHBYTES('SHA2_256', CONVERT(varbinary(16), NEWID())),
             1, 0, SYSUTCDATETIME(), N'SPEC09 synthetic rollback test', 1, 0, 0, 1);
        INSERT security.ApplicationUsers (ApplicationId, UserId, IsActive) VALUES (@ApplicationId, @SyntheticUserId, 1);
        INSERT security.UserRoles (UserId, RoleId, ApplicationId) VALUES (@SyntheticUserId, @RoleId, @ApplicationId);
        INSERT RUTTO.Operador (CompanyId, CodigoOperador, NombreCompleto, Activo, UserId)
        VALUES (@CompanyId, CONCAT(N'SPEC09-R1-', CONVERT(nvarchar(36), @SyntheticUserId)), N'SPEC09 synthetic reject test', 1, @SyntheticUserId);
        SET @SyntheticOperatorId = CONVERT(bigint, SCOPE_IDENTITY());
        INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
        VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, CONVERT(datetime2(3), @Now), N'Abierta');
        SET @JourneyA = CONVERT(bigint, SCOPE_IDENTITY());
        INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
        VALUES (@CompanyId, @JourneyA, @RouteId, N'Programado', CONVERT(datetime2(3), @Now), DATEADD(hour, 8, CONVERT(datetime2(3), @Now)));
        SET @OperationId = NEWID();
        INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
            @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioJornada', @Now, 0;
        SET @OperationId = NEWID();
        SET @OccurredAt = DATEADD(minute, 5, @Now);
        INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
            @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioPausa', @OccurredAt, 0;
        SET @EventsBeforeRejectedTransition = (SELECT COUNT_BIG(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyA);
        SET @RejectedResultRowsBefore = (SELECT COUNT(*) FROM @Results);
        SET @OperationId = NEWID();
        SET @OccurredAt = DATEADD(minute, 10, @Now);
        BEGIN TRY
            EXEC RUTTO.Operacion_Mobile_Jornada_Apply
                @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioEspera', @OccurredAt, 0;
        END TRY
        BEGIN CATCH
            SET @RejectedErrorNumber = ERROR_NUMBER();
        END CATCH;
        SET @RejectedResultRowsAfter = (SELECT COUNT(*) FROM @Results);
        IF @RejectedErrorNumber=52004 AND @EventsBeforeRejectedTransition=2
           AND @RejectedResultRowsBefore=@RejectedResultRowsAfter
            SET @PauseToWaitRejected=1;
        SET @PauseToWaitRejectedError=@RejectedErrorNumber;
        SET @PauseToWaitEventsBefore=@EventsBeforeRejectedTransition;
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @ErrorNumber = ERROR_NUMBER();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END CATCH;
END;

/* Expected conflict phase: waiting -> pausing without confirmation. */
IF @ErrorNumber IS NULL
BEGIN
    SET @RejectedErrorNumber = NULL;
    SET @EventsBeforeRejectedTransition = NULL;
    SET @RejectedResultRowsBefore = NULL;
    SET @RejectedResultRowsAfter = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        SET @SyntheticUserId = NEWID();
        INSERT security.Users
            (Id, UserName, Email, PasswordHash, PasswordSalt, IsActive, MustChangePass,
             CreatedAt, Name, EmailActivated, IsBlocked, IsDeleted, SalesActivationStatus)
        VALUES
            (@SyntheticUserId, CONCAT(N'spec09-reject-', CONVERT(nvarchar(36), @SyntheticUserId)),
             CONCAT(CONVERT(nvarchar(36), @SyntheticUserId), N'@invalid.example'),
             HASHBYTES('SHA2_256', CONVERT(varbinary(16), @SyntheticUserId)),
             HASHBYTES('SHA2_256', CONVERT(varbinary(16), NEWID())),
             1, 0, SYSUTCDATETIME(), N'SPEC09 synthetic rollback test', 1, 0, 0, 1);
        INSERT security.ApplicationUsers (ApplicationId, UserId, IsActive) VALUES (@ApplicationId, @SyntheticUserId, 1);
        INSERT security.UserRoles (UserId, RoleId, ApplicationId) VALUES (@SyntheticUserId, @RoleId, @ApplicationId);
        INSERT RUTTO.Operador (CompanyId, CodigoOperador, NombreCompleto, Activo, UserId)
        VALUES (@CompanyId, CONCAT(N'SPEC09-R2-', CONVERT(nvarchar(36), @SyntheticUserId)), N'SPEC09 synthetic reject test', 1, @SyntheticUserId);
        SET @SyntheticOperatorId = CONVERT(bigint, SCOPE_IDENTITY());
        INSERT RUTTO.Jornada (CompanyId, OperadorId, UnidadId, InicioEn, Estado)
        VALUES (@CompanyId, @SyntheticOperatorId, @UnitId, CONVERT(datetime2(3), @Now), N'Abierta');
        SET @JourneyA = CONVERT(bigint, SCOPE_IDENTITY());
        INSERT RUTTO.Viaje (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn)
        VALUES (@CompanyId, @JourneyA, @RouteId, N'Programado', CONVERT(datetime2(3), @Now), DATEADD(hour, 8, CONVERT(datetime2(3), @Now)));
        SET @OperationId = NEWID();
        INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
            @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioJornada', @Now, 0;
        SET @OperationId = NEWID();
        SET @OccurredAt = DATEADD(minute, 5, @Now);
        INSERT @Results EXEC RUTTO.Operacion_Mobile_Jornada_Apply
            @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioEspera', @OccurredAt, 0;
        SET @EventsBeforeRejectedTransition = (SELECT COUNT_BIG(*) FROM RUTTO.EventoJornada WHERE CompanyId=@CompanyId AND JornadaId=@JourneyA);
        SET @RejectedResultRowsBefore = (SELECT COUNT(*) FROM @Results);
        SET @OperationId = NEWID();
        SET @OccurredAt = DATEADD(minute, 10, @Now);
        BEGIN TRY
            EXEC RUTTO.Operacion_Mobile_Jornada_Apply
                @CompanyId, @SyntheticUserId, @ApplicationId, @JourneyA, @OperationId, N'InicioPausa', @OccurredAt, 0;
        END TRY
        BEGIN CATCH
            SET @RejectedErrorNumber = ERROR_NUMBER();
        END CATCH;
        SET @RejectedResultRowsAfter = (SELECT COUNT(*) FROM @Results);
        IF @RejectedErrorNumber=52004 AND @EventsBeforeRejectedTransition=2
           AND @RejectedResultRowsBefore=@RejectedResultRowsAfter
            SET @WaitToPauseRejected=1;
        SET @WaitToPauseRejectedError=@RejectedErrorNumber;
        SET @WaitToPauseEventsBefore=@EventsBeforeRejectedTransition;
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @ErrorNumber = ERROR_NUMBER();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END CATCH;
END;

SET @Passed = IIF(@ErrorNumber IS NULL AND @ReplayVerified=1 AND @AllSixActions=1
                  AND @NormalFinishVerified=1 AND @PauseCompoundClose=1 AND @WaitCompoundClose=1
                  AND @PauseToWaitWithClose=1 AND @WaitToPauseWithClose=1
                  AND @PauseToWaitRejected=1 AND @WaitToPauseRejected=1
                  AND @DoubleOpenRejected=1 AND @RequireOperatorAccepted=1, 1, 0);

DECLARE @UsersAfter bigint = (SELECT COUNT_BIG(*) FROM security.Users),
        @ApplicationUsersAfter bigint = (SELECT COUNT_BIG(*) FROM security.ApplicationUsers),
        @UserRolesAfter bigint = (SELECT COUNT_BIG(*) FROM security.UserRoles),
        @OperatorsAfter bigint = (SELECT COUNT_BIG(*) FROM RUTTO.Operador),
        @JourneysAfter bigint = (SELECT COUNT_BIG(*) FROM RUTTO.Jornada),
        @TripsAfter bigint = (SELECT COUNT_BIG(*) FROM RUTTO.Viaje),
        @EventsAfter bigint = (SELECT COUNT_BIG(*) FROM RUTTO.EventoJornada);

SELECT @Passed AS DeveloperTestPassed,
       @RequireOperatorAccepted AS MobileRequireOperatorAccepted,
       @AllSixActions AS AllSixActionsVerified,
       @ReplayVerified AS SameOperationReplayVerified,
       @NormalFinishVerified AS NormalFinishTimestampsVerified,
       @PauseCompoundClose AS PauseCompoundCloseVerified,
       @WaitCompoundClose AS WaitCompoundCloseVerified,
       @PauseToWaitWithClose AS PauseToWaitCloseVerified,
       @WaitToPauseWithClose AS WaitToPauseCloseVerified,
       @PauseToWaitRejected AS PauseToWaitWithoutConfirmationRejected,
       @WaitToPauseRejected AS WaitToPauseWithoutConfirmationRejected,
       @PauseToWaitRejectedError AS PauseToWaitErrorNumber,
       @WaitToPauseRejectedError AS WaitToPauseErrorNumber,
       @PauseToWaitEventsBefore AS PauseToWaitEventsBefore,
       @WaitToPauseEventsBefore AS WaitToPauseEventsBefore,
       @DoubleOpenRejected AS DoubleOpenJourneyRejected,
       @ErrorNumber AS ErrorNumber,
       IIF(@UsersBefore=@UsersAfter AND @ApplicationUsersBefore=@ApplicationUsersAfter
           AND @UserRolesBefore=@UserRolesAfter AND @OperatorsBefore=@OperatorsAfter
           AND @JourneysBefore=@JourneysAfter AND @TripsBefore=@TripsAfter
           AND @EventsBefore=@EventsAfter, CAST(1 AS bit), CAST(0 AS bit)) AS AggregateCountsRestored,
       @UsersBefore AS UsersBefore, @UsersAfter AS UsersAfter,
       @ApplicationUsersBefore AS ApplicationUsersBefore, @ApplicationUsersAfter AS ApplicationUsersAfter,
       @UserRolesBefore AS UserRolesBefore, @UserRolesAfter AS UserRolesAfter,
       @OperatorsBefore AS OperatorsBefore, @OperatorsAfter AS OperatorsAfter,
       @JourneysBefore AS JourneysBefore, @JourneysAfter AS JourneysAfter,
       @TripsBefore AS TripsBefore, @TripsAfter AS TripsAfter,
       @EventsBefore AS EventsBefore, @EventsAfter AS EventsAfter;

IF @Passed <> 1 OR @ErrorNumber IS NOT NULL
    PRINT N'ROLLBACK_ONLY_REGRESSION_FAILED; inspect the diagnostic result row above.';
