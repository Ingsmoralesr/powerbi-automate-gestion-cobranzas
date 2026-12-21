# Power BI + Power Automate | Gestión de Cobranzas

### De los datos a la acción: automatiza procesos desde Power BI

Bienvenido al repositorio oficial del **minicurso práctico de Power BI + Power Automate**, donde aprenderás a integrar ambas herramientas para desarrollar una solución de gestión de cobranzas.

A lo largo del curso construiremos un reporte interactivo en Power BI que permitirá identificar clientes con facturas vencidas y ejecutar solicitudes de cobranza mediante Power Automate, registrando las gestiones en SharePoint y enviando notificaciones por Outlook.

## 🎥 Curso completo en YouTube

Este minicurso estará disponible de forma **gratuita en mi canal de YouTube**, donde encontrarás las clases explicadas paso a paso.

**Canal:** [Segundo Morales — YouTube](https://www.youtube.com/@segundomorales)

Puedes suscribirte al canal para conocer las nuevas clases.

## 🎯 ¿Qué aprenderás?

- Preparar y conectar datos desde SQL Server o Excel.
- Realizar transformaciones básicas con Power Query.
- Construir un modelo estrella en Power BI.
- Crear medidas DAX para analizar la cartera de cobranzas.
- Diseñar un reporte interactivo con indicadores y filtros.
- Crear una lista de SharePoint para registrar solicitudes.
- Integrar Power BI con Power Automate.
- Validar clientes, deudas y destinatarios mediante expresiones.
- Enviar notificaciones automáticas utilizando Outlook.
- Registrar y actualizar el estado de las gestiones.

## 🏗️ Arquitectura de la solución

La solución integra cinco componentes principales:

**SQL Server o Excel → Power BI → Power Automate → SharePoint + Outlook**

Los participantes podrán utilizar cualquiera de las dos alternativas de origen de datos:

**Opción 1 — SQL Server**

Ejecutar los scripts incluidos para crear la base de datos `DBCobranzas`, generar los registros de prueba y consultar la vista `vw_FactCartera`.

**Opción 2 — Microsoft Excel**

Utilizar el archivo `DBCobranzas.xlsx`, que contiene las tablas de dimensiones y hechos preparadas para importarlas directamente en Power BI.

Ambas alternativas permiten continuar con el mismo caso práctico.

## 📁 Recursos del repositorio

| Carpeta | Contenido |
|---|---|
| [01-Introduccion](./01-Introduccion) | Presentación de introducción al minicurso en PDF. |
| [02-Base-de-Datos](./02-Base-de-Datos) | Scripts SQL Server y archivo Excel con datos de prueba. |
| [03-Power-BI](./03-Power-BI) | Fondo del reporte para construir el dashboard. |
| [04-Power-Automate](./04-Power-Automate) | Expresiones y códigos utilizados en el flujo de automatización. |

Los recursos están organizados para facilitar el seguimiento de las clases y la reproducción del proyecto.

## 📚 Contenido del minicurso

| Clase | Tema |
|---|---|
| 01 | Introducción a Power BI y Power Automate |
| 02 | Preparación y carga de datos con SQL Server o Excel |
| 03 | Modelo estrella y medidas DAX |
| 04 | Construcción del dashboard de cobranzas |
| 05 | Creación de la lista de SharePoint |
| 06 | Integración de Power BI con Power Automate |
| 07 | Automatización del registro de gestiones |
| 08 | Notificaciones automáticas mediante Outlook |
| 09 | Pruebas integrales y funcionamiento de la solución |

*La publicación de las clases se realizará progresivamente en YouTube.*

## ⚙️ Requisitos

Para seguir el minicurso necesitarás:

- Power BI Desktop.
- SQL Server y SQL Server Management Studio (opcionales si utilizas Excel).
- Microsoft Excel o un archivo de datos compatible.
- Acceso a Power Automate.
- Acceso a SharePoint Online.
- Una cuenta de Outlook compatible con el conector utilizado.
- Los permisos y licencias necesarios para utilizar los servicios de Microsoft 365.

## 🚀 ¿Cómo comenzar?

1. Descarga los recursos del repositorio utilizando **Code → Download ZIP**, o accede a los archivos individualmente.
2. Visualiza la clase de introducción en YouTube.
3. Elige si trabajarás con SQL Server o Excel.
4. Importa los datos a Power BI y construye el modelo.
5. Desarrolla el dashboard siguiendo las clases.
6. Crea la lista de SharePoint y configura el flujo en Power Automate.
7. Realiza las pruebas de integración.

## 📌 Consideraciones importantes

**Datos de prueba:** toda la información utilizada en este proyecto es ficticia y tiene fines exclusivamente educativos.

**Fecha de corte:** los scripts SQL permiten configurar una fecha de corte. Para reproducir el escenario del curso se utiliza como referencia el `31/12/2026`.

**Correos electrónicos:** antes de ejecutar los flujos, reemplaza los destinatarios ficticios por direcciones propias o autorizadas. Este procedimiento se explica durante el minicurso.

**Licenciamiento:** algunas funciones pueden requerir licencias, permisos o configuraciones adicionales según el entorno de Microsoft 365 de cada participante.

## 👨‍🏫 Instructor

**Ing. Segundo Morales Rubio**

Microsoft MVP Data Platform | Instructor y Consultor en Datos, Inteligencia Artificial y Automatización.

Comparto contenido educativo sobre SQL Server, Power BI, Power Platform y otras tecnologías del ecosistema Microsoft.

- **YouTube:** https://www.youtube.com/@segundomorales
- **LinkedIn:** https://www.linkedin.com/in/segundomoralesr/

## ⭐ Apoya este proyecto

Si este minicurso te resulta útil, puedes:

- Darle una estrella ⭐ a este repositorio.
- Suscribirte a mi canal de YouTube.
- Compartir los recursos con otras personas interesadas en Power BI y Power Automate.

Tu apoyo me motiva a seguir creando y compartiendo contenido educativo gratuito.

---

**Desarrollado por Ing. Segundo Morales Rubio**

*Transformando conocimiento en valor empresarial con tecnología.*
