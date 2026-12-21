/* MINICURSO | 02 - 5 RESPONSABLES Y 100 CLIENTES
   Direcciones @cobranzas.example son ficticias.
   Para Outlook, sustituirlas por cuentas autorizadas de prueba.
*/
USE DBCobranzas;
GO

SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRAN;
 IF EXISTS(SELECT 1 FROM dbo.Responsables) OR EXISTS(SELECT 1 FROM dbo.Clientes)
    THROW 51010,'La base demo ya contiene clientes o responsables.',1;
 INSERT dbo.Responsables(NombreCompleto,CorreoElectronico,Area)
 VALUES (N'Ana Torres',N'ana.torres@cobranzas.example',N'Cobranzas'),
        (N'Luis Ramirez',N'luis.ramirez@cobranzas.example',N'Cobranzas'),
        (N'Maria Salazar',N'maria.salazar@cobranzas.example',N'Cobranzas'),
        (N'Carlos Paredes',N'carlos.paredes@cobranzas.example',N'Cobranzas'),
        (N'Sofia Mendoza',N'sofia.mendoza@cobranzas.example',N'Cobranzas');
 ;WITH N AS (
   SELECT a.n*10+b.n+1 AS n
   FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) a(n)
   CROSS JOIN (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) b(n)
 )
 INSERT dbo.Clientes(RUC,RazonSocial,Sector,Ciudad,CorreoContacto,ResponsableID,LimiteCredito,Activo)
 SELECT '20'+RIGHT('000000000'+CONVERT(VARCHAR(9),1000000+n),9),
        CONCAT(CHOOSE((n-1)%6+1,N'Comercial',N'Distribuidora',N'Industrias',N'Servicios',N'Inversiones',N'Corporacion'),N' ',
           CHOOSE((n-1)%10+1,N'Andina',N'Norte',N'Pacifico',N'Sol',N'Libertad',N'Central',N'Peru',N'Costa',N'Valle',N'Integral'),
           N' ',RIGHT('000'+CONVERT(VARCHAR(3),n),3),N' SAC'),
        CHOOSE((n-1)%5+1,N'Comercio',N'Industria',N'Servicios',N'Transporte',N'Tecnologia'),
        CHOOSE((n-1)%6+1,N'Lima',N'Trujillo',N'Arequipa',N'Chiclayo',N'Piura',N'Cusco'),
        CONCAT('contacto',RIGHT('000'+CONVERT(VARCHAR(3),n),3),'@cliente.example'),
        (n-1)%5+1,
        CAST(30000 + (n*7919)%120000 AS DECIMAL(18,2)),1
 FROM N;
 IF (SELECT COUNT(*) FROM dbo.Clientes)<>100 THROW 51011,'No se generaron 100 clientes.',1;
 COMMIT;
 PRINT '02 OK - 5 responsables y 100 clientes.';
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;
GO
