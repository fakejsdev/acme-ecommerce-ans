USE ACME_Shop;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'infra')
BEGIN
    EXEC(N'CREATE SCHEMA infra');
END;
GO

IF OBJECT_ID(N'infra.OutboxMessages', N'U') IS NOT NULL DROP TABLE infra.OutboxMessages;
GO

CREATE TABLE infra.OutboxMessages (
    Id          UNIQUEIDENTIFIER NOT NULL,
    Type        NVARCHAR(100)    NOT NULL,
    Payload     NVARCHAR(MAX)    NOT NULL,
    OccurredAt  DATETIME2(0)     NOT NULL CONSTRAINT DF_OutboxMessages_OccurredAt DEFAULT (SYSUTCDATETIME()),
    ProcessedAt DATETIME2(0)     NULL,
    Error       NVARCHAR(MAX)    NULL,

    CONSTRAINT PK_OutboxMessages PRIMARY KEY (Id)
);
GO

CREATE INDEX IX_OutboxMessages_Unprocessed ON infra.OutboxMessages (OccurredAt) WHERE ProcessedAt IS NULL;
GO
