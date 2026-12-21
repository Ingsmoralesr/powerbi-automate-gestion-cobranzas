/* MINICURSO | 05 - VALIDACIONES DE LA VISTA
   No modifica datos. Ejecutar despues del archivo 04.
   Criterio esperado al usar el dataset de prueba original:
   1100 facturas: 100 pagadas, 200 no vencidas y 800 vencidas.
   De las 800 vencidas: 250/200/150/200 por tramo = 75% hasta 90 dias.
   La distribucion es por CANTIDAD de facturas, no por importe.
*/
USE DBCobranzas;
GO
SET NOCOUNT ON;

IF NOT EXISTS (SELECT 1 FROM dbo.ConfiguracionCartera WHERE ConfiguracionID = 1)
    THROW 53001, 'Falta ConfiguracionCartera: ejecute 03 o 06.', 1;
IF OBJECT_ID(N'dbo.vw_FactCartera', N'V') IS NULL
    THROW 53002, 'Falta la vista: ejecute primero 04.', 1;

-- 1. Fecha unica usada en SQL y que debe coincidir con el escenario del curso.
SELECT FechaCorte, FechaActualizacion
FROM dbo.ConfiguracionCartera
WHERE ConfiguracionID = 1;

-- 2. Conteos de origen y vista (se espera una fila por factura).
SELECT 'Responsables' AS Objeto, COUNT(*) AS Cantidad FROM dbo.Responsables
UNION ALL SELECT 'Clientes', COUNT(*) FROM dbo.Clientes
UNION ALL SELECT 'Facturas', COUNT(*) FROM dbo.Facturas
UNION ALL SELECT 'Pagos', COUNT(*) FROM dbo.Pagos
UNION ALL SELECT 'FactCartera (vista)', COUNT(*) FROM dbo.vw_FactCartera;

SELECT FacturaID, COUNT(*) AS Repeticiones
FROM dbo.vw_FactCartera
GROUP BY FacturaID
HAVING COUNT(*) > 1;
-- El resultado anterior debe estar VACIO.

-- 3. Indicadores principales.
SELECT COUNT(*) AS TotalFacturas,
       SUM(CASE WHEN EstadoCartera = 'Pagada' THEN 1 ELSE 0 END) AS Pagadas,
       SUM(CASE WHEN EstadoCartera = 'No vencida' THEN 1 ELSE 0 END) AS NoVencidas,
       SUM(CASE WHEN EstadoCartera = 'Vencida' THEN 1 ELSE 0 END) AS Vencidas,
       SUM(SaldoPendiente) AS SaldoPendienteTotal,
       SUM(SaldoVencido) AS DeudaVencida
FROM dbo.vw_FactCartera;

-- 4. Distribucion por las columnas que consumira Power BI.
SELECT TramoAntiguedad, Prioridad,
       COUNT(*) AS CantidadFacturas,
       SUM(SaldoVencido) AS ImporteDeudaVencida
FROM dbo.vw_FactCartera
GROUP BY TramoAntiguedad, Prioridad
ORDER BY CASE TramoAntiguedad
    WHEN '01-30 dias' THEN 1
    WHEN '31-60 dias' THEN 2
    WHEN '61-90 dias' THEN 3
    WHEN 'Mas de 90 dias' THEN 4
    ELSE 5 END;

-- 5. Validacion explicita del porcentaje de facturas vencidas.
SELECT COUNT(*) AS TotalVencidas,
       SUM(CASE WHEN DiasAtraso BETWEEN 1 AND 90 THEN 1 ELSE 0 END) AS Hasta90Dias,
       SUM(CASE WHEN DiasAtraso > 90 THEN 1 ELSE 0 END) AS Mas90Dias,
       CAST(100.0 * SUM(CASE WHEN DiasAtraso BETWEEN 1 AND 90 THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(5,2)) AS PorcentajeHasta90,
       CAST(100.0 * SUM(CASE WHEN DiasAtraso > 90 THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(5,2)) AS PorcentajeMas90
FROM dbo.vw_FactCartera
WHERE EstadoCartera = 'Vencida';

-- 6. Inconsistencias de clasificacion: debe devolver CERO registros.
SELECT FacturaID, EstadoCartera, DiasAtraso, Prioridad, TramoAntiguedad
FROM dbo.vw_FactCartera
WHERE (EstadoCartera <> 'Vencida' AND
       (DiasAtraso <> 0 OR Prioridad <> 'Sin atraso' OR TramoAntiguedad <> 'No vencida'))
   OR (EstadoCartera = 'Vencida' AND
       NOT ((DiasAtraso BETWEEN 1 AND 30 AND Prioridad = 'Baja' AND TramoAntiguedad = '01-30 dias')
         OR (DiasAtraso BETWEEN 31 AND 60 AND Prioridad = 'Media' AND TramoAntiguedad = '31-60 dias')
         OR (DiasAtraso BETWEEN 61 AND 90 AND Prioridad = 'Alta' AND TramoAntiguedad = '61-90 dias')
         OR (DiasAtraso > 90 AND Prioridad = 'Critica' AND TramoAntiguedad = 'Mas de 90 dias')));

-- 7. Muestra de facturas para revisar los nuevos campos.
SELECT TOP (20) FacturaID, NumeroFactura, FechaVencimiento, SaldoPendiente,
       DiasAtraso, EstadoCartera, Prioridad, TramoAntiguedad
FROM dbo.vw_FactCartera
ORDER BY DiasAtraso DESC, FacturaID;
GO
