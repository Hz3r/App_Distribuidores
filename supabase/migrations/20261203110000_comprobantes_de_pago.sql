-- Migración 11: revisión de los comprobantes de pago.
-- Sigue a 20261203100000_app_cliente_comprobante_direcciones_avisos.sql (la
-- 10), que ya creó el bucket privado comprobantes con sus políticas y
-- pedidos.comprobante_ruta: aquí no se repiten.
--
-- La bodega avisa que ya pagó un pedido por Yape/Plin o transferencia: sube la
-- foto del comprobante, dice cuánto pagó y con qué. El distribuidor lo revisa
-- en el panel: si lo aprueba, se registra el pago (registrar_pago) y baja el
-- saldo; si lo rechaza, escribe el motivo y la bodega lo ve. El efectivo no
-- lleva comprobante: lo cobra y registra el distribuidor como hasta ahora.
--
-- El comprobante se puede enviar en cualquier momento mientras el pedido
-- tenga saldo y no esté cancelado (al contado o a crédito). Solo puede haber
-- uno en revisión por pedido.
--
-- El comprobante que la bodega adjunta al pedir (pedidos.comprobante_ruta,
-- migración 10) entra a la misma revisión: al crearse el pedido nace su
-- comprobante pendiente por el total. Así el distribuidor lo ve en el panel
-- con los demás y, al aprobarlo, queda registrado el pago.
--
-- Orden: tipos, tabla, índices, triggers, permisos, políticas, funciones
-- públicas, comprobante adjunto al pedir, realtime.

-- ---------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------
create type public.estado_comprobante as enum ('pendiente', 'aprobado', 'rechazado');

-- ---------------------------------------------------------------------------
-- Tabla
-- ---------------------------------------------------------------------------

-- Comprobante que envía la bodega. Nunca se borra ni se edita a mano: nace
-- pendiente (enviar_comprobante_pago) y pasa una sola vez a aprobado o
-- rechazado (aprobar_comprobante_pago / rechazar_comprobante_pago).
-- monto_centimos es lo que la bodega dice haber pagado; lo que de verdad se
-- cobró está en el pago (pago_id), que el distribuidor puede corregir al
-- aprobar. Las claves hacia el pedido y la bodega son compuestas con
-- distribuidor_id: imposible cruzar distribuidores.
create table public.comprobantes_pago (
  id uuid primary key default gen_random_uuid(),
  distribuidor_id uuid not null references public.distribuidores (id),
  pedido_id uuid not null,
  cliente_id uuid not null,
  monto_centimos bigint not null check (monto_centimos > 0),
  metodo public.metodo_pago not null check (metodo <> 'efectivo'),
  numero_operacion text check (char_length(numero_operacion) between 1 and 60),
  -- Ruta de la foto en el bucket privado comprobantes (migración 10):
  -- <distribuidor_id>/<cliente_id>/<archivo>. Una foto sirve una sola vez.
  imagen_ruta text not null unique,
  estado public.estado_comprobante not null default 'pendiente',
  motivo_rechazo text,
  pago_id uuid references public.pagos (id),
  enviado_por uuid references public.perfiles (id) on delete set null,
  revisado_por uuid references public.perfiles (id) on delete set null,
  revisado_en timestamptz,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  foreign key (pedido_id, distribuidor_id)
    references public.pedidos (id, distribuidor_id),
  foreign key (cliente_id, distribuidor_id)
    references public.clientes_negocio (id, distribuidor_id),
  -- Pendiente: sin revisar. Aprobado: con su pago. Rechazado: con su motivo.
  -- Quien revisó puede quedar nulo si se borra su perfil; la fecha, no.
  constraint comprobantes_pago_estado_check check (
    case estado
      when 'pendiente' then
        revisado_en is null and revisado_por is null
        and pago_id is null and motivo_rechazo is null
      when 'aprobado' then
        revisado_en is not null and pago_id is not null and motivo_rechazo is null
      else
        revisado_en is not null and pago_id is null
        and nullif(btrim(motivo_rechazo), '') is not null
    end)
);

alter table public.comprobantes_pago enable row level security;

comment on table public.comprobantes_pago is
  'Comprobante de pago que envía la bodega; el distribuidor lo aprueba (registra el pago) o lo rechaza con motivo.';

-- ---------------------------------------------------------------------------
-- Índices: toda clave foránea y las columnas usadas en RLS y en el panel
-- (los pendientes de un distribuidor).
-- ---------------------------------------------------------------------------
create index comprobantes_pago_distribuidor_idx
  on public.comprobantes_pago (distribuidor_id, estado, creado_en);
create index comprobantes_pago_pedido_idx
  on public.comprobantes_pago (pedido_id, distribuidor_id);
create index comprobantes_pago_cliente_idx
  on public.comprobantes_pago (cliente_id, distribuidor_id);
create index comprobantes_pago_pago_idx on public.comprobantes_pago (pago_id);
create index comprobantes_pago_enviado_por_idx on public.comprobantes_pago (enviado_por);
create index comprobantes_pago_revisado_por_idx on public.comprobantes_pago (revisado_por);

-- Un solo comprobante en revisión por pedido: la bodega espera la respuesta
-- antes de mandar otro. También frena el doble envío por un toque repetido.
create unique index comprobantes_pago_un_pendiente_idx
  on public.comprobantes_pago (pedido_id) where estado = 'pendiente';

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------
create trigger comprobantes_pago_actualizado_en before update on public.comprobantes_pago
  for each row execute function privado.tg_actualizado_en();

-- ---------------------------------------------------------------------------
-- Permisos (explícitos). Nadie escribe comprobantes directamente: todo pasa
-- por funciones.
-- ---------------------------------------------------------------------------
revoke all on public.comprobantes_pago from anon, authenticated;

grant select on public.comprobantes_pago to authenticated;

-- ---------------------------------------------------------------------------
-- Políticas: los leen el admin y el vendedor del distribuidor, y la bodega
-- que los envió. El repartidor no: cobra en efectivo.
-- ---------------------------------------------------------------------------
create policy comprobantes_pago_select on public.comprobantes_pago
  for select to authenticated
  using (
    (select privado.tiene_rol(distribuidor_id, '{admin,vendedor}'))
    or cliente_id = (select privado.mi_cliente_en(distribuidor_id))
  );

-- ---------------------------------------------------------------------------
-- Funciones públicas
-- ---------------------------------------------------------------------------

-- La bodega envía el comprobante de un pago ya hecho. Solo un cliente activo
-- de la bodega del pedido. El pedido no cambia: el saldo baja recién cuando
-- el distribuidor lo aprueba.
--
-- Bloqueo: la fila del pedido, como registrar_pago. Así el saldo que se
-- compara es el vigente y dos envíos simultáneos no pasan los dos.
--
-- Errores: 42501 sin sesión, o quien llama ve el pedido pero no es de su
-- bodega (admin, vendedor o repartidor: ellos registran el pago directamente);
-- P0002 pedido inexistente o que quien llama no puede ver; P0006 pedido
-- cancelado, ya pagado o con un comprobante en revisión;
-- 22023 método nulo o efectivo, monto nulo, menor o igual a cero o mayor al
-- saldo, número de operación de más de 60 caracteres, o foto que no está en
-- la carpeta de su bodega, no existe o ya se usó (en otro comprobante o al
-- crear un pedido).
create function public.enviar_comprobante_pago(
  p_pedido_id uuid,
  p_monto_centimos bigint,
  p_metodo public.metodo_pago,
  p_imagen_ruta text,
  p_numero_operacion text default null
) returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_pedido public.pedidos;
  v_operacion text := nullif(btrim(p_numero_operacion), '');
  v_comprobante uuid;
begin
  if v_uid is null then
    raise exception 'Se requiere una sesión' using errcode = '42501';
  end if;

  -- Primera lectura, sin bloqueo: quien no es de la bodega no llega a
  -- bloquear la fila.
  select * into v_pedido from public.pedidos p where p.id = p_pedido_id;

  if not found
     or not privado.ve_pedido(v_pedido.distribuidor_id, v_pedido.cliente_id,
                              v_pedido.repartidor_id) then
    raise exception 'Pedido inexistente' using errcode = 'P0002';
  end if;

  if v_pedido.cliente_id is distinct from privado.mi_cliente_en(v_pedido.distribuidor_id) then
    raise exception 'Solo la bodega del pedido envía comprobantes' using errcode = '42501';
  end if;

  -- Bloqueo del pedido y revalidación con la fila ya bloqueada.
  select * into v_pedido from public.pedidos p where p.id = p_pedido_id for update;

  if v_pedido.cliente_id is distinct from privado.mi_cliente_en(v_pedido.distribuidor_id) then
    raise exception 'Solo la bodega del pedido envía comprobantes' using errcode = '42501';
  end if;

  if v_pedido.estado = 'cancelado' then
    raise exception 'El pedido está cancelado' using errcode = 'P0006';
  end if;

  if v_pedido.saldo_pendiente_centimos = 0 then
    raise exception 'El pedido ya está pagado' using errcode = 'P0006';
  end if;

  if exists (
    select 1 from public.comprobantes_pago c
    where c.pedido_id = v_pedido.id and c.estado = 'pendiente'
  ) then
    raise exception 'Ya hay un comprobante en revisión para este pedido'
      using errcode = 'P0006';
  end if;

  if p_metodo is null or p_metodo = 'efectivo' then
    raise exception 'El comprobante es de Yape/Plin o transferencia' using errcode = '22023';
  end if;

  if p_monto_centimos is null or p_monto_centimos <= 0 then
    raise exception 'El monto debe ser mayor a cero' using errcode = '22023';
  end if;

  if p_monto_centimos > v_pedido.saldo_pendiente_centimos then
    raise exception 'El monto supera el saldo pendiente (% céntimos)',
      v_pedido.saldo_pendiente_centimos
      using errcode = '22023';
  end if;

  if char_length(v_operacion) > 60 then
    raise exception 'El número de operación es demasiado largo' using errcode = '22023';
  end if;

  -- La foto: en la carpeta de su bodega, ya subida y sin usar.
  if p_imagen_ruta is null
     or left(p_imagen_ruta, 74)
        <> v_pedido.distribuidor_id::text || '/' || v_pedido.cliente_id::text || '/'
     or not exists (
       select 1 from storage.objects o
       where o.bucket_id = 'comprobantes' and o.name = p_imagen_ruta)
     or exists (
       select 1 from public.comprobantes_pago c where c.imagen_ruta = p_imagen_ruta)
     or exists (
       select 1 from public.pedidos p where p.comprobante_ruta = p_imagen_ruta) then
    raise exception 'Comprobante inválido' using errcode = '22023';
  end if;

  insert into public.comprobantes_pago
    (distribuidor_id, pedido_id, cliente_id, monto_centimos, metodo, numero_operacion,
     imagen_ruta, enviado_por)
  values
    (v_pedido.distribuidor_id, v_pedido.id, v_pedido.cliente_id, p_monto_centimos, p_metodo,
     v_operacion, p_imagen_ruta, v_uid)
  returning id into v_comprobante;

  return v_comprobante;
end $$;

revoke execute on function
  public.enviar_comprobante_pago(uuid, bigint, public.metodo_pago, text, text)
  from public, anon;

grant execute on function
  public.enviar_comprobante_pago(uuid, bigint, public.metodo_pago, text, text)
  to authenticated;

-- El distribuidor aprueba un comprobante: registra el pago con registrar_pago
-- (método y número de operación del comprobante) y lo deja aprobado con ese
-- pago. Admin o vendedor. p_monto_centimos corrige el monto si la bodega lo
-- escribió mal; nulo usa el del comprobante.
--
-- Bloqueos, en este orden: el pedido y luego el comprobante. Es el mismo
-- orden de enviar_comprobante_pago (pedido, y el índice de pendientes) y el
-- pedido es lo primero que bloquea registrar_pago: no hay bloqueos mutuos.
--
-- Errores: 42501 sin sesión o sin rol de admin o vendedor; P0002 comprobante
-- inexistente o de otro distribuidor; P0006 comprobante ya revisado o pedido
-- cancelado; 22023 monto menor o igual a cero o mayor al saldo.
create function public.aprobar_comprobante_pago(
  p_comprobante_id uuid,
  p_monto_centimos bigint default null
) returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_comp public.comprobantes_pago;
  v_pago uuid;
begin
  if v_uid is null then
    raise exception 'Se requiere una sesión' using errcode = '42501';
  end if;

  -- Primera lectura, sin bloqueo.
  select * into v_comp from public.comprobantes_pago c where c.id = p_comprobante_id;

  if not found
     or not (privado.tiene_rol(v_comp.distribuidor_id, '{admin,vendedor}')
             or coalesce(v_comp.cliente_id = privado.mi_cliente_en(v_comp.distribuidor_id),
                         false)) then
    raise exception 'Comprobante inexistente' using errcode = 'P0002';
  end if;

  if not privado.tiene_rol(v_comp.distribuidor_id, '{admin,vendedor}') then
    raise exception 'Solo el admin o el vendedor revisan comprobantes' using errcode = '42501';
  end if;

  -- Bloqueos: pedido, comprobante.
  perform 1 from public.pedidos p where p.id = v_comp.pedido_id for update;

  select * into v_comp
  from public.comprobantes_pago c where c.id = p_comprobante_id for update;

  -- Revalida con las filas ya bloqueadas.
  if not privado.tiene_rol(v_comp.distribuidor_id, '{admin,vendedor}') then
    raise exception 'Solo el admin o el vendedor revisan comprobantes' using errcode = '42501';
  end if;

  if v_comp.estado <> 'pendiente' then
    raise exception 'El comprobante ya fue revisado' using errcode = 'P0006';
  end if;

  -- registrar_pago valida el pedido (cancelado: P0006) y el monto (22023),
  -- inserta el pago y baja el saldo.
  v_pago := public.registrar_pago(
    v_comp.pedido_id,
    coalesce(p_monto_centimos, v_comp.monto_centimos),
    v_comp.metodo,
    v_comp.numero_operacion,
    'Comprobante enviado por la bodega');

  update public.comprobantes_pago
  set estado = 'aprobado',
      pago_id = v_pago,
      revisado_por = v_uid,
      revisado_en = now()
  where id = v_comp.id;

  return v_pago;
end $$;

revoke execute on function public.aprobar_comprobante_pago(uuid, bigint) from public, anon;

grant execute on function public.aprobar_comprobante_pago(uuid, bigint) to authenticated;

-- El distribuidor rechaza un comprobante y dice por qué (la bodega lo lee).
-- Admin o vendedor. No toca el pedido ni el saldo; la bodega puede enviar
-- otro después.
--
-- Errores: 42501 sin sesión o sin rol de admin o vendedor; P0002 comprobante
-- inexistente o de otro distribuidor; 22023 motivo nulo o vacío; P0006
-- comprobante ya revisado.
create function public.rechazar_comprobante_pago(
  p_comprobante_id uuid,
  p_motivo text
) returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_comp public.comprobantes_pago;
begin
  if v_uid is null then
    raise exception 'Se requiere una sesión' using errcode = '42501';
  end if;

  -- Primera lectura, sin bloqueo.
  select * into v_comp from public.comprobantes_pago c where c.id = p_comprobante_id;

  if not found
     or not (privado.tiene_rol(v_comp.distribuidor_id, '{admin,vendedor}')
             or coalesce(v_comp.cliente_id = privado.mi_cliente_en(v_comp.distribuidor_id),
                         false)) then
    raise exception 'Comprobante inexistente' using errcode = 'P0002';
  end if;

  if not privado.tiene_rol(v_comp.distribuidor_id, '{admin,vendedor}') then
    raise exception 'Solo el admin o el vendedor revisan comprobantes' using errcode = '42501';
  end if;

  if nullif(btrim(p_motivo), '') is null then
    raise exception 'Indique el motivo del rechazo' using errcode = '22023';
  end if;

  select * into v_comp
  from public.comprobantes_pago c where c.id = p_comprobante_id for update;

  -- Revalida con la fila ya bloqueada.
  if not privado.tiene_rol(v_comp.distribuidor_id, '{admin,vendedor}') then
    raise exception 'Solo el admin o el vendedor revisan comprobantes' using errcode = '42501';
  end if;

  if v_comp.estado <> 'pendiente' then
    raise exception 'El comprobante ya fue revisado' using errcode = 'P0006';
  end if;

  update public.comprobantes_pago
  set estado = 'rechazado',
      motivo_rechazo = btrim(p_motivo),
      revisado_por = v_uid,
      revisado_en = now()
  where id = v_comp.id;
end $$;

revoke execute on function public.rechazar_comprobante_pago(uuid, text) from public, anon;

grant execute on function public.rechazar_comprobante_pago(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Comprobante adjunto al pedir
-- crear_pedido (migración 10) guarda en pedidos.comprobante_ruta la foto que
-- la bodega adjuntó; ya validó que está en su carpeta y que ningún otro
-- pedido la usa. Este trigger la pone en revisión: un comprobante pendiente
-- por el total del pedido, con su método de pago.
--
-- No debe hacer fallar la creación del pedido, así que solo actúa cuando el
-- comprobante es válido para la tabla: método billetera digital o
-- transferencia (en efectivo no hay nada que revisar), total mayor a 0 y foto
-- sin usar en otro comprobante.
-- ---------------------------------------------------------------------------
create function privado.tg_comprobante_al_pedir() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.comprobante_ruta is not null
     and new.metodo_pago in ('billetera_digital', 'transferencia')
     and new.saldo_pendiente_centimos > 0
     and not exists (
       select 1 from public.comprobantes_pago c
       where c.imagen_ruta = new.comprobante_ruta) then
    insert into public.comprobantes_pago
      (distribuidor_id, pedido_id, cliente_id, monto_centimos, metodo, imagen_ruta,
       enviado_por)
    values
      (new.distribuidor_id, new.id, new.cliente_id, new.saldo_pendiente_centimos,
       new.metodo_pago, new.comprobante_ruta, new.creado_por);
  end if;
  return null;
end $$;

revoke execute on function privado.tg_comprobante_al_pedir() from public, anon, authenticated;

create trigger pedidos_comprobante_al_pedir after insert on public.pedidos
  for each row execute function privado.tg_comprobante_al_pedir();

-- ---------------------------------------------------------------------------
-- Realtime: el panel se entera de un comprobante nuevo y la bodega de la
-- respuesta sin recargar. RLS aplica a cada suscriptor.
-- ---------------------------------------------------------------------------
alter publication supabase_realtime add table public.comprobantes_pago;
