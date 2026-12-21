# Expresiones de Power Automate — Gestión de cobranzas

Recursos del minicurso **Power BI + Power Automate: Gestión de cobranzas**.

Este documento reúne las expresiones utilizadas para recibir la selección de Power BI, validar la deuda, registrar la gestión en SharePoint y enviar una notificación mediante Outlook.

> **Antes de comenzar:** los nombres de acciones y campos deben coincidir exactamente con los utilizados en tu flujo. Las expresiones se copian en la pestaña **Expresión** de Power Automate, sin incluir los delimitadores de Markdown (` ``` `). Los correos de prueba deben sustituirse por direcciones propias o autorizadas.

## 1. Validar los datos recibidos desde Power BI

**Acción:** Condición — comprobar cantidad de clientes recibidos.

**Expresión (lado izquierdo):**

```text
length(coalesce(outputs('CMP_DatosPowerBI'), json('[]')))
```

**Operador recomendado:** `es igual a`  
**Valor:** `1`

La acción `CMP_DatosPowerBI` contiene los registros enviados desde el visual de Power Automate. `coalesce()` usa una lista vacía cuando el valor es nulo y `length()` cuenta los elementos.

- **Si es falso:** utilizar **Finalizar** para detener el flujo, porque no hay exactamente un cliente.
- **Si es verdadero:** continuar con la siguiente acción.


### 1.1. Obtener el cliente seleccionado

**Acción:** Redactar (**Compose**)  
**Nombre de la acción:** `CMP_ClienteSeleccionado`

```text
first(outputs('CMP_DatosPowerBI'))
```

Obtiene el primer (y único, según la condición anterior) registro recibido desde Power BI.

## 2. Validar la deuda y el destinatario

**Acción:** Condición — validar deuda y destinatario.

```text
and(
    greater(
        float(coalesce(outputs('CMP_ClienteSeleccionado')?['Deuda Vencida'], 0)),
        0
    ),
    not(
        empty(outputs('CMP_ClienteSeleccionado')?['CorreoElectronico'])
    )
)
```

**Operador:** `es igual a`  
**Valor:** `true`

Esta expresión verifica **ambas condiciones**:

1. La **Deuda Vencida** del cliente es mayor que cero.
2. El campo **CorreoElectronico** no está vacío.

- **Si es falso:** utilizar **Finalizar** para detener la gestión.
- **Si es verdadero:** continuar con la creación del elemento en SharePoint.

> La expresión comprueba que exista un correo, pero **no valida su formato ni garantiza que el buzón exista**. Asimismo, `float()` requiere que la deuda llegue como valor numérico válido o convertible.

## 3. Crear el elemento en SharePoint

**Acción:** SharePoint — **Crear elemento**.  
**Lista del curso:** `GestionesCobranza`.

Copia en cada columna la expresión correspondiente.

### Título

```text
concat('COB-', string(outputs('CMP_ClienteSeleccionado')?['ClienteID']), '-', formatDateTime(utcNow(), 'yyyyMMddHHmmss'))
```

Genera un identificador descriptivo como `COB-15-20261221123045`. No sustituye al **ID único** que asigna SharePoint.

### ClienteID

```text
outputs('CMP_ClienteSeleccionado')?['ClienteID']
```

### RazonSocial

```text
outputs('CMP_ClienteSeleccionado')?['RazonSocial']
```

### Responsable

```text
outputs('CMP_ClienteSeleccionado')?['NombreCompleto']
```

### CorreoResponsable

```text
outputs('CMP_ClienteSeleccionado')?['CorreoElectronico']
```

### DeudaVencida

```text
outputs('CMP_ClienteSeleccionado')?['Deuda Vencida']
```

### FacturasVencidas

```text
outputs('CMP_ClienteSeleccionado')?['Facturas Vencidas']
```

### DiasAtraso

```text
outputs('CMP_ClienteSeleccionado')?['Dias Maximos Atraso']
```

### EstadoGestion

Valor fijo: `Pendiente`.

### EstadoNotificacion

Valor fijo inicial: `Pendiente`.

### Prioridad Value

```text
if(
    greater(
        int(outputs('CMP_ClienteSeleccionado')?['Dias Maximos Atraso']),
        60
    ),
    'Crítica',
    if(
        greater(
            int(outputs('CMP_ClienteSeleccionado')?['Dias Maximos Atraso']),
            30
        ),
        'Alta',
        'Normal'
    )
)
```

Reglas de **prioridad de la solicitud en SharePoint**:

| Días máximos de atraso | Prioridad |
|---|---|
| 0–30 | Normal |
| 31–60 | Alta |
| Más de 60 | Crítica |

> Esta clasificación de **gestiones** puede diferir de las categorías Baja/Media/Alta/Crítica de `vw_FactCartera`, que sirven para analizar las facturas. Si deseas un criterio unificado, actualiza las reglas y las opciones de la columna de SharePoint de manera coordinada.

### FechaSolicitud

```text
convertTimeZone(
    utcNow(),
    'UTC',
    'SA Pacific Standard Time',
    'yyyy-MM-ddTHH:mm:ss'
)
```

Convierte la hora UTC a la zona horaria de Perú (`SA Pacific Standard Time`). Comprueba que el tipo de columna FechaSolicitud en SharePoint sea compatible con el valor enviado.

## 4. Enviar notificación por Outlook

**Acción:** Office 365 Outlook — **Enviar un correo electrónico (V2)**.

### Para

```text
outputs('CMP_ClienteSeleccionado')?['CorreoElectronico']
```

### Asunto

```text
concat(
    'Gestión de cobranza - ',
    outputs('CMP_ClienteSeleccionado')?['RazonSocial']
)
```

### Cuerpo (HTML)

Pega el siguiente contenido en el editor HTML del cuerpo del correo. Los fragmentos `@{...}` son expresiones dinámicas de Power Automate **dentro del HTML**, por lo que sí deben conservar sus delimitadores.

```html
<div style="font-family:Segoe UI,Arial,sans-serif;color:#333333;max-width:650px;margin:auto;">
  <div style="background-color:#174A7E;padding:20px;color:white;">
    <h2 style="margin:0;">Gestión de Cobranzas</h2>
    <p style="margin:5px 0 0;">Notificación automática de deuda vencida</p>
  </div>

  <div style="padding:24px;border:1px solid #dddddd;">
    <p>Estimado(a) responsable,</p>
    <p>Se ha identificado un cliente con facturas vencidas que requiere su gestión.</p>

    <table style="width:100%;border-collapse:collapse;">
      <tr style="background:#f1f5f9;">
        <td style="padding:10px;"><b>Cliente</b></td>
        <td style="padding:10px;">@{outputs('CMP_ClienteSeleccionado')?['RazonSocial']}</td>
      </tr>
      <tr>
        <td style="padding:10px;"><b>Responsable</b></td>
        <td style="padding:10px;">@{outputs('CMP_ClienteSeleccionado')?['NombreCompleto']}</td>
      </tr>
      <tr style="background:#f1f5f9;">
        <td style="padding:10px;"><b>Deuda vencida</b></td>
        <td style="padding:10px;">
          S/ @{formatNumber(float(outputs('CMP_ClienteSeleccionado')?['Deuda Vencida']), '#,##0.00', 'es-PE')}
        </td>
      </tr>
      <tr>
        <td style="padding:10px;"><b>Facturas vencidas</b></td>
        <td style="padding:10px;">@{outputs('CMP_ClienteSeleccionado')?['Facturas Vencidas']}</td>
      </tr>
      <tr style="background:#f1f5f9;">
        <td style="padding:10px;"><b>Días máximos de atraso</b></td>
        <td style="padding:10px;">@{outputs('CMP_ClienteSeleccionado')?['Dias Maximos Atraso']}</td>
      </tr>
    </table>

    <p style="margin-top:24px;">
      Por favor, revisar las facturas pendientes, contactar al cliente
      y registrar el resultado de la gestión de cobranza.
    </p>

    <p>Saludos cordiales,<br />
       <b>Sistema de Gestión de Cobranzas</b>
    </p>
  </div>

  <div style="background:#f1f5f9;padding:14px;text-align:center;font-size:12px;color:#64748b;">
    Notificación generada mediante Power BI + Power Automate
  </div>
</div>
```

## 5. Actualizar el estado de notificación

**Acción:** SharePoint — **Actualizar elemento**.

Después de que la acción de Outlook se complete correctamente, actualiza el registro creado en la lista:

- **ID:** selecciona el ID devuelto por la acción **Crear elemento** de SharePoint.
- **EstadoNotificacion:** `Enviado`.
- **EstadoGestion:** `Pendiente` (hasta que el responsable atienda la cobranza).

La acción de actualización debe ejecutarse **solo cuando el envío del correo haya tenido éxito**. Si ocurre un error, conviene conservar `EstadoNotificacion = Pendiente` o registrar el fallo, según el manejo de errores definido.

> Este paso se añade como guía de continuidad de la arquitectura del minicurso; el archivo original compartido terminaba con el cuerpo del correo y no incluía instrucciones para actualizar el estado.

## 6. Recomendaciones de uso

- Selecciona **un único cliente** desde el segmentador `RazonSocial` de Power BI antes de ejecutar el flujo.
- Asegúrate de que los nombres de campos enviados por el visual coincidan con los utilizados en las expresiones, incluidos espacios y mayúsculas.
- Cambia las direcciones de ejemplo (`.example`) por cuentas reales y autorizadas antes de probar Outlook.
- Si trabajas con Excel en lugar de SQL Server, utiliza los mismos nombres de campos en Power BI para poder reutilizar el flujo.
- Las acciones `CMP_` son acciones **Compose/Redactar**; el prefijo es una convención de nomenclatura, no un requisito de Power Automate.
