/* MINICURSO | 03 - CARGA DE FACTURAS Y PAGOS (SQL Server 2019+)

   OBJETIVO DEL CONJUNTO DE PRUEBA
   - 1,100 facturas y 590 pagos.
   - 800 facturas con saldo vencido: 600 de 1-90 dias y 200 de mas de 90
     (75 % / 25 % por CANTIDAD de facturas vencidas con saldo).
   - 100 facturas historicas totalmente pagadas y 200 no vencidas.

   FECHA DE CORTE
   - La UNICA fecha que debes cambiar en este archivo es @FechaCorte.
   - El mismo corte se registra en dbo.ConfiguracionCartera y lo usa la vista.
   - Todos los vencimientos se calculan relativamente a @FechaCorte.
   - Las fechas de emision y los pagos tambien respetan la fecha elegida.
   - Si cambias el corte, genera los datos en una base nueva/vacia y
     consulta la vista en el archivo 04 y en Power BI (sin volver a escribirla).
   - El desplazamiento mantiene la distribucion de 800 facturas vencidas,
     NO actualiza automaticamente facturas cargadas con anterioridad.

   ORDEN DE EJECUCION: 01 -> 02 -> 03 -> 04.
   Este archivo NO elimina registros; falla si Facturas/Pagos no estan vacias.
*/

USE DBCobranzas;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @FechaCorte DATE = '20261231'; -- UNICO PARAMETRO DEL GENERADOR (formato YYYYMMDD)
BEGIN TRY
  BEGIN TRANSACTION;
  IF (SELECT COUNT(*) FROM dbo.Clientes) <> 100
    THROW 52001, 'Ejecute primero 02: deben existir 100 clientes.', 1;
  IF OBJECT_ID(N'dbo.ConfiguracionCartera', N'U') IS NULL
    THROW 52000, 'Primero ejecute 01 para crear ConfiguracionCartera.', 1;
  IF EXISTS(SELECT 1 FROM dbo.Facturas) OR EXISTS(SELECT 1 FROM dbo.Pagos)
    THROW 52002, 'Facturas/Pagos ya contienen filas. Use una base de curso vacia.', 1;

  /* 1) Construimos 1,100 numeros consecutivos sin usar una tabla auxiliar.
     Cada rango tiene una distribucion de antiguedad conocida al @FechaCorte.
     Se usa modulo (%) para variar dias dentro del intervalo.

     n=1..250    -> vencimientos de  1 a 30 dias antes del corte.
     n=251..450  -> vencimientos de 31 a 60 dias antes del corte.
     n=451..600  -> vencimientos de 61 a 90 dias antes del corte.
     n=601..720  -> vencimientos de 91 a 120 dias antes del corte.
     n=721..800  -> vencimientos de 121 a 160 dias antes del corte.
     n=801..900  -> documentos antiguos, pero totalmente PAGADOS.
     n=901..1000 -> vencimientos de 1 a 31 dias DESPUES del corte.
     n=1001..1100-> vencimientos de 32 a 59 dias DESPUES del corte.

     IMPORTANTE: se resta/suma a @FechaCorte directamente. No hay fechas
     calendario fijas ocultas en el generador. Solo cambia @FechaCorte.
  */

  ;WITH Digitos AS (
      SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS v(n)
  ), Numeros AS (
      SELECT TOP (1100)
        ROW_NUMBER() OVER (ORDER BY a.n, b.n, c.n, d.n) AS n
      FROM Digitos a
      CROSS JOIN Digitos b
      CROSS JOIN Digitos c
      CROSS JOIN Digitos d
  ), FechasRelativas AS (
      SELECT n,
          CASE
              WHEN n BETWEEN   1 AND 250 THEN DATEADD(DAY, -(1  + (n*7)%30), @FechaCorte)
              WHEN n BETWEEN 251 AND 450 THEN DATEADD(DAY, -(31 + (n*7)%30), @FechaCorte)
              WHEN n BETWEEN 451 AND 600 THEN DATEADD(DAY, -(61 + (n*7)%30), @FechaCorte)
              WHEN n BETWEEN 601 AND 720 THEN DATEADD(DAY, -(91 + (n*7)%30), @FechaCorte)
              WHEN n BETWEEN 721 AND 800 THEN DATEADD(DAY, -(121 + (n*7)%40), @FechaCorte)
              WHEN n BETWEEN 801 AND 900 THEN DATEADD(DAY, -(150 + (n*11)%180), @FechaCorte)
              WHEN n BETWEEN 901 AND 1000 THEN DATEADD(DAY, 1 + (n*9)%31, @FechaCorte)
              ELSE DATEADD(DAY, 32 + (n*9)%28, @FechaCorte)
          END AS FechaReferencia
      FROM Numeros
  ), FechasFacturas AS (
      SELECT n,
          CASE
              -- Históricas: el valor de referencia es la fecha de EMISIÓN.
              WHEN n BETWEEN 801 AND 900 THEN FechaReferencia
              -- Futuras: se emiten ANTES del corte, aunque venzan despues.
              WHEN n BETWEEN 901 AND 1100 THEN DATEADD(DAY, -(5 + (n*13)%55), @FechaCorte)
              -- Vencidas: entre 5 y 25 dias de credito desde la emision.
              ELSE DATEADD(DAY, -(5 + (n*3)%21), FechaReferencia)
          END AS FechaEmision,
          CASE
              WHEN n BETWEEN 801 AND 900 THEN DATEADD(DAY, 12+(n%19), FechaReferencia)
              ELSE FechaReferencia
          END AS FechaVencimiento
      FROM FechasRelativas
  )

  INSERT dbo.Facturas
    (NumeroFactura,ClienteID,FechaEmision,FechaVencimiento,ImporteTotal,Moneda,EstadoDocumento,Observacion)
  SELECT
    CONCAT('F001-',RIGHT(CONCAT('00000000',CONVERT(VARCHAR(8),n)),8)),
    1+((n*37)%100),
    FechaEmision,
    FechaVencimiento,
    CAST(1500+(n*173)%24000 + ((n*29)%100)/100.0 AS DECIMAL(18,2)),
    'PEN','Vigente',
    CASE
      WHEN n<=250 THEN N'Cartera vencida: 01-30 días'
      WHEN n<=450 THEN N'Cartera vencida: 31-60 días'
      WHEN n<=600 THEN N'Cartera vencida: 61-90 días'
      WHEN n<=720 THEN N'Cartera vencida: 91-120 días'
      WHEN n<=800 THEN N'Cartera vencida: más de 120 días'
      WHEN n<=900 THEN N'Historica liquidada'
      ELSE N'Vencimiento futuro al corte'
    END
  FROM FechasFacturas;

  /* 2) Generamos los pagos sin que excedan el valor de cada factura.
      Se calcula la fecha de pago a partir de la emision (nunca antes).

      Abonos:
      - 800 vencidas conservan saldo: 200 con 45% abonado, 200 con 20%, 400 sin abono.
      - 100 historicas se liquidan totalmente: 50 en 1 pago y 50 en 2 pagos.
      - 200 futuras: 40 tienen anticipo del 15%, 160 no tienen pago.
     Total de MOVIMIENTOS en dbo.Pagos: 200+200+150+40 = 590.
     Todos los pagos quedan fechados entre emision y fecha de corte.
  */

  ;WITH F AS (
    SELECT f.FacturaID,
           CONVERT(INT, RIGHT(f.NumeroFactura,8)) AS n,
           f.FechaEmision,
           f.ImporteTotal
    FROM dbo.Facturas AS f
  ), Movimientos AS (
    -- Una parte de las vencidas esta abonada, pero NINGUNA queda liquidada.
    SELECT FacturaID, 1 AS Cuota,
           DATEADD(DAY,3,FechaEmision) AS FechaPago,
           CAST(ROUND(ImporteTotal * CASE WHEN n%4=0 THEN 0.45 ELSE 0.20 END,2) AS DECIMAL(18,2)) AS ImportePago
    FROM F WHERE n BETWEEN 1 AND 800 AND n%4 IN (0,1)
    UNION ALL

    -- Historicas pagadas: mitad de facturas con una cuota completa.
    SELECT FacturaID,1,DATEADD(DAY,3,FechaEmision),ImporteTotal
    FROM F WHERE n BETWEEN 801 AND 900 AND n%2=1
    UNION ALL

    -- Historicas pagadas: mitad con dos cuotas 40/60.
    SELECT FacturaID,1,DATEADD(DAY,3,FechaEmision),
           CAST(ROUND(ImporteTotal*0.40,2) AS DECIMAL(18,2))
    FROM F WHERE n BETWEEN 801 AND 900 AND n%2=0
    UNION ALL

    SELECT FacturaID,2,DATEADD(DAY,8,FechaEmision),
           ImporteTotal-CAST(ROUND(ImporteTotal*0.40,2) AS DECIMAL(18,2))
    FROM F WHERE n BETWEEN 801 AND 900 AND n%2=0
    UNION ALL

    -- Anticipos para futuras: 40 facturas con 15% abonado antes del corte.
    SELECT FacturaID,1,
           CASE WHEN DATEADD(DAY,2,FechaEmision) > @FechaCorte THEN @FechaCorte
                ELSE DATEADD(DAY,2,FechaEmision) END,
           CAST(ROUND(ImporteTotal*0.15,2) AS DECIMAL(18,2))
    FROM F WHERE n BETWEEN 901 AND 1100 AND n%5=0
  )

  INSERT dbo.Pagos(FacturaID,FechaPago,ImportePago,MedioPago,NumeroOperacion)
  SELECT FacturaID,FechaPago,ImportePago,
         CASE WHEN FacturaID%3=0 THEN N'Deposito' ELSE N'Transferencia' END,
         CONCAT('OP-',RIGHT(CONCAT('00000000',CONVERT(VARCHAR(8),FacturaID)),8),'-',Cuota)
  FROM Movimientos;

  IF (SELECT COUNT(*) FROM dbo.Facturas)<>1100
    THROW 52003,'No se generaron 1100 facturas.',1;
  IF (SELECT COUNT(*) FROM dbo.Pagos)<>590
    THROW 52004,'No se generaron 590 movimientos de pago.',1;
  IF EXISTS(
     SELECT 1 FROM dbo.Facturas AS f LEFT JOIN dbo.Pagos AS p ON f.FacturaID=p.FacturaID
     GROUP BY f.FacturaID,f.ImporteTotal
     HAVING COALESCE(SUM(p.ImportePago),0)>f.ImporteTotal
  ) THROW 52005,'Se detectaron pagos superiores al importe de factura.',1;
  IF EXISTS(
    SELECT 1 FROM dbo.Facturas f JOIN dbo.Pagos p ON p.FacturaID=f.FacturaID
    WHERE p.FechaPago<f.FechaEmision OR p.FechaPago>@FechaCorte
  ) THROW 52006,'Se detectaron pagos fuera de rango.',1;
  IF EXISTS(SELECT 1 FROM dbo.Facturas WHERE FechaVencimiento<FechaEmision)
    THROW 52007,'Se detectaron vencimientos anteriores a la emision.',1;

  -- 3) Verificamos dentro de la transaccion el 75/25 real sobre saldos vencidos:
  DECLARE @Vencidas INT, @Hasta90 INT, @Mas90 INT;
  ;WITH Saldos AS (
      SELECT f.FacturaID,f.FechaVencimiento,
        f.ImporteTotal-COALESCE(SUM(CASE WHEN p.FechaPago<=@FechaCorte THEN p.ImportePago ELSE 0 END),0) AS Saldo
      FROM dbo.Facturas f LEFT JOIN dbo.Pagos p ON p.FacturaID=f.FacturaID
      GROUP BY f.FacturaID,f.FechaVencimiento,f.ImporteTotal
  )
  SELECT @Vencidas=SUM(CASE WHEN Saldo>0 AND FechaVencimiento<@FechaCorte THEN 1 ELSE 0 END),
         @Hasta90=SUM(CASE WHEN Saldo>0 AND FechaVencimiento<@FechaCorte AND DATEDIFF(DAY,FechaVencimiento,@FechaCorte) BETWEEN 1 AND 90 THEN 1 ELSE 0 END),
         @Mas90=SUM(CASE WHEN Saldo>0 AND FechaVencimiento<@FechaCorte AND DATEDIFF(DAY,FechaVencimiento,@FechaCorte)>90 THEN 1 ELSE 0 END)
  FROM Saldos;
  IF @Vencidas<>800 OR @Hasta90<>600 OR @Mas90<>200
    THROW 52008,'La distribucion 75/25 no coincide con el objetivo (600/200).',1;
  /* Guardamos el mismo corte de la generacion, dentro de la transaccion.
     La vista lo leera de aqui, evitando cambiar fechas en varios lugares.
     Solo se mantiene una fila de configuracion (ConfiguracionID=1).
  */
  UPDATE dbo.ConfiguracionCartera
  SET FechaCorte = @FechaCorte, FechaActualizacion = SYSDATETIME()
  WHERE ConfiguracionID = 1;
  IF @@ROWCOUNT = 0
    INSERT INTO dbo.ConfiguracionCartera (ConfiguracionID, FechaCorte)
    VALUES (1, @FechaCorte);

  COMMIT TRANSACTION;
  PRINT '03 OK: 1100 facturas, 590 pagos, 800 vencidas con saldo (600 hasta 90 dias; 200 mas de 90).';
END TRY
BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
  THROW;
END CATCH;
GO
