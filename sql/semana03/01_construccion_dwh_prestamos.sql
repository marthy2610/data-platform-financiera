CREATE DATABASE DW_Prestamos;
GO
USE DW_Prestamos;
GO
CREATE SCHEMA stg;
GO
CREATE SCHEMA dw;
GO


SELECT name FROM sys.schemas WHERE name IN ('stg','dw');

USE DW_Prestamos;
GO
CREATE TABLE stg.loan (
    loan_id     VARCHAR(20),
    account_id  VARCHAR(20),
    [date]      VARCHAR(20),
    amount      VARCHAR(20),
    duration    VARCHAR(20),
    payments    VARCHAR(20),
    status      VARCHAR(20)
);

SELECT COUNT(*) FROM stg.loan_tmp;


USE DW_Prestamos;
GO
INSERT INTO stg.loan (loan_id, account_id, [date], amount, duration, payments, status)
SELECT CAST(loan_id AS VARCHAR(20)),
       CAST(account_id AS VARCHAR(20)),
       CAST([date] AS VARCHAR(20)),
       CAST(amount AS VARCHAR(20)),
       CAST(duration AS VARCHAR(20)),
       CAST(payments AS VARCHAR(20)),
       CAST(status AS VARCHAR(20))
FROM stg.loan_tmp;
GO
SELECT COUNT(*) AS filas FROM stg.loan;
SELECT TOP 5 * FROM stg.loan;

USE DW_Prestamos;
GO
TRUNCATE TABLE stg.loan;
GO
BULK INSERT stg.loan
FROM 'C:\datos\berka\loan.csv'
WITH (
    FORMAT = 'CSV',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ';',
    FIRSTROW = 2
);
GO
SELECT COUNT(*) AS filas FROM stg.loan;
SELECT TOP 5 * FROM stg.loan;

SELECT COUNT(*) AS filas,
       SUM(CAST(amount AS BIGINT)) AS total_amount,
       SUM(CAST(payments AS DECIMAL(12,2))) AS total_payments
FROM stg.loan;


USE DW_Prestamos;
GO
CREATE TABLE stg.account (
    account_id   VARCHAR(20),
    district_id  VARCHAR(20),
    frequency    VARCHAR(50),
    [date]       VARCHAR(20)
);
GO
BULK INSERT stg.account
FROM 'C:\datos\berka\account.csv'
WITH (
    FORMAT = 'CSV',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ';',
    FIRSTROW = 2
);
GO
SELECT COUNT(*) AS filas FROM stg.account;
SELECT TOP 3 * FROM stg.account;




USE DW_Prestamos;
GO
CREATE TABLE stg.client (
    client_id    VARCHAR(20),
    birth_number VARCHAR(20),
    district_id  VARCHAR(20)
);
CREATE TABLE stg.disp (
    disp_id     VARCHAR(20),
    client_id   VARCHAR(20),
    account_id  VARCHAR(20),
    [type]      VARCHAR(20)
);
GO
BULK INSERT stg.client FROM 'C:\datos\berka\client.csv'
WITH (FORMAT='CSV', FIELDQUOTE='"', FIELDTERMINATOR=';', FIRSTROW=2);
BULK INSERT stg.disp FROM 'C:\datos\berka\disp.csv'
WITH (FORMAT='CSV', FIELDQUOTE='"', FIELDTERMINATOR=';', FIRSTROW=2);
GO
SELECT 'client' AS tabla, COUNT(*) AS filas FROM stg.client
UNION ALL
SELECT 'disp', COUNT(*) FROM stg.disp;



USE DW_Prestamos;
GO
CREATE TABLE stg.district (
    A1  VARCHAR(20), A2  VARCHAR(100), A3  VARCHAR(100), A4  VARCHAR(20),
    A5  VARCHAR(20), A6  VARCHAR(20),  A7  VARCHAR(20),  A8  VARCHAR(20),
    A9  VARCHAR(20), A10 VARCHAR(20),  A11 VARCHAR(20),  A12 VARCHAR(20),
    A13 VARCHAR(20), A14 VARCHAR(20),  A15 VARCHAR(20),  A16 VARCHAR(20)
);
GO
BULK INSERT stg.district FROM 'C:\datos\berka\district.csv'
WITH (FORMAT='CSV', FIELDQUOTE='"', FIELDTERMINATOR=';', FIRSTROW=2);
GO
SELECT COUNT(*) AS filas FROM stg.district;
SELECT COUNT(*) AS filas_con_signo_pregunta
FROM stg.district
WHERE '?' IN (A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16);


SELECT *
FROM stg.district
WHERE '?' IN (A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16);


SELECT COUNT(*) AS prestamos_sin_cuenta
FROM stg.loan l
LEFT JOIN stg.account a ON a.account_id = l.account_id
WHERE a.account_id IS NULL;


SELECT
  (SELECT COUNT(*) FROM stg.account a
     LEFT JOIN stg.district d ON d.A1 = a.district_id
     WHERE d.A1 IS NULL) AS cuentas_sin_distrito,

  (SELECT COUNT(*) FROM stg.loan l
     LEFT JOIN stg.disp p ON p.account_id = l.account_id AND p.[type] = 'OWNER'
     WHERE p.disp_id IS NULL) AS prestamos_sin_titular,

  (SELECT COUNT(*) FROM stg.disp p
     LEFT JOIN stg.client c ON c.client_id = p.client_id
     WHERE c.client_id IS NULL) AS disp_sin_cliente;


USE DW_Prestamos;
GO
CREATE TABLE dw.DimLoanStatus (
    LoanStatusKey   INT IDENTITY(1,1) PRIMARY KEY,   -- clave subrogada
    LoanStatusCode  CHAR(1)      NOT NULL,           -- clave de negocio
    Descripcion     VARCHAR(60)  NOT NULL,
    ContratoVigente BIT          NOT NULL,
    EsProblema      BIT          NOT NULL
);
GO
INSERT INTO dw.DimLoanStatus (LoanStatusCode, Descripcion, ContratoVigente, EsProblema)
VALUES ('A', 'Terminado, pagado sin problemas', 0, 0),
       ('B', 'Terminado, préstamo no pagado',   0, 1),
       ('C', 'Vigente, al día',                 1, 0),
       ('D', 'Vigente, cliente en deuda',       1, 1);
GO
SELECT * FROM dw.DimLoanStatus;



USE DW_Prestamos;
GO
CREATE TABLE dw.DimDate (
    DateKey    INT      NOT NULL PRIMARY KEY,   -- formato AAAAMMDD
    Fecha      DATE     NOT NULL,
    Anio       SMALLINT NOT NULL,
    Trimestre  TINYINT  NOT NULL,
    Mes        TINYINT  NOT NULL,
    Dia        TINYINT  NOT NULL
);
GO
WITH fechas AS (
    SELECT CAST('1993-01-01' AS DATE) AS f
    UNION ALL
    SELECT DATEADD(DAY, 1, f) FROM fechas WHERE f < '1999-12-31'
)
INSERT INTO dw.DimDate (DateKey, Fecha, Anio, Trimestre, Mes, Dia)
SELECT CONVERT(INT, FORMAT(f, 'yyyyMMdd')),
       f, YEAR(f), DATEPART(QUARTER, f), MONTH(f), DAY(f)
FROM fechas
OPTION (MAXRECURSION 0);
GO
SELECT COUNT(*) AS filas, MIN(Fecha) AS primera, MAX(Fecha) AS ultima
FROM dw.DimDate;



USE DW_Prestamos;
GO
CREATE TABLE dw.DimDistrict (
    DistrictKey          INT IDENTITY(1,1) PRIMARY KEY,
    DistrictId           INT           NOT NULL,   -- clave de negocio (A1)
    NombreDistrito       VARCHAR(100)  NOT NULL,   -- A2
    Region               VARCHAR(100)  NOT NULL,   -- A3
    Habitantes           INT           NULL,       -- A4
    PctPoblacionUrbana   DECIMAL(5,1)  NULL,       -- A10
    SalarioPromedio      INT           NULL,       -- A11
    Desempleo1995        DECIMAL(5,2)  NULL,       -- A12
    Desempleo1996        DECIMAL(5,2)  NULL,       -- A13
    EmprendedoresPor1000 INT           NULL,       -- A14
    Delitos1995          INT           NULL,       -- A15
    Delitos1996          INT           NULL        -- A16
);
GO
INSERT INTO dw.DimDistrict
    (DistrictId, NombreDistrito, Region, Habitantes, PctPoblacionUrbana,
     SalarioPromedio, Desempleo1995, Desempleo1996,
     EmprendedoresPor1000, Delitos1995, Delitos1996)
SELECT
    CAST(A1 AS INT), A2, A3,
    TRY_CAST(NULLIF(A4,  '?') AS INT),
    TRY_CAST(NULLIF(A10, '?') AS DECIMAL(5,1)),
    TRY_CAST(NULLIF(A11, '?') AS INT),
    TRY_CAST(NULLIF(A12, '?') AS DECIMAL(5,2)),
    TRY_CAST(NULLIF(A13, '?') AS DECIMAL(5,2)),
    TRY_CAST(NULLIF(A14, '?') AS INT),
    TRY_CAST(NULLIF(A15, '?') AS INT),
    TRY_CAST(NULLIF(A16, '?') AS INT)
FROM stg.district;
GO
SELECT COUNT(*) AS filas FROM dw.DimDistrict;
SELECT DistrictId, NombreDistrito, Desempleo1995, Delitos1995, Desempleo1996
FROM dw.DimDistrict WHERE DistrictId = 69;




USE DW_Prestamos;
GO
CREATE TABLE dw.DimAccount (
    AccountKey          INT IDENTITY(1,1) PRIMARY KEY,
    AccountId           INT          NOT NULL,   -- clave de negocio
    FrecuenciaExtracto  VARCHAR(30)  NOT NULL,
    FechaApertura       DATE         NULL
);
GO
INSERT INTO dw.DimAccount (AccountId, FrecuenciaExtracto, FechaApertura)
SELECT
    CAST(account_id AS INT),
    CASE frequency
        WHEN 'POPLATEK MESICNE'   THEN 'Mensual'
        WHEN 'POPLATEK TYDNE'     THEN 'Semanal'
        WHEN 'POPLATEK PO OBRATU' THEN 'Tras cada transaccion'
        ELSE 'Desconocida'
    END,
    TRY_CONVERT(DATE, '19' + [date], 112)
FROM stg.account;
GO
SELECT COUNT(*) AS filas,
       SUM(CASE WHEN FechaApertura IS NULL THEN 1 ELSE 0 END) AS fechas_nulas,
       SUM(CASE WHEN FrecuenciaExtracto = 'Desconocida' THEN 1 ELSE 0 END) AS frecuencias_desconocidas
FROM dw.DimAccount;




USE DW_Prestamos;
GO
CREATE TABLE dw.DimClient (
    ClientKey        INT IDENTITY(1,1) PRIMARY KEY,
    ClientId         INT        NOT NULL,   -- clave de negocio
    Sexo             CHAR(1)    NOT NULL,
    FechaNacimiento  DATE       NULL
);
GO
INSERT INTO dw.DimClient (ClientId, Sexo, FechaNacimiento)
SELECT
    CAST(c.client_id AS INT),
    CASE WHEN m.mes_cod > 50 THEN 'F' ELSE 'M' END,
    TRY_CONVERT(DATE,
        '19' + LEFT(c.birth_number, 2)
             + RIGHT('0' + CAST(m.mes_cod - CASE WHEN m.mes_cod > 50 THEN 50 ELSE 0 END AS VARCHAR(2)), 2)
             + RIGHT(c.birth_number, 2),
        112)
FROM stg.client c
CROSS APPLY (SELECT CAST(SUBSTRING(c.birth_number, 3, 2) AS INT) AS mes_cod) m;
GO
SELECT COUNT(*) AS filas,
       SUM(CASE WHEN FechaNacimiento IS NULL THEN 1 ELSE 0 END) AS fechas_nulas
FROM dw.DimClient;
SELECT ClientId, Sexo, FechaNacimiento FROM dw.DimClient WHERE ClientId IN (1, 2);



USE DW_Prestamos;
GO
CREATE TABLE dw.FactLoan (
    LoanID         INT           NOT NULL PRIMARY KEY,   -- dimensión degenerada y grano
    LoanDateKey    INT           NOT NULL REFERENCES dw.DimDate(DateKey),
    AccountKey     INT           NOT NULL REFERENCES dw.DimAccount(AccountKey),
    ClientKey      INT           NOT NULL REFERENCES dw.DimClient(ClientKey),
    DistrictKey    INT           NOT NULL REFERENCES dw.DimDistrict(DistrictKey),
    LoanStatusKey  INT           NOT NULL REFERENCES dw.DimLoanStatus(LoanStatusKey),
    Amount         DECIMAL(12,2) NOT NULL,
    Payments       DECIMAL(12,2) NOT NULL,
    Duration       SMALLINT      NOT NULL
);
GO
INSERT INTO dw.FactLoan
    (LoanID, LoanDateKey, AccountKey, ClientKey, DistrictKey, LoanStatusKey,
     Amount, Payments, Duration)
SELECT
    CAST(l.loan_id AS INT),
    CONVERT(INT, '19' + l.[date]),
    a.AccountKey,
    c.ClientKey,
    d.DistrictKey,
    s.LoanStatusKey,
    CAST(l.amount AS DECIMAL(12,2)),
    CAST(l.payments AS DECIMAL(12,2)),
    CAST(l.duration AS SMALLINT)
FROM stg.loan l
JOIN dw.DimAccount a      ON a.AccountId = CAST(l.account_id AS INT)
JOIN stg.disp p           ON p.account_id = l.account_id AND p.[type] = 'OWNER'
JOIN dw.DimClient c       ON c.ClientId = CAST(p.client_id AS INT)
JOIN stg.client sc        ON sc.client_id = p.client_id
JOIN dw.DimDistrict d     ON d.DistrictId = CAST(sc.district_id AS INT)
JOIN dw.DimLoanStatus s   ON s.LoanStatusCode = l.status;
GO
SELECT COUNT(*) AS filas, SUM(Amount) AS total_amount FROM dw.FactLoan;



USE DW_Prestamos;
SELECT
    d.Region,
    COUNT(*) AS prestamos,
    SUM(CAST(s.EsProblema AS INT)) AS en_problema,
    CAST(100.0 * SUM(CAST(s.EsProblema AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS pct_problema,
    SUM(f.Amount) AS monto_total
FROM dw.FactLoan f
JOIN dw.DimDistrict d   ON d.DistrictKey = f.DistrictKey
JOIN dw.DimLoanStatus s ON s.LoanStatusKey = f.LoanStatusKey
GROUP BY d.Region
ORDER BY pct_problema DESC;



USE DW_Prestamos;
SELECT
    d.Region,
    COUNT(*) AS prestamos,
    SUM(CASE WHEN s.EsProblema = 1 THEN f.Amount ELSE 0 END) AS monto_en_problema,
    SUM(f.Amount) AS monto_total,
    CAST(100.0 * SUM(CASE WHEN s.EsProblema = 1 THEN f.Amount ELSE 0 END)
         / SUM(f.Amount) AS DECIMAL(5,2)) AS pct_monto_problema
FROM dw.FactLoan f
JOIN dw.DimDistrict d   ON d.DistrictKey = f.DistrictKey
JOIN dw.DimLoanStatus s ON s.LoanStatusKey = f.LoanStatusKey
GROUP BY d.Region
ORDER BY monto_en_problema DESC;