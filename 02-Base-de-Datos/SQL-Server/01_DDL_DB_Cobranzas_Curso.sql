/* MINICURSO | 01 - ESTRUCTURA + CONFIGURACION DE CORTE | SQL Server 2019+
   Ejecute en SSMS con permisos de creacion de base de datos.
*/

USE master;
GO
IF DB_ID(N'DBCobranzas') IS NULL
    CREATE DATABASE DBCobranzas;
GO

USE DBCobranzas;
GO

IF OBJECT_ID(N'dbo.Responsables',N'U') IS NULL
CREATE TABLE dbo.Responsables (
    ResponsableID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Responsables PRIMARY KEY,
    NombreCompleto NVARCHAR(120) NOT NULL,
    CorreoElectronico NVARCHAR(150) NOT NULL,
    Area NVARCHAR(80) NOT NULL CONSTRAINT DF_Responsables_Area DEFAULT N'Cobranzas',
    Activo BIT NOT NULL CONSTRAINT DF_Responsables_Activo DEFAULT(1)
);
GO

IF OBJECT_ID(N'dbo.Clientes',N'U') IS NULL
CREATE TABLE dbo.Clientes (
    ClienteID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Clientes PRIMARY KEY,
    RUC CHAR(11) NOT NULL CONSTRAINT UQ_Clientes_RUC UNIQUE,
    RazonSocial NVARCHAR(150) NOT NULL,
    Sector NVARCHAR(80) NOT NULL,
    Ciudad NVARCHAR(80) NOT NULL,
    CorreoContacto NVARCHAR(150) NULL,
    ResponsableID INT NOT NULL,
    LimiteCredito DECIMAL(18,2) NOT NULL CONSTRAINT CK_Clientes_Limite CHECK (LimiteCredito >= 0),
    Activo BIT NOT NULL CONSTRAINT DF_Clientes_Activo DEFAULT(1),
    CONSTRAINT FK_Clientes_Responsables FOREIGN KEY (ResponsableID) REFERENCES dbo.Responsables(ResponsableID)
);
GO

IF OBJECT_ID(N'dbo.Facturas',N'U') IS NULL
CREATE TABLE dbo.Facturas (
    FacturaID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Facturas PRIMARY KEY,
    NumeroFactura VARCHAR(25) NOT NULL CONSTRAINT UQ_Facturas_Numero UNIQUE,
    ClienteID INT NOT NULL,
    FechaEmision DATE NOT NULL,
    FechaVencimiento DATE NOT NULL,
    ImporteTotal DECIMAL(18,2) NOT NULL,
    Moneda CHAR(3) NOT NULL CONSTRAINT DF_Facturas_Moneda DEFAULT 'PEN',
    EstadoDocumento VARCHAR(20) NOT NULL CONSTRAINT DF_Facturas_Estado DEFAULT 'Vigente',
    Observacion NVARCHAR(250) NULL,
    CONSTRAINT FK_Facturas_Clientes FOREIGN KEY (ClienteID) REFERENCES dbo.Clientes(ClienteID),
    CONSTRAINT CK_Facturas_Importe CHECK (ImporteTotal > 0),
    CONSTRAINT CK_Facturas_Fechas CHECK (FechaVencimiento >= FechaEmision),
    CONSTRAINT CK_Facturas_Moneda CHECK (Moneda='PEN'),
    CONSTRAINT CK_Facturas_Estado CHECK (EstadoDocumento IN ('Vigente','Anulada'))
);
GO

IF OBJECT_ID(N'dbo.Pagos',N'U') IS NULL
CREATE TABLE dbo.Pagos (
    PagoID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Pagos PRIMARY KEY,
    FacturaID INT NOT NULL,
    FechaPago DATE NOT NULL,
    ImportePago DECIMAL(18,2) NOT NULL,
    MedioPago NVARCHAR(50) NOT NULL,
    NumeroOperacion VARCHAR(40) NOT NULL CONSTRAINT UQ_Pagos_NumeroOperacion UNIQUE,
    CONSTRAINT FK_Pagos_Facturas FOREIGN KEY (FacturaID) REFERENCES dbo.Facturas(FacturaID),
    CONSTRAINT CK_Pagos_Importe CHECK (ImportePago > 0)
);
GO

IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Clientes') AND name=N'IX_Clientes_Responsable')
CREATE INDEX IX_Clientes_Responsable ON dbo.Clientes(ResponsableID);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Facturas') AND name=N'IX_Facturas_Cliente_Vencimiento')
CREATE INDEX IX_Facturas_Cliente_Vencimiento ON dbo.Facturas(ClienteID,FechaVencimiento) INCLUDE(FechaEmision,ImporteTotal,EstadoDocumento);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Pagos') AND name=N'IX_Pagos_Factura_Fecha')
CREATE INDEX IX_Pagos_Factura_Fecha ON dbo.Pagos(FacturaID,FechaPago) INCLUDE(ImportePago);
GO

/* Control simplificado: no admitir abonos superiores al total, a documentos anulados
   ni pagos fechados antes de la emision. */
CREATE OR ALTER TRIGGER dbo.TR_Pagos_Validar
ON dbo.Pagos AFTER INSERT, UPDATE AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Bloqueados BIGINT;
 SELECT @Bloqueados=COUNT_BIG(*)
 FROM dbo.Facturas AS f WITH (UPDLOCK,HOLDLOCK)
 INNER JOIN (SELECT FacturaID FROM inserted UNION SELECT FacturaID FROM deleted) AS a ON a.FacturaID=f.FacturaID;
 IF EXISTS (
   SELECT 1 FROM dbo.Facturas f
   JOIN (SELECT FacturaID FROM inserted UNION SELECT FacturaID FROM deleted) a ON a.FacturaID=f.FacturaID
   LEFT JOIN dbo.Pagos p ON p.FacturaID=f.FacturaID
   GROUP BY f.FacturaID,f.ImporteTotal,f.EstadoDocumento
   HAVING COALESCE(SUM(p.ImportePago),0)>f.ImporteTotal OR f.EstadoDocumento<>'Vigente'
 ) THROW 51001,'Pagos invalidos: total excedido o factura anulada.',1;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.Facturas f ON f.FacturaID=i.FacturaID WHERE i.FechaPago<f.FechaEmision)
   THROW 51002,'La fecha de pago precede a la emision.',1;
END;
GO
/* Tabla de un unico registro: define la fecha que usara la vista de cartera.
   No insertamos una fecha aqui: el script 03 la guardara al cargar el escenario.
   Si los datos ya estaban cargados, usar 06 para registrar el corte original.
*/
IF OBJECT_ID(N'dbo.ConfiguracionCartera', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ConfiguracionCartera
    (
        ConfiguracionID TINYINT NOT NULL CONSTRAINT PK_ConfiguracionCartera PRIMARY KEY,
        FechaCorte DATE NOT NULL,
        FechaActualizacion DATETIME2(0) NOT NULL
            CONSTRAINT DF_ConfiguracionCartera_FechaActualizacion DEFAULT SYSDATETIME(),
        CONSTRAINT CK_ConfiguracionCartera_UnicaFila CHECK (ConfiguracionID = 1)
    );
END;
GO
PRINT '01 OK - Tablas de negocio y ConfiguracionCartera preparadas.';
