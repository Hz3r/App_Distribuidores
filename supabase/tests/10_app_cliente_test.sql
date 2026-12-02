-- Pruebas de la migración 10: foto de perfil, direcciones de entrega,
-- comprobante de pago en crear_pedido, notificaciones y usuarios del negocio.
-- Ids del módulo 1: D1 0d01, D2 0d02; bodegas 0b01 (C1), 0b02 (C2, con
-- crédito: límite 100000) en D1; A1 00a1, V1 00b1, C1 00c1, C2 00c2, A2 00a2.
-- Ids del módulo 2: PR1 0201 (a 4200; a 4000 en la lista de 0b02).
-- Aquí se agrega C3 00c3, otra persona de la bodega 0b02.
-- Los casos corren en orden dentro de una transacción.
begin;
\ir soporte/datos_m3.sql

\set d1 00000000-0000-0000-0000-000000000d01
\set a1 00000000-0000-0000-0000-0000000000a1
\set v1 00000000-0000-0000-0000-0000000000b1
\set c1 00000000-0000-0000-0000-0000000000c1
\set c2 00000000-0000-0000-0000-0000000000c2
\set c3 00000000-0000-0000-0000-0000000000c3
\set a2 00000000-0000-0000-0000-0000000000a2
\set b1 00000000-0000-0000-0000-000000000b01
\set b2 00000000-0000-0000-0000-000000000b02
\set items '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]'

select pruebas.como_servicio();
insert into auth.users (id, email, phone, raw_user_meta_data) values
  (:'c3', 'c3@demo.pe', '51900000007', '{"nombre": "Cliente Tres"}');
insert into public.membresias (perfil_id, distribuidor_id, rol, cliente_negocio_id) values
  (:'c3', :'d1', 'cliente', :'b2');

-- ---------------------------------------------------------------------------
-- Foto de perfil
-- ---------------------------------------------------------------------------
select pruebas.como(:'c2');
do $$
declare
  v_n integer;
begin
  update public.perfiles
     set avatar_ruta = '00000000-0000-0000-0000-0000000000c2/foto-1.jpg'
   where id = '00000000-0000-0000-0000-0000000000c2';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 1, '11.1 la persona guarda la ruta de su foto');

  update public.perfiles
     set avatar_ruta = '00000000-0000-0000-0000-0000000000c1/foto-1.jpg'
   where id = '00000000-0000-0000-0000-0000000000c1';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '11.2 nadie cambia la foto de otra persona (0 filas)');
end $$;

select pruebas.espera_error(
  $q$update public.perfiles
        set avatar_ruta = '00000000-0000-0000-0000-0000000000c1/foto-1.jpg'
      where id = '00000000-0000-0000-0000-0000000000c2'$q$,
  '23514', '11.3 la ruta debe estar en la carpeta de la propia persona');
select pruebas.espera_error(
  $q$update public.perfiles set avatar_ruta = 'https://otro.sitio/foto.jpg'
      where id = '00000000-0000-0000-0000-0000000000c2'$q$,
  '23514', '11.4 una URL externa no vale como foto');

insert into storage.objects (bucket_id, name)
values ('avatares', '00000000-0000-0000-0000-0000000000c2/foto-1.jpg');
select pruebas.espera_error(
  $q$insert into storage.objects (bucket_id, name)
     values ('avatares', '00000000-0000-0000-0000-0000000000c1/foto-1.jpg')$q$,
  '42501', '11.5 nadie sube una foto a la carpeta de otra persona');
do $$
declare
  v_n integer;
begin
  delete from storage.objects
   where bucket_id = 'avatares'
     and name = '00000000-0000-0000-0000-0000000000c2/foto-1.jpg';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 1, '11.6 la persona borra su foto');
end $$;

select pruebas.afirma(
  (select public and file_size_limit = 2097152 from storage.buckets where id = 'avatares')
  and (select not public and file_size_limit = 5242880
       from storage.buckets where id = 'comprobantes'),
  '11.7 avatares es público y comprobantes es privado');

-- ---------------------------------------------------------------------------
-- Direcciones de entrega
-- ---------------------------------------------------------------------------
insert into public.direcciones_entrega
  (distribuidor_id, cliente_negocio_id, etiqueta, direccion, referencia)
values (:'d1', :'b2', 'Almacén', 'Jr. Unión 456, Comas', 'Portón verde');
select pruebas.espera_error(
  $q$insert into public.direcciones_entrega
       (id, distribuidor_id, cliente_negocio_id, etiqueta, direccion)
     values (gen_random_uuid(), '00000000-0000-0000-0000-000000000d01',
             '00000000-0000-0000-0000-000000000b02', 'Con id', 'Av. Otra 1')$q$,
  '42501', '11.8 la app no elige el id de la dirección');
-- Un id fijo para el resto de los casos.
select pruebas.como_servicio();
update public.direcciones_entrega set id = '00000000-0000-0000-0000-00000000d101';
select pruebas.como(:'c2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.direcciones_entrega$q$) = 1,
  '11.8b la bodega crea y lee su dirección de entrega');

select pruebas.espera_error(
  $q$insert into public.direcciones_entrega
       (distribuidor_id, cliente_negocio_id, etiqueta, direccion)
     values ('00000000-0000-0000-0000-000000000d01',
             '00000000-0000-0000-0000-000000000b01', 'Ajena', 'Av. Otra 1')$q$,
  '42501', '11.9 no crea direcciones en otra bodega');
select pruebas.espera_error(
  $q$insert into public.direcciones_entrega
       (distribuidor_id, cliente_negocio_id, etiqueta, direccion)
     values ('00000000-0000-0000-0000-000000000d01',
             '00000000-0000-0000-0000-000000000b02', '  ', 'Av. Otra 1')$q$,
  '23514', '11.10 la etiqueta no puede estar vacía');

do $$
declare
  v_n integer;
begin
  update public.direcciones_entrega set referencia = 'Portón azul'
   where id = '00000000-0000-0000-0000-00000000d101';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 1, '11.11 la bodega edita su dirección');
end $$;
select pruebas.espera_error(
  $q$update public.direcciones_entrega
        set cliente_negocio_id = '00000000-0000-0000-0000-000000000b01'
      where id = '00000000-0000-0000-0000-00000000d101'$q$,
  '42501', '11.12 no puede mover la dirección a otra bodega');

select pruebas.como(:'c1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.direcciones_entrega$q$) = 0,
  '11.13 otra bodega no lee esas direcciones');
do $$
declare
  v_n integer;
begin
  delete from public.direcciones_entrega
   where id = '00000000-0000-0000-0000-00000000d101';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '11.14 otra bodega no las borra (0 filas)');
end $$;

select pruebas.como(:'v1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.direcciones_entrega$q$) = 1,
  '11.15 el vendedor del distribuidor las lee');
select pruebas.como(:'a2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.direcciones_entrega$q$) = 0,
  '11.16 el admin de otro distribuidor no las lee');

-- Tope de 10 por bodega: ya hay 1.
select pruebas.como(:'c2');
insert into public.direcciones_entrega (distribuidor_id, cliente_negocio_id, etiqueta, direccion)
select :'d1', :'b2', 'Local ' || n, 'Calle ' || n
from generate_series(2, 10) as n;
select pruebas.espera_error(
  $q$insert into public.direcciones_entrega
       (distribuidor_id, cliente_negocio_id, etiqueta, direccion)
     values ('00000000-0000-0000-0000-000000000d01',
             '00000000-0000-0000-0000-000000000b02', 'Once', 'Calle 11')$q$,
  '22023', '11.17 la bodega no pasa de 10 direcciones');
do $$
declare
  v_n integer;
begin
  delete from public.direcciones_entrega where etiqueta like 'Local %';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 9, '11.18 la bodega borra sus direcciones');
end $$;

-- ---------------------------------------------------------------------------
-- Comprobantes en Storage
-- ---------------------------------------------------------------------------
insert into storage.objects (bucket_id, name) values
  ('comprobantes',
   '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/pago-1.jpg'),
  ('comprobantes',
   '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/pago-2.jpg');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 2,
  '11.19 la bodega sube y lee sus comprobantes');
select pruebas.espera_error(
  $q$insert into storage.objects (bucket_id, name) values
       ('comprobantes',
        '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b01/pago.jpg')$q$,
  '42501', '11.20 no sube comprobantes a la carpeta de otra bodega');
do $$
declare
  v_n integer;
begin
  delete from storage.objects where bucket_id = 'comprobantes';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '11.21 la bodega no borra un comprobante (0 filas)');
  update storage.objects set name = name || '.x' where bucket_id = 'comprobantes';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '11.22 ni lo reemplaza (0 filas)');
end $$;

select pruebas.como(:'c1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 0,
  '11.23 otra bodega no lee esos comprobantes');
select pruebas.como(:'a1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 2,
  '11.24 el admin del distribuidor los lee');
select pruebas.como(:'a2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 0,
  '11.25 el admin de otro distribuidor no los lee');

-- ---------------------------------------------------------------------------
-- crear_pedido: comprobante
-- ---------------------------------------------------------------------------
select pruebas.como(:'c2');
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac01',
       p_despacho => 'recojo', p_condicion_pago => 'contado',
       p_metodo_pago => 'billetera_digital')$q$,
  'P0007', '11.26 al contado con Yape/Plin, sin comprobante se rechaza');
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac01',
       p_despacho => 'recojo', p_condicion_pago => 'contado',
       p_metodo_pago => 'transferencia', p_comprobante_ruta => '   ')$q$,
  'P0007', '11.27 con transferencia tampoco (una ruta en blanco no cuenta)');
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac01',
       p_despacho => 'recojo', p_condicion_pago => 'contado',
       p_metodo_pago => 'billetera_digital',
       p_comprobante_ruta => '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/no-existe.jpg')$q$,
  'P0007', '11.28 un comprobante que no se subió se rechaza');
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac01',
       p_despacho => 'recojo', p_condicion_pago => 'contado',
       p_metodo_pago => 'billetera_digital',
       p_comprobante_ruta => '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b01/pago-1.jpg')$q$,
  'P0007', '11.29 un comprobante de la carpeta de otra bodega se rechaza');

select pruebas.como_servicio();
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.pedidos
                    where clave_idempotencia = '00000000-0000-0000-0000-00000000ac01'$q$) = 0,
  '11.30 los rechazos no crean pedido');

select pruebas.como(:'c2');
select public.crear_pedido(
  :'d1', :'items', '00000000-0000-0000-0000-00000000ac01',
  p_despacho => 'recojo', p_condicion_pago => 'contado',
  p_metodo_pago => 'billetera_digital',
  p_comprobante_ruta => '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/pago-1.jpg')
  as pedido_yape \gset
select pruebas.afirma(
  (select comprobante_ruta = '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/pago-1.jpg'
          and condicion_pago = 'contado' and estado = 'recibido'
   from public.pedidos where id = :'pedido_yape'),
  '11.31 con el comprobante se crea el pedido y guarda la ruta');

select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac02',
       p_despacho => 'recojo', p_condicion_pago => 'contado',
       p_metodo_pago => 'transferencia',
       p_comprobante_ruta => '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/pago-1.jpg')$q$,
  'P0007', '11.32 el mismo comprobante no sirve para otro pedido');

-- Reintento con la misma clave: devuelve el mismo pedido.
select pruebas.afirma(
  public.crear_pedido(
    :'d1', :'items', '00000000-0000-0000-0000-00000000ac01',
    p_despacho => 'recojo', p_condicion_pago => 'contado',
    p_metodo_pago => 'billetera_digital') = :'pedido_yape',
  '11.33 repetir la clave devuelve el mismo pedido');

select public.crear_pedido(
  :'d1', :'items', '00000000-0000-0000-0000-00000000ac03',
  p_despacho => 'recojo', p_condicion_pago => 'contado',
  p_metodo_pago => 'efectivo') as pedido_efectivo \gset
select pruebas.afirma(
  (select comprobante_ruta is null from public.pedidos where id = :'pedido_efectivo'),
  '11.34 al contado en efectivo se crea sin comprobante');

-- A crédito el pedido se envía directo, y si llega un comprobante no se guarda.
select public.crear_pedido(
  :'d1', :'items', '00000000-0000-0000-0000-00000000ac04',
  p_despacho => 'recojo', p_condicion_pago => 'credito',
  p_metodo_pago => 'billetera_digital',
  p_comprobante_ruta => '00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02/pago-2.jpg')
  as pedido_credito \gset
select pruebas.afirma(
  (select condicion_pago = 'credito' and comprobante_ruta is null
   from public.pedidos where id = :'pedido_credito'),
  '11.35 a crédito se crea sin comprobante y no lo guarda');

-- Admin y vendedor piden a nombre de la bodega sin comprobante.
select pruebas.como(:'v1');
select public.crear_pedido(
  :'d1', :'items', '00000000-0000-0000-0000-00000000ac05',
  p_despacho => 'recojo', p_condicion_pago => 'contado',
  p_cliente_id => :'b2', p_metodo_pago => 'transferencia') as pedido_vendedor \gset
select pruebas.afirma(
  (select comprobante_ruta is null and creado_por = :'v1'
   from public.pedidos where id = :'pedido_vendedor'),
  '11.36 el vendedor pide a nombre de la bodega sin comprobante');

-- ---------------------------------------------------------------------------
-- crear_pedido: dirección de entrega
-- ---------------------------------------------------------------------------
select pruebas.como_servicio();
update public.clientes_negocio set direccion = 'Av. Principal 100' where id = :'b2';
insert into public.direcciones_entrega
  (id, distribuidor_id, cliente_negocio_id, etiqueta, direccion)
values ('00000000-0000-0000-0000-00000000d102', :'d1', :'b1', 'Local de C1', 'Av. Ajena 9');

select pruebas.como(:'c2');
select public.crear_pedido(
  :'d1', :'items', '00000000-0000-0000-0000-00000000ac06',
  p_despacho => 'reparto', p_condicion_pago => 'contado',
  p_metodo_pago => 'efectivo',
  p_direccion_entrega_id => '00000000-0000-0000-0000-00000000d101') as pedido_dir \gset
select pruebas.afirma(
  (select direccion_entrega = 'Jr. Unión 456, Comas (Ref.: Portón azul)'
   from public.pedidos where id = :'pedido_dir'),
  '11.37 el pedido copia la dirección elegida con su referencia');

select public.crear_pedido(
  :'d1', :'items', '00000000-0000-0000-0000-00000000ac07',
  p_despacho => 'reparto', p_condicion_pago => 'contado',
  p_metodo_pago => 'efectivo') as pedido_sin_dir \gset
select pruebas.afirma(
  (select direccion_entrega = 'Av. Principal 100'
   from public.pedidos where id = :'pedido_sin_dir'),
  '11.38 sin elegir, copia la dirección del negocio');

select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac08',
       p_despacho => 'reparto', p_condicion_pago => 'contado',
       p_metodo_pago => 'efectivo',
       p_direccion_entrega_id => '00000000-0000-0000-0000-00000000d102')$q$,
  'P0008', '11.39 la dirección de otra bodega se rechaza');
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ac08',
       p_despacho => 'reparto', p_condicion_pago => 'contado',
       p_metodo_pago => 'efectivo',
       p_direccion_entrega_id => gen_random_uuid())$q$,
  'P0008', '11.40 una dirección que no existe se rechaza');

-- ---------------------------------------------------------------------------
-- Notificaciones
-- ---------------------------------------------------------------------------
-- C2 creó 5 pedidos y el vendedor 1, todos de la bodega 0b02: C3 recibe los
-- 6 avisos; C2, solo el del pedido que no hizo.
select pruebas.como_servicio();
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.notificaciones
                    where perfil_id = '00000000-0000-0000-0000-0000000000c3'$q$) = 6
  and pruebas.cuenta($q$select 1 from public.notificaciones
                        where perfil_id = '00000000-0000-0000-0000-0000000000c2'$q$) = 1
  and pruebas.cuenta($q$select 1 from public.notificaciones
                        where perfil_id not in ('00000000-0000-0000-0000-0000000000c2',
                                                '00000000-0000-0000-0000-0000000000c3')$q$) = 0,
  '11.41 un pedido nuevo avisa a las demás personas de la bodega, no a quien lo hizo');
select pruebas.afirma(
  (select titulo = 'Pedido #' || p.numero || ' registrado' and n.pedido_id = p.id
   from public.notificaciones n
   join public.pedidos p on p.id = :'pedido_vendedor'
   where n.perfil_id = :'c2'),
  '11.42 el aviso nombra el pedido');

select pruebas.como(:'a1');
select public.cambiar_estado_pedido(:'pedido_yape', 'confirmado');

select pruebas.como(:'c2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.notificaciones$q$) = 2
  and pruebas.cuenta($q$select 1 from public.notificaciones
                        where titulo like '% confirmado' and leida_en is null$q$) = 1,
  '11.43 al confirmarse el pedido la bodega recibe el aviso y lee solo los suyos');
select pruebas.espera_error(
  $q$update public.notificaciones set leida_en = now()$q$,
  '42501', '11.44 no se escriben notificaciones directamente');
select pruebas.espera_error(
  $q$insert into public.notificaciones (distribuidor_id, perfil_id, titulo)
     values ('00000000-0000-0000-0000-000000000d01',
             '00000000-0000-0000-0000-0000000000c2', 'Falsa')$q$,
  '42501', '11.45 ni se crean');

select pruebas.afirma(
  public.marcar_notificaciones_leidas(
    :'d1',
    (select array_agg(id) from public.notificaciones where titulo like '% confirmado')) = 1
  and pruebas.cuenta($q$select 1 from public.notificaciones where leida_en is null$q$) = 1,
  '11.46 marca como leídas solo las indicadas');
select pruebas.afirma(
  public.marcar_notificaciones_leidas(:'d1') = 1
  and public.marcar_notificaciones_leidas(:'d1') = 0
  and pruebas.cuenta($q$select 1 from public.notificaciones where leida_en is null$q$) = 0,
  '11.47 sin ids marca todas las suyas, una sola vez');

select pruebas.como_servicio();
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.notificaciones
                    where perfil_id = '00000000-0000-0000-0000-0000000000c3'
                      and leida_en is null$q$) = 7,
  '11.48 marcar las propias no toca las de otra persona');

-- La bodega cancela su pedido: el aviso va a la otra persona, con el motivo.
select pruebas.como(:'c2');
select public.cambiar_estado_pedido(:'pedido_efectivo', 'cancelado', 'Me equivoqué');
select pruebas.como_servicio();
select pruebas.afirma(
  (select cuerpo = 'Motivo: Me equivoqué'
   from public.notificaciones
   where perfil_id = :'c3' and pedido_id = :'pedido_efectivo' and titulo like '% cancelado')
  and pruebas.cuenta($q$select 1 from public.notificaciones
                        where perfil_id = '00000000-0000-0000-0000-0000000000c2'
                          and titulo like '% cancelado'$q$) = 0,
  '11.49 cancelar avisa a la otra persona con el motivo, no a quien canceló');

-- Una membresía suspendida no recibe avisos.
update public.membresias set estado = 'suspendida' where perfil_id = :'c3';
select pruebas.como(:'a1');
select public.cambiar_estado_pedido(:'pedido_yape', 'listo_recojo');
select pruebas.como_servicio();
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.notificaciones
                    where perfil_id = '00000000-0000-0000-0000-0000000000c3'
                      and titulo like '% listo para recoger'$q$) = 0
  and pruebas.cuenta($q$select 1 from public.notificaciones
                        where perfil_id = '00000000-0000-0000-0000-0000000000c2'
                          and titulo like '% listo para recoger'$q$) = 1,
  '11.50 una persona suspendida no recibe avisos');

select pruebas.afirma(
  exists (select 1 from pg_publication_tables
          where pubname = 'supabase_realtime' and tablename = 'notificaciones'),
  '11.51 notificaciones está en la publicación de Realtime');

-- ---------------------------------------------------------------------------
-- Usuarios del negocio
-- ---------------------------------------------------------------------------
select pruebas.como(:'c2');
select pruebas.afirma(
  (select count(*) = 2
          and bool_or(perfil_id = :'c2' and nombre = 'Cliente Dos' and estado = 'activa'
                      and avatar_ruta = '00000000-0000-0000-0000-0000000000c2/foto-1.jpg')
          and bool_or(perfil_id = :'c3' and nombre = 'Cliente Tres' and estado = 'suspendida')
   from public.usuarios_de_mi_negocio(:'d1')),
  '11.52 la bodega ve a las personas que entran a su nombre');

select pruebas.como(:'c1');
select pruebas.afirma(
  (select count(*) = 1 and bool_and(perfil_id = :'c1')
   from public.usuarios_de_mi_negocio(:'d1')),
  '11.53 otra bodega solo ve a los suyos');

select pruebas.como(:'a1');
select pruebas.espera_error(
  $q$select * from public.usuarios_de_mi_negocio('00000000-0000-0000-0000-000000000d01')$q$,
  '42501', '11.54 quien no es cliente no usa la función');
select pruebas.como(:'c2');
select pruebas.espera_error(
  $q$select * from public.usuarios_de_mi_negocio('00000000-0000-0000-0000-000000000d02')$q$,
  '42501', '11.55 ni en un distribuidor donde no tiene bodega');
select pruebas.como_anon();
select pruebas.espera_error(
  $q$select * from public.usuarios_de_mi_negocio('00000000-0000-0000-0000-000000000d01')$q$,
  '42501', '11.56 sin sesión no se puede');

select pruebas.como_servicio();
rollback;
