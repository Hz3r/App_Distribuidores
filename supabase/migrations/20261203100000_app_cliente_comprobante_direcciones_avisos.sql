-- Migración 10: lo que la app del cliente necesitaba y la base no tenía.
-- Las nueve migraciones anteriores ya están aplicadas en DEV: no se editan.
--
--   1. Foto de perfil: perfiles.avatar_ruta y el bucket avatares.
--   2. Direcciones de entrega de una bodega (además de la del negocio).
--   3. Comprobante de pago: bucket privado comprobantes y
--      pedidos.comprobante_ruta.
--   4. crear_pedido: recibe la dirección elegida y el comprobante, y exige el
--      comprobante cuando la bodega paga al contado con billetera digital o
--      transferencia. A crédito, o en efectivo, el pedido se crea sin él.
--   5. Notificaciones de los cambios de un pedido para las personas de la
--      bodega.
--   6. usuarios_de_mi_negocio: las personas que entran a nombre de la bodega.

-- ---------------------------------------------------------------------------
-- 1. Foto de perfil
-- Se guarda la ruta dentro del bucket (no una URL): así nadie puede poner en
-- su perfil una imagen de otro sitio. La app arma la URL pública.
-- ---------------------------------------------------------------------------
alter table public.perfiles add column avatar_ruta text;

alter table public.perfiles add constraint perfiles_avatar_ruta_check
  check (avatar_ruta is null
         or avatar_ruta ~ ('^' || id::text || '/[A-Za-z0-9._-]{1,80}$'));

comment on column public.perfiles.avatar_ruta is
  'Ruta de la foto de perfil en el bucket avatares: <perfil_id>/<archivo>. Nulo si no tiene.';

-- Los permisos de perfiles son por columna (módulo 1); la política
-- perfiles_update ya limita la fila a la propia.
grant update (avatar_ruta) on public.perfiles to authenticated;

-- Bucket avatares: lectura pública por URL; cada persona escribe solo en su
-- carpeta <perfil_id>/. Imágenes jpeg, png o webp de hasta 2 MB.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatares', 'avatares', true, 2097152, '{image/jpeg,image/png,image/webp}');

create policy avatares_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'avatares'
    and privado.uuid_o_nulo((storage.foldername(name))[1]) = (select auth.uid())
  );

create policy avatares_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatares'
    and privado.uuid_o_nulo((storage.foldername(name))[1]) = (select auth.uid())
  );

create policy avatares_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'avatares'
    and privado.uuid_o_nulo((storage.foldername(name))[1]) = (select auth.uid())
  )
  with check (
    bucket_id = 'avatares'
    and privado.uuid_o_nulo((storage.foldername(name))[1]) = (select auth.uid())
  );

create policy avatares_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatares'
    and privado.uuid_o_nulo((storage.foldername(name))[1]) = (select auth.uid())
  );

-- ---------------------------------------------------------------------------
-- 2. Direcciones de entrega
-- La dirección del negocio sigue en clientes_negocio.direccion; aquí van las
-- otras a las que la bodega también pide (un segundo local, un almacén).
-- La bodega las administra; admin y vendedor las leen.
-- ---------------------------------------------------------------------------
create table public.direcciones_entrega (
  id uuid primary key default gen_random_uuid(),
  distribuidor_id uuid not null references public.distribuidores (id),
  cliente_negocio_id uuid not null,
  etiqueta text not null check (btrim(etiqueta) <> '' and length(etiqueta) <= 40),
  direccion text not null check (btrim(direccion) <> '' and length(direccion) <= 200),
  referencia text check (referencia is null or length(referencia) <= 200),
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  foreign key (cliente_negocio_id, distribuidor_id)
    references public.clientes_negocio (id, distribuidor_id)
);

create index direcciones_entrega_cliente_idx
  on public.direcciones_entrega (distribuidor_id, cliente_negocio_id, creado_en);

alter table public.direcciones_entrega enable row level security;

create trigger direcciones_entrega_actualizado_en before update on public.direcciones_entrega
  for each row execute function privado.tg_actualizado_en();

-- Tope de direcciones por bodega.
create function privado.tg_tope_direcciones() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  c_max constant integer := 10;
begin
  if (select count(*) from public.direcciones_entrega d
      where d.cliente_negocio_id = new.cliente_negocio_id) >= c_max then
    raise exception 'La bodega ya tiene % direcciones de entrega', c_max
      using errcode = '22023';
  end if;
  return new;
end $$;

revoke execute on function privado.tg_tope_direcciones() from public, anon, authenticated;

create trigger direcciones_entrega_tope before insert on public.direcciones_entrega
  for each row execute function privado.tg_tope_direcciones();

revoke all on public.direcciones_entrega from anon, authenticated;
grant select, delete on public.direcciones_entrega to authenticated;
grant insert (distribuidor_id, cliente_negocio_id, etiqueta, direccion, referencia)
  on public.direcciones_entrega to authenticated;
grant update (etiqueta, direccion, referencia)
  on public.direcciones_entrega to authenticated;

create policy direcciones_entrega_select on public.direcciones_entrega
  for select to authenticated
  using (
    (select privado.es_super_admin())
    or (select privado.tiene_rol(distribuidor_id, '{admin,vendedor}'))
    or cliente_negocio_id = (select privado.mi_cliente_en(distribuidor_id))
  );

create policy direcciones_entrega_insert on public.direcciones_entrega
  for insert to authenticated
  with check (cliente_negocio_id = (select privado.mi_cliente_en(distribuidor_id)));

create policy direcciones_entrega_update on public.direcciones_entrega
  for update to authenticated
  using (cliente_negocio_id = (select privado.mi_cliente_en(distribuidor_id)))
  with check (cliente_negocio_id = (select privado.mi_cliente_en(distribuidor_id)));

create policy direcciones_entrega_delete on public.direcciones_entrega
  for delete to authenticated
  using (cliente_negocio_id = (select privado.mi_cliente_en(distribuidor_id)));

-- ---------------------------------------------------------------------------
-- 3. Comprobante de pago
-- Bucket privado comprobantes, con rutas
-- <distribuidor_id>/<cliente_negocio_id>/<archivo>. La bodega sube y lee los
-- suyos; admin y vendedor leen los de su distribuidor. Nadie los reemplaza ni
-- los borra desde la API: son la constancia de un pago. Imágenes jpeg, png o
-- webp de hasta 5 MB.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('comprobantes', 'comprobantes', false, 5242880, '{image/jpeg,image/png,image/webp}');

create policy comprobantes_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'comprobantes'
    and (
      (select privado.es_super_admin())
      or (select privado.tiene_rol(
            privado.uuid_o_nulo((storage.foldername(name))[1]), '{admin,vendedor}'))
      or privado.uuid_o_nulo((storage.foldername(name))[2])
           = (select privado.mi_cliente_en(privado.uuid_o_nulo((storage.foldername(name))[1])))
    )
  );

create policy comprobantes_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'comprobantes'
    and privado.uuid_o_nulo((storage.foldername(name))[2])
          = (select privado.mi_cliente_en(privado.uuid_o_nulo((storage.foldername(name))[1])))
  );

alter table public.pedidos add column comprobante_ruta text;

comment on column public.pedidos.comprobante_ruta is
  'Ruta del comprobante de pago en el bucket comprobantes. Lo fija crear_pedido; nulo si no se adjuntó.';

-- Un comprobante sirve para un solo pedido.
create unique index pedidos_comprobante_ruta_unico
  on public.pedidos (comprobante_ruta) where comprobante_ruta is not null;

-- ---------------------------------------------------------------------------
-- 4. crear_pedido con dirección elegida y comprobante
-- Reemplaza la función de 20261202110000_producto_solo_contado.sql (ya
-- aplicada, no se edita). Cambia la firma (dos parámetros nuevos, opcionales,
-- al final), así que la anterior se elimina: con las dos, PostgREST no sabría
-- cuál llamar. El cuerpo es una copia íntegra con estos cambios:
--   - Paso 2b: p_direccion_entrega_id, si viene, debe ser una dirección de la
--     bodega; su texto (con la referencia) es la direccion_entrega del pedido.
--     Sin él se copia la dirección del negocio, como antes.
--   - Paso 6b: el comprobante. Si quien pide es la bodega, paga al contado
--     con billetera digital o transferencia y el total no es 0, es
--     obligatorio. Si viene, debe ser un archivo del bucket comprobantes en
--     la carpeta de esa bodega y no estar usado por otro pedido. A crédito no
--     se guarda. Admin y vendedor crean pedidos a nombre de la bodega sin él.
--
-- Errores nuevos: P0007 falta el comprobante, no es válido o ya se usó;
-- P0008 la dirección de entrega no existe o no es de la bodega. Los demás,
-- como antes: 42501 sin permiso o bodega ajena (también si se pierde mientras
-- espera el bloqueo); 22023 parámetro o ítems mal formados, o más de 200
-- presentaciones distintas; P0002 presentación inexistente, inactiva (o su
-- producto, o la categoría de este) o de otro distribuidor; P0001 stock
-- insuficiente; P0003 distribuidor fuera de prueba/activo o bodega
-- inactiva; P0004 crédito no habilitado, producto que solo se vende al
-- contado (el mensaje lo nombra), límite excedido o deuda vencida.
-- ---------------------------------------------------------------------------
drop function public.crear_pedido(uuid, jsonb, uuid, public.despacho_pedido,
                                  public.condicion_pago, uuid, public.metodo_pago, text);

create function public.crear_pedido(
  p_distribuidor_id uuid,
  p_items jsonb,
  p_clave_idempotencia uuid,
  p_despacho public.despacho_pedido,
  p_condicion_pago public.condicion_pago,
  p_cliente_id uuid default null,
  p_metodo_pago public.metodo_pago default null,
  p_nota text default null,
  p_direccion_entrega_id uuid default null,
  p_comprobante_ruta text default null
) returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  c_max_integer constant bigint := 2147483647;
  c_max_lineas constant integer := 200;
  v_uid uuid := auth.uid();
  v_cliente uuid;
  v_es_cliente boolean;
  v_bodega public.clientes_negocio;
  v_distribuidor public.distribuidores;
  v_pedido uuid;
  v_presentaciones uuid[];
  v_cantidades bigint[];
  v_item record;
  v_producto_actual uuid;
  v_reservado bigint;
  v_unidades bigint;
  v_linea public.pedido_items;
  v_lineas public.pedido_items[] := '{}';
  v_total bigint := 0;
  v_deuda bigint;
  v_hoy date;
  v_solo_contado text;
  v_numero integer;
  v_direccion text;
  v_comprobante text;
  v_carpeta text;
begin
  if v_uid is null then
    raise exception 'Se requiere una sesión' using errcode = '42501';
  end if;

  -- 1. Bodega y permiso.
  v_cliente := privado.mi_cliente_en(p_distribuidor_id);
  v_es_cliente := v_cliente is not null;
  if v_es_cliente then
    if p_cliente_id is not null and p_cliente_id <> v_cliente then
      raise exception 'No puede pedir a nombre de otra bodega' using errcode = '42501';
    end if;
  elsif privado.tiene_rol(p_distribuidor_id, '{admin,vendedor}') then
    if p_cliente_id is null then
      raise exception 'Indique la bodega del pedido' using errcode = '22023';
    end if;
    if not exists (
      select 1 from public.clientes_negocio c
      where c.id = p_cliente_id and c.distribuidor_id = p_distribuidor_id
    ) then
      raise exception 'La bodega no pertenece a este distribuidor' using errcode = '42501';
    end if;
    v_cliente := p_cliente_id;
  else
    raise exception 'No puede crear pedidos en este distribuidor' using errcode = '42501';
  end if;

  if p_clave_idempotencia is null or p_despacho is null or p_condicion_pago is null then
    raise exception 'Faltan la clave de idempotencia, el despacho o la condición de pago'
      using errcode = '22023';
  end if;

  -- Primer bloqueo: la bodega. "no key update" basta para serializar sus
  -- pedidos y no frena las claves foráneas que apuntan a ella.
  select * into v_bodega
  from public.clientes_negocio c
  where c.id = v_cliente and c.distribuidor_id = p_distribuidor_id
  for no key update;

  -- Revalida con la fila ya bloqueada: quien llama pudo perder su membresía
  -- o su rol (o el cliente, su bodega) mientras esperaba el bloqueo.
  if (v_es_cliente and privado.mi_cliente_en(p_distribuidor_id) is distinct from v_cliente)
     or (not v_es_cliente and not privado.tiene_rol(p_distribuidor_id, '{admin,vendedor}')) then
    raise exception 'No puede crear pedidos en este distribuidor' using errcode = '42501';
  end if;

  if v_bodega.id is null or not v_bodega.activo then
    raise exception 'La bodega está inactiva' using errcode = 'P0003';
  end if;

  select * into v_distribuidor
  from public.distribuidores d where d.id = p_distribuidor_id;

  if v_distribuidor.estado not in ('prueba', 'activo') then
    raise exception 'El distribuidor no está recibiendo pedidos' using errcode = 'P0003';
  end if;

  -- 2. Idempotencia: la misma clave de la misma bodega devuelve el pedido
  -- existente, sin revisar los ítems.
  select p.id into v_pedido
  from public.pedidos p
  where p.cliente_id = v_cliente and p.clave_idempotencia = p_clave_idempotencia;

  if v_pedido is not null then
    return v_pedido;
  end if;

  -- 2b. Dirección de entrega: la elegida entre las de la bodega o, sin
  -- elegir, la del negocio.
  if p_direccion_entrega_id is not null then
    select d.direccion
           || case when nullif(btrim(d.referencia), '') is not null
                   then ' (Ref.: ' || btrim(d.referencia) || ')'
                   else '' end
    into v_direccion
    from public.direcciones_entrega d
    where d.id = p_direccion_entrega_id
      and d.cliente_negocio_id = v_cliente
      and d.distribuidor_id = p_distribuidor_id;

    if not found then
      raise exception 'La dirección de entrega no existe' using errcode = 'P0008';
    end if;
  else
    v_direccion := v_bodega.direccion;
  end if;

  -- 3. Forma de p_items, antes de convertir tipos: arreglo no vacío de
  -- objetos con presentacion_id (texto con forma de uuid) y cantidad (número
  -- entero entre 1 y el máximo de integer).
  if p_items is null or jsonb_typeof(p_items) <> 'array' then
    raise exception 'Los ítems deben ser un arreglo' using errcode = '22023';
  end if;
  if jsonb_array_length(p_items) = 0 then
    raise exception 'El pedido no tiene ítems' using errcode = '22023';
  end if;
  if exists (
    select 1
    from jsonb_array_elements(p_items) as e (item)
    where jsonb_typeof(e.item) <> 'object'
       or jsonb_typeof(e.item -> 'presentacion_id') is distinct from 'string'
       or privado.uuid_o_nulo(e.item ->> 'presentacion_id') is null
       or jsonb_typeof(e.item -> 'cantidad') is distinct from 'number'
       or case
            when (e.item ->> 'cantidad') ~ '^[1-9][0-9]{0,9}$'
            then (e.item ->> 'cantidad')::bigint > c_max_integer
            else true
          end
  ) then
    raise exception 'Ítem inválido: se espera {"presentacion_id": uuid, "cantidad": entero > 0}'
      using errcode = '22023';
  end if;

  -- Consolida los ítems de una misma presentación sumando cantidades.
  select array_agg(c.presentacion_id order by c.presentacion_id),
         array_agg(c.cantidad order by c.presentacion_id)
  into v_presentaciones, v_cantidades
  from (
    select (e.item ->> 'presentacion_id')::uuid as presentacion_id,
           sum((e.item ->> 'cantidad')::bigint)::bigint as cantidad
    from jsonb_array_elements(p_items) as e (item)
    group by 1
  ) c;

  if exists (select 1 from unnest(v_cantidades) as q (cantidad) where q.cantidad > c_max_integer) then
    raise exception 'Cantidad demasiado grande' using errcode = '22023';
  end if;

  -- Tope de líneas (presentaciones distintas) por pedido, antes de bloquear.
  if cardinality(v_presentaciones) > c_max_lineas then
    raise exception 'El pedido supera las % líneas', c_max_lineas using errcode = '22023';
  end if;

  -- 4. Segundo bloqueo: los productos involucrados, por id ascendente. Solo
  -- se bloquean productos de este distribuidor.
  perform 1
  from public.productos p
  where p.distribuidor_id = p_distribuidor_id
    and p.id in (
      select pr.producto_id
      from public.presentaciones pr
      where pr.id = any (v_presentaciones)
        and pr.distribuidor_id = p_distribuidor_id)
  order by p.id
  for update;

  -- Con los productos ya bloqueados: cada presentación existe, es de este
  -- distribuidor y está activa, igual que su producto y la categoría de este
  -- (un producto sin categoría vale, como en privado.producto_visible).
  if (select count(*)
      from public.presentaciones pr
      join public.productos p
        on p.id = pr.producto_id and p.distribuidor_id = pr.distribuidor_id
      left join public.categorias c
        on c.id = p.categoria_id and c.distribuidor_id = p.distribuidor_id
      where pr.id = any (v_presentaciones)
        and pr.distribuidor_id = p_distribuidor_id
        and pr.activo
        and p.activo
        and coalesce(c.activo, true)) <> cardinality(v_presentaciones) then
    raise exception 'Presentación inexistente, inactiva o de otro distribuidor'
      using errcode = 'P0002';
  end if;

  -- 5. Stock y precio por línea. Se recorre por producto para acumular lo
  -- reservado por varias presentaciones del mismo producto.
  for v_item in
    select pr.id as presentacion_id, pr.nombre as nombre_presentacion, pr.factor,
           p.id as producto_id, p.nombre as nombre_producto,
           p.stock_fisico - p.stock_comprometido as disponible,
           i.cantidad::integer as cantidad
    from unnest(v_presentaciones, v_cantidades) as i (presentacion_id, cantidad)
    join public.presentaciones pr on pr.id = i.presentacion_id
    join public.productos p
      on p.id = pr.producto_id and p.distribuidor_id = pr.distribuidor_id
    order by p.id, pr.id
  loop
    if v_item.producto_id is distinct from v_producto_actual then
      v_producto_actual := v_item.producto_id;
      v_reservado := 0;
    end if;

    v_unidades := v_item.cantidad::bigint * v_item.factor;
    if v_reservado + v_unidades > v_item.disponible then
      raise exception 'Stock insuficiente de %', v_item.nombre_producto
        using errcode = 'P0001';
    end if;
    v_reservado := v_reservado + v_unidades;

    v_linea.presentacion_id := v_item.presentacion_id;
    v_linea.producto_id := v_item.producto_id;
    v_linea.nombre_producto := v_item.nombre_producto;
    v_linea.nombre_presentacion := v_item.nombre_presentacion;
    v_linea.factor := v_item.factor;
    v_linea.cantidad := v_item.cantidad;
    v_linea.precio_unitario_centimos :=
      privado.precio_para(v_item.presentacion_id, v_cliente, v_item.cantidad);
    v_linea.subtotal_centimos := v_linea.precio_unitario_centimos * v_item.cantidad;
    v_lineas := v_lineas || v_linea;
    v_total := v_total + v_linea.subtotal_centimos;
  end loop;

  -- 6. Crédito, con la fila de la bodega ya bloqueada. "Hoy" es la fecha en
  -- la zona horaria del distribuidor.
  if p_condicion_pago = 'credito' then
    if not v_bodega.credito_habilitado then
      raise exception 'La bodega no tiene crédito habilitado' using errcode = 'P0004';
    end if;

    -- Los productos del pedido siguen bloqueados (paso 4): nadie les cambia
    -- acepta_credito mientras tanto. El mensaje nombra uno, el primero por
    -- nombre.
    select p.nombre into v_solo_contado
    from public.productos p
    where p.distribuidor_id = p_distribuidor_id
      and p.id in (select l.producto_id from unnest(v_lineas) as l)
      and not p.acepta_credito
    order by p.nombre, p.id
    limit 1;

    if found then
      raise exception '% solo se vende al contado', v_solo_contado
        using errcode = 'P0004';
    end if;

    v_hoy := (now() at time zone v_distribuidor.zona_horaria)::date;

    if exists (
      select 1 from public.pedidos p
      where p.cliente_id = v_cliente
        and p.condicion_pago = 'credito'
        and p.estado <> 'cancelado'
        and p.saldo_pendiente_centimos > 0
        and p.vence_en < v_hoy
    ) then
      raise exception 'La bodega tiene deuda vencida' using errcode = 'P0004';
    end if;

    select coalesce(sum(p.saldo_pendiente_centimos), 0) into v_deuda
    from public.pedidos p
    where p.cliente_id = v_cliente
      and p.condicion_pago = 'credito'
      and p.estado <> 'cancelado';

    if v_deuda + v_total > v_bodega.limite_credito_centimos then
      raise exception 'El pedido excede el límite de crédito de la bodega'
        using errcode = 'P0004';
    end if;
  end if;

  -- 6b. Comprobante de pago. Solo cuenta al contado; a crédito no se guarda.
  if p_condicion_pago = 'contado' then
    v_comprobante := nullif(btrim(p_comprobante_ruta), '');
  end if;

  if v_comprobante is null then
    if v_es_cliente
       and p_condicion_pago = 'contado'
       and p_metodo_pago in ('billetera_digital', 'transferencia')
       and v_total > 0 then
      raise exception 'Falta el comprobante de pago' using errcode = 'P0007';
    end if;
  else
    -- Debe ser un archivo subido a la carpeta de esta bodega.
    v_carpeta := p_distribuidor_id::text || '/' || v_cliente::text || '/';
    if left(v_comprobante, length(v_carpeta)) <> v_carpeta
       or not exists (
         select 1 from storage.objects o
         where o.bucket_id = 'comprobantes' and o.name = v_comprobante) then
      raise exception 'El comprobante de pago no es válido' using errcode = 'P0007';
    end if;
    if exists (select 1 from public.pedidos p where p.comprobante_ruta = v_comprobante) then
      raise exception 'El comprobante de pago ya se usó en otro pedido'
        using errcode = 'P0007';
    end if;
  end if;

  -- 7. Tercer bloqueo: el contador (se crea si no existe). El update lo
  -- bloquea y asigna el número.
  insert into public.contadores_pedido (distribuidor_id)
  values (p_distribuidor_id)
  on conflict (distribuidor_id) do nothing;

  update public.contadores_pedido
  set ultimo_numero = ultimo_numero + 1
  where distribuidor_id = p_distribuidor_id
  returning ultimo_numero into v_numero;

  insert into public.pedidos
    (distribuidor_id, numero, cliente_id, creado_por, despacho, direccion_entrega,
     nota_cliente, total_centimos, condicion_pago, metodo_pago, estado_pago,
     saldo_pendiente_centimos, plazo_credito_dias, clave_idempotencia, comprobante_ruta)
  values
    (p_distribuidor_id, v_numero, v_cliente, v_uid, p_despacho, v_direccion,
     p_nota, v_total, p_condicion_pago, p_metodo_pago,
     -- Saldo 0 desde el inicio: no hay nada que cobrar.
     case when v_total = 0 then 'pagado' else 'pendiente' end::public.estado_pago,
     v_total,
     case when p_condicion_pago = 'credito' then v_bodega.plazo_credito_dias end,
     p_clave_idempotencia, v_comprobante)
  returning id into v_pedido;

  insert into public.pedido_items
    (distribuidor_id, pedido_id, presentacion_id, producto_id, nombre_producto,
     nombre_presentacion, factor, cantidad, precio_unitario_centimos, subtotal_centimos)
  select p_distribuidor_id, v_pedido, l.presentacion_id, l.producto_id, l.nombre_producto,
         l.nombre_presentacion, l.factor, l.cantidad, l.precio_unitario_centimos,
         l.subtotal_centimos
  from unnest(v_lineas) as l;

  -- Reserva: sube el comprometido y registra el movimiento, por línea.
  foreach v_linea in array v_lineas loop
    perform privado.aplicar_movimiento_stock(
      v_linea.producto_id, 'reserva', 0, v_linea.cantidad * v_linea.factor, v_pedido, null);
  end loop;

  insert into public.pedido_eventos (distribuidor_id, pedido_id, estado_anterior, estado_nuevo, hecho_por)
  values (p_distribuidor_id, v_pedido, null, 'recibido', v_uid);

  return v_pedido;
end $$;

revoke execute on function
  public.crear_pedido(uuid, jsonb, uuid, public.despacho_pedido, public.condicion_pago,
                      uuid, public.metodo_pago, text, uuid, text)
  from public, anon;

grant execute on function
  public.crear_pedido(uuid, jsonb, uuid, public.despacho_pedido, public.condicion_pago,
                      uuid, public.metodo_pago, text, uuid, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Notificaciones
-- Una fila por persona y aviso. Las crea un trigger sobre pedido_eventos: a
-- cada persona activa de la bodega del pedido, menos a quien hizo el cambio.
-- La persona lee las suyas y las marca como leídas con una función.
-- ---------------------------------------------------------------------------
create table public.notificaciones (
  id uuid primary key default gen_random_uuid(),
  distribuidor_id uuid not null references public.distribuidores (id),
  perfil_id uuid not null references public.perfiles (id) on delete cascade,
  pedido_id uuid,
  titulo text not null check (btrim(titulo) <> ''),
  cuerpo text not null default '',
  leida_en timestamptz,
  creado_en timestamptz not null default now(),
  foreign key (pedido_id, distribuidor_id)
    references public.pedidos (id, distribuidor_id)
);

create index notificaciones_perfil_idx
  on public.notificaciones (distribuidor_id, perfil_id, creado_en desc);
create index notificaciones_pedido_idx on public.notificaciones (pedido_id);

alter table public.notificaciones enable row level security;

revoke all on public.notificaciones from anon, authenticated;
grant select on public.notificaciones to authenticated;

create policy notificaciones_select on public.notificaciones
  for select to authenticated
  using (perfil_id = (select auth.uid()));

create function privado.tg_notificar_evento_pedido() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pedido public.pedidos;
  v_titulo text;
  v_cuerpo text;
begin
  select * into v_pedido from public.pedidos p where p.id = new.pedido_id;
  if v_pedido.id is null then
    return new;
  end if;

  if new.estado_anterior is null then
    v_titulo := 'Pedido #' || v_pedido.numero || ' registrado';
    v_cuerpo := 'Se registró un pedido a nombre de tu negocio.';
  else
    case new.estado_nuevo
      when 'confirmado' then
        v_titulo := 'Pedido #' || v_pedido.numero || ' confirmado';
        v_cuerpo := 'Tu distribuidor confirmó tu pedido.';
      when 'en_camino' then
        v_titulo := 'Pedido #' || v_pedido.numero || ' en camino';
        v_cuerpo := 'Tu pedido salió a reparto.';
      when 'listo_recojo' then
        v_titulo := 'Pedido #' || v_pedido.numero || ' listo para recoger';
        v_cuerpo := 'Ya puedes pasar a recogerlo.';
      when 'entregado' then
        v_titulo := 'Pedido #' || v_pedido.numero || ' entregado';
        v_cuerpo := 'Gracias por tu compra.';
      when 'cancelado' then
        v_titulo := 'Pedido #' || v_pedido.numero || ' cancelado';
        v_cuerpo := coalesce('Motivo: ' || nullif(btrim(new.nota), ''), 'El pedido fue cancelado.');
      else
        v_titulo := 'Pedido #' || v_pedido.numero || ' actualizado';
        v_cuerpo := 'El estado de tu pedido cambió.';
    end case;
  end if;

  insert into public.notificaciones (distribuidor_id, perfil_id, pedido_id, titulo, cuerpo)
  select v_pedido.distribuidor_id, m.perfil_id, v_pedido.id, v_titulo, v_cuerpo
  from public.membresias m
  where m.distribuidor_id = v_pedido.distribuidor_id
    and m.cliente_negocio_id = v_pedido.cliente_id
    and m.rol = 'cliente'
    and m.estado = 'activa'
    and m.perfil_id is distinct from new.hecho_por;

  return new;
end $$;

revoke execute on function privado.tg_notificar_evento_pedido() from public, anon, authenticated;

create trigger pedido_eventos_notificar after insert on public.pedido_eventos
  for each row execute function privado.tg_notificar_evento_pedido();

-- Marca como leídas las notificaciones propias sin leer de un distribuidor:
-- todas, o solo las de p_ids. Devuelve cuántas cambió.
create function public.marcar_notificaciones_leidas(
  p_distribuidor_id uuid,
  p_ids uuid[] default null
) returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_n integer;
begin
  if v_uid is null then
    raise exception 'Se requiere una sesión' using errcode = '42501';
  end if;

  update public.notificaciones n
  set leida_en = now()
  where n.perfil_id = v_uid
    and n.distribuidor_id = p_distribuidor_id
    and n.leida_en is null
    and (p_ids is null or n.id = any (p_ids));

  get diagnostics v_n = row_count;
  return v_n;
end $$;

revoke execute on function public.marcar_notificaciones_leidas(uuid, uuid[]) from public, anon;
grant execute on function public.marcar_notificaciones_leidas(uuid, uuid[]) to authenticated;

alter publication supabase_realtime add table public.notificaciones;

-- ---------------------------------------------------------------------------
-- 6. Usuarios del negocio
-- Las personas con membresía de cliente en la bodega de quien llama, en ese
-- distribuidor. La RLS de perfiles y membresias no deja a un cliente leer a
-- sus compañeros: por eso es una función. Solo devuelve nombre, teléfono,
-- foto, estado y desde cuándo.
-- ---------------------------------------------------------------------------
create function public.usuarios_de_mi_negocio(p_distribuidor_id uuid)
returns table (
  perfil_id uuid,
  nombre text,
  telefono text,
  avatar_ruta text,
  estado public.estado_membresia,
  desde timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_cliente uuid := privado.mi_cliente_en(p_distribuidor_id);
begin
  if v_cliente is null then
    raise exception 'No tiene una bodega en este distribuidor' using errcode = '42501';
  end if;

  return query
  select m.perfil_id, p.nombre, p.telefono, p.avatar_ruta, m.estado, m.creado_en
  from public.membresias m
  join public.perfiles p on p.id = m.perfil_id
  where m.distribuidor_id = p_distribuidor_id
    and m.cliente_negocio_id = v_cliente
    and m.rol = 'cliente'
  order by m.creado_en, m.perfil_id;
end $$;

revoke execute on function public.usuarios_de_mi_negocio(uuid) from public, anon;
grant execute on function public.usuarios_de_mi_negocio(uuid) to authenticated;
