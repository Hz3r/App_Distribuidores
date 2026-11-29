# Carrito, pedido enviado, mis pedidos y perfil (app móvil, rol cliente)

Fecha: 2026-11-29 · Rama: `app_movil` · Área: `apps/app_movil` (Hz3r)

## 1. Intención

La bodega ya puede ver el catálogo y sumar productos al carrito, pero no puede comprar. Este
trabajo cierra el circuito: revisar el carrito, enviar el pedido, ver que llegó, seguir sus
pedidos y administrar sus datos. Al terminar, una bodega hace un pedido real de punta a punta
contra Supabase y el distribuidor lo ve en su panel.

Maquetas de referencia: "07 Carrito", "08 Pedido confirmado", "09 Mis pedidos", "10 Perfil".

## 2. Metas, no metas y anti-metas

**Metas**
- Carrito funcional: líneas, cantidades, vaciar, entrega y pago, total, confirmar.
- El pedido se crea con `crear_pedido`; la app nunca escribe tablas de pedidos directamente.
- Pantalla "¡Pedido enviado!" con datos reales del pedido creado.
- Mis pedidos: lista filtrable, detalle con línea de tiempo, repetir y cancelar.
- Perfil: datos de la bodega, cifras del año, editar datos, contactar al distribuidor, cerrar
  sesión.

**No metas** (decidido con Hz3r: "solo con lo que existe")
- Sin cambios en `supabase/`, `packages/core` ni `apps/panel_web`.
- Sin pedido mínimo, horario de entrega ni costo de envío: la base no los tiene. No se muestran.
- Sin varias direcciones de entrega, usuarios del negocio, notificaciones ni código de cliente.
  En el perfil, "Direcciones de entrega", "Usuarios del negocio" y "Notificaciones" aparecen
  deshabilitadas con la etiqueta "Próximamente".
- Sin pantalla de pagos ni de deuda (ronda posterior).
- Sin carrito persistente: sigue en memoria.
- Sin Realtime: los pedidos se actualizan al entrar a la pantalla y al deslizar para refrescar.

**Anti-metas**
- Mostrar un total que la base no va a cobrar.
- Crear dos pedidos por un doble toque o un reintento.
- Inventar reglas ("Gratis", "mañana 9 a.m.") que el distribuidor no configuró.
- Mostrar pedidos o datos de otra bodega o de otro distribuidor al cambiar de cuenta.

## 3. Restricciones

- Reglas de `CLAUDE.md`: Riverpod generado, go_router, capas `data / domain / presentation`,
  dinero en céntimos enteros, modelos de `packages/core`.
- RLS: el cliente lee `pedidos`, `pedido_items`, `pedido_eventos` de su bodega; lee su fila de
  `clientes_negocio` y `distribuidores`; edita `perfiles.nombre`; completa datos de la bodega
  solo con `completar_datos_negocio` (no puede cambiar `nombre_negocio`, ni vaciar un campo, ni
  cambiar `documento` si ya tiene valor).
- El cliente solo cancela con `cambiar_estado_pedido(id, 'cancelado', nota)` desde `recibido`, y
  la nota es obligatoria.
- PostgREST devuelve como máximo 1000 filas por lectura.
- Toda lectura lleva la identidad (distribuidor + bodega) y la pantalla descarta datos de una
  identidad anterior, igual que el catálogo (`lectura_vigente.dart`, `Catalogo`).

## 4. Enfoques

1. **Solo con lo que existe (elegido por Hz3r).** Se construye con el esquema actual; lo que la
   maqueta muestra y la base no tiene se omite o queda como "Próximamente". Usable ya, sin
   depender del panel.
2. **Agregar pedido mínimo y horario de entrega ahora.** Migración nueva más pantallas de
   configuración en el panel de Jair. Descartado por ahora: bloquea la compra detrás de trabajo
   de otra área.
3. **Pantalla de checkout aparte del carrito.** Descartado: la maqueta confirma desde el carrito
   y solo hay tres elecciones (entrega, pago, nota); caben en una tarjeta. Se elimina el
   marcador `/checkout`.

## 5. Diseño

### 5.1 Carrito (`/carrito` y `/catalogo/producto/:id/carrito`)

```
Mi carrito                                   Vaciar
┌───────────────────────────────────────────────┐
│ [img] Cerveza Rubia 630 ml           (−) 1 (+)│
│       Caja x 12 · S/ 62.90 c/u                │
│       S/ 62.90                                │
└───────────────────────────────────────────────┘
┌ Entrega y pago ───────────────────────────────┐
│ ( Reparto ) ( Recojo )                        │
│ Av. Los Olivos 123, Comas             Cambiar │
│ ( Contado ) ( Crédito )   Disponible S/ 320.00│
│ Pago: ( Efectivo ) ( Yape/Plin ) ( Transfer. )│
│ Nota para el distribuidor (opcional)          │
└───────────────────────────────────────────────┘
Subtotal (4 productos)                  S/ 137.70
Total                                   S/ 137.70
[            Confirmar pedido                   ]
```

- **Líneas:** se arman cruzando el carrito con el catálogo cargado. Nombre del producto,
  presentación, precio unitario según `precioUnitario` (lista + volumen) para la cantidad de la
  línea, y subtotal. "(N productos)" es la suma de cantidades.
- **(+)** respeta `disponibleEnCarrito` (stock compartido entre presentaciones). **(−)** en 1
  quita la línea. "Vaciar" pide confirmación.
- **Línea con problema:** presentación que ya no está en el catálogo, o cantidad mayor a lo
  disponible. Se marca en la línea ("Ya no está disponible" / "Solo quedan N") con la acción
  "Quitar" o "Ajustar a N". Mientras haya una, "Confirmar pedido" está deshabilitado y un texto
  dice por qué.
- **Entrega:** Reparto (por defecto) o Recojo. En reparto se muestra la dirección de la bodega;
  "Cambiar" lleva a "Datos del negocio". Reparto sin dirección guardada bloquea confirmar y pide
  completarla. En recojo no se muestra dirección.
- **Condición:** Contado (por defecto). "Crédito" solo aparece si la bodega tiene
  `credito_habilitado`; muestra el crédito disponible (límite − suma de
  `saldo_pendiente_centimos` de sus pedidos a crédito no cancelados). Si el total supera el
  disponible, se avisa bajo el selector y se bloquea confirmar con crédito.
- **Método de pago:** efectivo (por defecto), billetera digital, transferencia. Informativo. Se
  envía siempre, también a crédito.
- **Nota:** opcional, máximo 300 caracteres.
- Las elecciones de entrega y pago viven con el carrito (mismo ciclo de vida: se pierden al
  cambiar de distribuidor o cerrar la app).
- **Vacío:** mensaje y botón "Ir al catálogo".

### 5.2 Confirmar

1. Botón en estado "Enviando…" y deshabilitado (evita doble toque).
2. Se vuelve a leer el catálogo. Si alguna línea cambió de precio, dejó de estar disponible o
   supera el stock, no se envía: el carrito muestra los problemas y un aviso "Algunos productos
   cambiaron. Revisa tu carrito." Si solo cambió un precio, el aviso muestra el total nuevo y
   el siguiente toque envía.
3. Se llama a `crear_pedido` con una **clave de idempotencia** (UUID v4). La clave se genera una
   vez por intento de compra y se reutiliza en reintentos; se renueva cuando cambia el contenido
   del carrito o las elecciones de entrega y pago, y después de un envío exitoso.
4. Éxito: se vacía el carrito, se invalidan catálogo, resumen de inicio, pedidos y cifras del
   perfil, y se navega a "Pedido enviado" (reemplazando, para que "atrás" no vuelva al carrito
   lleno).
5. Errores, con mensaje en español y el carrito intacto:

| Código | Mensaje |
|---|---|
| `P0001` | El de la base (nombra el producto) + "Ajusta la cantidad." Se recarga el catálogo. |
| `P0002` | "Un producto de tu carrito ya no está disponible." Se recarga el catálogo. |
| `P0003` | "Tu distribuidor no está recibiendo pedidos por ahora." |
| `P0004` | "No se pudo usar crédito: revisa tu límite o tus pagos vencidos." |
| `42501` | "Tu cuenta ya no tiene acceso a este distribuidor." |
| red / otros | Ver "Fallo ambiguo" abajo. |

**Fallo ambiguo** (corte de red, tiempo agotado, error desconocido): el pedido pudo haberse
creado. Antes de volver a validar el catálogo o de dejar editar el carrito, la app busca en
`pedidos` un pedido de la bodega con esa `clave_idempotencia`:
- Si existe, se trata como éxito (paso 4).
- Si no existe, se muestra "No se pudo enviar el pedido. Revisa tu conexión e inténtalo de
  nuevo." y el reintento usa la misma clave.
- Si la búsqueda también falla, el carrito queda bloqueado con "No pudimos comprobar si tu
  pedido se envió" y un botón "Comprobar de nuevo"; no se permite editar ni reenviar hasta
  saberlo. Así nunca se crean dos pedidos por un reintento.

**Comparación de precios (paso 2):** al tocar "Confirmar" se guarda el total mostrado; tras
releer el catálogo se recalcula y se compara con ese valor.

### 5.3 Pedido enviado (`/pedidos/enviado/:id`, sin barra inferior)

- Título "¡Pedido enviado!" y "{Distribuidor} revisará y confirmará tu pedido #N." (sin promesa
  de notificación).
- Tarjeta: N.º de pedido, Productos (suma de cantidades), Entrega ("Reparto a {dirección}" o
  "Recojo en tienda"), Pago ("Contado · Efectivo", "Crédito"), Total.
- "Estado del pedido": la misma línea de tiempo del detalle (5.5).
- "Ver mis pedidos" (va a la pestaña Pedidos) y "Seguir comprando" (va al catálogo).
- Si el pedido no se puede leer, se muestra igual el éxito con el número si se conoce y los dos
  botones; nunca una pantalla de error tras un pedido creado.

### 5.4 Mis pedidos (`/pedidos`)

- Filtros: Todos · Pendientes (`recibido`, `confirmado`) · En camino (`en_camino`,
  `listo_recojo`) · Entregados · Cancelados.
- Tarjeta: "Pedido #N", fecha ("Hoy, 10:24 a.m." / "18 nov · 9:10 a.m.", hora del
  distribuidor), "N productos · S/ total", etiqueta de estado, "Repetir" y "Ver detalle".
- Etiquetas: `recibido` → Pendiente · `confirmado` → Confirmado · `en_camino` → En camino ·
  `listo_recojo` → Listo para recoger · `entregado` → Entregado · `cancelado` → Cancelado.
- Orden: más reciente primero. Se cargan 30 y "Cargar más" trae los siguientes 30. El filtro se
  aplica en la consulta, no sobre lo ya cargado.
- Deslizar para refrescar; se refresca al entrar a la pestaña.
- Vacío: "Aún no tienes pedidos" con botón al catálogo; con filtro: "No hay pedidos en este
  estado".

### 5.5 Detalle del pedido (`/pedidos/:id`)

- Encabezado con número, fecha y etiqueta de estado.
- Línea de tiempo: Enviado → Confirmado por el distribuidor → En camino (reparto) o Listo para
  recoger (recojo) → Entregado. Cada paso cumplido muestra la fecha de su evento; los demás,
  "Pendiente" el siguiente y "—" el resto. Un pedido cancelado muestra los pasos cumplidos y
  cierra con "Cancelado" y el motivo.
- Productos: nombre, presentación, cantidad × precio, subtotal (copias guardadas en el pedido).
- Entrega, pago (condición, método, estado de pago, saldo pendiente y vencimiento si es
  crédito), nota, total.
- **Cancelar pedido:** solo en `recibido`. Pide un motivo (obligatorio) y llama a
  `cambiar_estado_pedido`. `P0006` → "El pedido ya no se puede cancelar" y se recarga.
- **Repetir pedido:** ver 5.6.

### 5.6 Repetir

- Suma al carrito cada línea del pedido que siga en el catálogo, acotada por lo disponible, a
  precios actuales. No reemplaza lo que ya había.
- Lleva al carrito y avisa el resultado: "Se agregaron N productos" y, si aplica, "M ya no están
  disponibles" o "se ajustaron por stock".
- Si no se pudo agregar nada, no navega y lo dice.

### 5.7 Perfil (`/perfil`)

```
Mi perfil
┌──────────────────────────────────────────────┐
│ (DP) Bodega Don Pepe                      ✎  │
│      José Ramírez · +51 987 654 321          │
│      Cliente de Licores del Norte            │
└──────────────────────────────────────────────┘
[ Pedidos en 2026: 26 ] [ Comprado en 2026: S/ 18,400 ]
  Datos del negocio                           >
  Direcciones de entrega            Próximamente
  Usuarios del negocio              Próximamente
  Notificaciones                    Próximamente
  Contactar a mi distribuidor                 >
  Cambiar de distribuidor                     >   (solo con más de una membresía)
  Cerrar sesión
```

- Cifras del año en curso (hora del distribuidor): pedidos no cancelados y suma de sus totales.
- **Datos del negocio** (`/perfil/datos`): nombre del negocio (solo lectura, "lo cambia tu
  distribuidor"), RUC/DNI (editable solo si está vacío), dirección, referencia, teléfono, y "Tu
  nombre" (`perfiles.nombre`). Guarda con `completar_datos_negocio` y un `update` de
  `perfiles.nombre`. Un campo no se puede dejar vacío si ya tenía valor (se avisa). Al guardar
  se refresca el acceso para que el carrito vea la dirección nueva, **sin vaciar el carrito**
  ni sacar al usuario de la pantalla. `ControlAcceso.recargar()` no sirve (pasa por `Cargando`,
  vacía el carrito y redirige a inicio): hace falta un refresco silencioso nuevo en
  `features/sesion` que reemplace la membresía activa en su sitio, conservando su `id`.
- El teléfono del encabezado es `clientes_negocio.telefono` (`perfiles.telefono` queda nulo con
  ingreso por correo). Si no hay, se muestra solo el nombre.
- **Repartidor:** el router ya le permite entrar a `/perfil`. Ve un perfil reducido: su nombre,
  "Cliente de…" cambia por "Repartidor de {distribuidor}", "Cambiar de distribuidor" (si
  aplica) y "Cerrar sesión". Sin cifras, sin datos del negocio, sin contactar.
- **Contactar:** hoja con "Llamar" y "WhatsApp" usando `distribuidores.telefono`
  (`url_launcher`, ya es dependencia). Sin teléfono: "Tu distribuidor aún no registró un
  teléfono".
- **Cerrar sesión:** pide confirmación.

### 5.8 Navegación

- Se elimina la ruta y el marcador `/checkout`.
- `/pedidos/:id` y `/perfil/datos` van dentro de sus pestañas (con barra inferior).
  `/pedidos/enviado/:id` va fuera de la estructura con pestañas.
- El globo del carrito en la barra sigue mostrando la cantidad de líneas.

## 6. Qué queda al constructor

- Estructura de archivos dentro de `features/carrito`, `features/pedidos`, `features/perfil`
  (se elimina `features/checkout`).
- Generar el UUID v4 sin dependencia nueva (`Random.secure`).
- Formato de fechas sin agregar `intl` si no está ya; la conversión a la zona del distribuidor
  puede asumir `America/Lima` (UTC−5, sin horario de verano) como hace el resumen de inicio, si
  es así como está resuelto hoy.
- Colores y medidas siguiendo `tema_app.dart` y las pantallas ya hechas.
- `docs/contrato.md` sección 7: describir cómo la app crea, lee, cancela y repite pedidos.
  Corregir de paso la línea que dice que la migración 7 no está aplicada en DEV (sí lo está).

## 7. Pruebas

- Dominio puro: líneas y total del carrito, detección de líneas con problema, crédito
  disponible, clave de idempotencia (cuándo se conserva y cuándo cambia), mapa de errores,
  línea de tiempo por despacho y estado, filtros a estados, repetir (acotado y con faltantes),
  cifras del año, formato de fecha.
- Widgets: carrito (vacío, con líneas, problema bloquea confirmar, crédito oculto sin
  habilitar), confirmar (éxito navega y vacía; error conserva carrito; doble toque = una
  llamada; fallo ambiguo con pedido existente = éxito; sin poder comprobar = carrito
  bloqueado), mis pedidos (filtros, cargar más, vacío), detalle (cancelar solo en `recibido`),
  perfil (filas "Próximamente" deshabilitadas, cerrar sesión con confirmación).
- Identidad: cambiar de distribuidor no muestra pedidos ni cifras del anterior.
