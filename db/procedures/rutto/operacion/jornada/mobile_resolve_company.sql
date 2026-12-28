-- SPEC09. Company scope resolver aligned with deployed Mac v3.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Mobile_ResolveCompanyForOperator]
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N'INVALID_REQUEST', 1;
    DECLARE @CompanyId uniqueidentifier;
    SELECT @CompanyId=MIN(CONVERT(char(36),o.CompanyId))
    FROM RUTTO.Operador o
    JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
    JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
    WHERE o.UserId=@UserId AND o.Activo=1
    HAVING COUNT_BIG(*)=1;
    IF @CompanyId IS NULL THROW 52002, N'FORBIDDEN', 1;
    EXEC RUTTO.Mobile_RequireOperator @CompanyId, @UserId, @ApplicationId;
    SELECT @CompanyId AS CompanyId, @ApplicationId AS ApplicationId;
END;
GO

