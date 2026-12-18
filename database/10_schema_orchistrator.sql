IF DB_ID(N'ACME_Orchestrator') IS NULL
BEGIN
    CREATE DATABASE ACME_Orchestrator;
END;
GO

USE ACME_Orchestrator;
GO

IF OBJECT_ID(N'dbo.SagaEventLog', N'U') IS NOT NULL DROP TABLE dbo.SagaEventLog;
IF OBJECT_ID(N'dbo.OrderSagaState', N'U') IS NOT NULL DROP TABLE dbo.OrderSagaState;
GO

CREATE TABLE dbo.OrderSagaState (
    CorrelationId         UNIQUEIDENTIFIER NOT NULL,
    CurrentState          NVARCHAR(64)     NOT NULL,
    OrderId               INT              NOT NULL,
    OrderNumber           NVARCHAR(50)     NOT NULL,
    CustomerEmail         NVARCHAR(255)    NOT NULL,
    TotalAmount           DECIMAL(10,2)    NOT NULL,
    ExternalPaymentId     NVARCHAR(100)    NULL,
    PaymentTimeoutTokenId UNIQUEIDENTIFIER NULL,
    CreatedAt             DATETIME2(0)     NOT NULL CONSTRAINT DF_OrderSagaState_CreatedAt DEFAULT (GETDATE()),
    UpdatedAt             DATETIME2(0)     NOT NULL CONSTRAINT DF_OrderSagaState_UpdatedAt DEFAULT (GETDATE()),
    RowVersion            ROWVERSION       NOT NULL,

    CONSTRAINT PK_OrderSagaState            PRIMARY KEY (CorrelationId),
    CONSTRAINT UQ_OrderSagaState_OrderId    UNIQUE (OrderId),
    CONSTRAINT UQ_OrderSagaState_OrderNo    UNIQUE (OrderNumber),
    CONSTRAINT CK_OrderSagaState_State      CHECK (CurrentState IN (
        N'Initial',
        N'AwaitingPayment',
        N'Paid',
        N'Completed',
        N'PaymentTimedOut',
        N'Cancelled',
        N'Faulted'
    )),
    CONSTRAINT CK_OrderSagaState_Total      CHECK (TotalAmount > 0)
);
GO

CREATE INDEX IX_OrderSagaState_CurrentState ON dbo.OrderSagaState (CurrentState);
CREATE INDEX IX_OrderSagaState_OrderId      ON dbo.OrderSagaState (OrderId);
GO

CREATE TABLE dbo.SagaEventLog (
    Id            BIGINT           IDENTITY(1,1) NOT NULL,
    CorrelationId UNIQUEIDENTIFIER NOT NULL,
    EventName     NVARCHAR(100)    NOT NULL,
    FromState     NVARCHAR(64)     NULL,
    ToState       NVARCHAR(64)     NOT NULL,
    Payload       NVARCHAR(MAX)    NULL,
    OccurredAt    DATETIME2(0)     NOT NULL CONSTRAINT DF_SagaEventLog_OccurredAt DEFAULT (GETDATE()),

    CONSTRAINT PK_SagaEventLog                PRIMARY KEY (Id),
    CONSTRAINT FK_SagaEventLog_OrderSagaState FOREIGN KEY (CorrelationId)
        REFERENCES dbo.OrderSagaState (CorrelationId) ON DELETE CASCADE
);
GO

CREATE INDEX IX_SagaEventLog_CorrelationId ON dbo.SagaEventLog (CorrelationId);
GO
