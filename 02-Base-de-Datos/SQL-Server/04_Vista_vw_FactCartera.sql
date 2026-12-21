/* MINICURSO | 04 - ACTUALIZAR VISTA dbo.vw_FactCartera
   Ejecutar en SQL Server despues de crear las tablas y cargar los datos.
   CREATE OR ALTER actualiza la vista sin borrar facturas ni pagos.

   REGLAS PARA FACTURAS CON SALDO PENDIENTE:
   01-30 dias  -> Prioridad Baja
   31-60 dias  -> Prioridad Media
   61-90 dias  -> Prioridad Alta
   Mas de 90   -> Prioridad Critica
   Facturas pagadas o no vencidas -> Sin atraso / No vencida

   La fecha de corte se lee de ConfiguracionCartera.
   Solo se incluyen documentos vigentes y emitidos hasta esa fecha.
*/
USE DBCobranzas;
GO

CREATE OR ALTER VIEW dbo.vw_FactCartera
AS
WITH Corte AS
(
    SELECT FechaCorte
    FROM dbo.ConfiguracionCartera
    WHERE ConfiguracionID = 1
),
-- Se suman abonos por factura hasta el corte; evita duplicar facturas.
PagosAlCorte AS
(
    SELECT p.FacturaID,
           CAST(SUM(p.ImportePago) AS DECIMAL(18,2)) AS TotalPagado
    FROM dbo.Pagos AS p
    CROSS JOIN Corte AS c
    WHERE p.FechaPago <= c.FechaCorte
    GROUP BY p.FacturaID
),
-- Una fila por factura, con claves para el modelo estrella.
CarteraBase AS
(
    SELECT f.FacturaID,
           f.NumeroFactura,
           f.ClienteID,
           cl.ResponsableID,
           f.FechaEmision,
           f.FechaVencimiento,
           c.FechaCorte,
           f.Moneda,
           f.ImporteTotal,
           CAST(ISNULL(p.TotalPagado, 0) AS DECIMAL(18,2)) AS TotalPagado,
           CAST(f.ImporteTotal - ISNULL(p.TotalPagado, 0) AS DECIMAL(18,2)) AS SaldoPendiente
    FROM dbo.Facturas AS f
    INNER JOIN dbo.Clientes AS cl ON cl.ClienteID = f.ClienteID
    CROSS JOIN Corte AS c
    LEFT JOIN PagosAlCorte AS p ON p.FacturaID = f.FacturaID
    WHERE f.EstadoDocumento = 'Vigente'
      AND f.FechaEmision <= c.FechaCorte
),
-- Clasificacion comun para evitar diferencias entre estado, tramo y prioridad.
CarteraClasificada AS
(
    SELECT b.*,
           CASE WHEN b.SaldoPendiente > 0 AND b.FechaVencimiento < b.FechaCorte
                THEN DATEDIFF(DAY, b.FechaVencimiento, b.FechaCorte)
                ELSE 0 END AS DiasAtraso,
           CASE WHEN b.SaldoPendiente <= 0 THEN 'Pagada'
                WHEN b.FechaVencimiento < b.FechaCorte THEN 'Vencida'
                ELSE 'No vencida' END AS EstadoCartera
    FROM CarteraBase AS b
)
SELECT
    FacturaID,
    NumeroFactura,
    ClienteID,
    ResponsableID,
    FechaEmision,
    FechaVencimiento,
    FechaCorte,
    Moneda,
    ImporteTotal,
    TotalPagado,
    SaldoPendiente,
    CAST(CASE WHEN EstadoCartera = 'Vencida' THEN SaldoPendiente ELSE 0 END
        AS DECIMAL(18,2)) AS SaldoVencido,
    DiasAtraso,
    EstadoCartera,
    CASE WHEN DiasAtraso BETWEEN 1 AND 30 THEN 'Baja'
         WHEN DiasAtraso BETWEEN 31 AND 60 THEN 'Media'
         WHEN DiasAtraso BETWEEN 61 AND 90 THEN 'Alta'
         WHEN DiasAtraso > 90 THEN 'Critica'
         ELSE 'Sin atraso' END AS Prioridad,
    CASE WHEN DiasAtraso BETWEEN 1 AND 30 THEN '01-30 días'
         WHEN DiasAtraso BETWEEN 31 AND 60 THEN '31-60 días'
         WHEN DiasAtraso BETWEEN 61 AND 90 THEN '61-90 días'
         WHEN DiasAtraso > 90 THEN 'Más de 90 días'
         ELSE 'No vencida' END AS TramoAntiguedad
FROM CarteraClasificada;
GO

PRINT '04 OK - Vista actualizada con EstadoCartera, Prioridad y TramoAntiguedad.';
GO
