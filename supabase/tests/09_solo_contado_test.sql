-- Pruebas de la migración 9: productos que solo se venden al contado.
-- Ids del módulo 1: D1 0d01, D2 0d02; bodegas 0b01 (C1), 0b02 (C2, con
-- crédito: límite 100000) en D1; A1 00a1, V1 00b1, C2 00c2, A2 00a2.
-- Ids del módulo 2: P1 0101 "Ron Añejo" (PR1 0201 a 4200; a 4000 en la lista
-- de 0b02), P3 0103 (D2).
-- Los casos corren en orden dentro de una transacción.
begin;
\ir soporte/datos_m3.sql

\set d1 00000000-0000-0000-0000-000000000d01
\set a1 00000000-0000-0000-0000-0000000000a1
\set v1 00000000-0000-0000-0000-0000000000b1
\set c2 00000000-0000-0000-0000-0000000000c2
\set a2 00000000-0000-0000-0000-0000000000a2
\set p1 00000000-0000-0000-0000-000000000101

select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.productos where not acepta_credito$q$) = 0,
  '10.1 todo producto existente acepta crédito');

-- 10.2: un producto nuevo acepta crédito si no se dice otra cosa, y el admin
-- puede crearlo ya como solo contado.
select pruebas.como(:'a1');
insert into public.productos (distribuidor_id, nombre) values (:'d1', 'Pisco Nuevo');
insert into public.productos (distribuidor_id, nombre, acepta_credito)
values (:'d1', 'Cigarros', false);
select pruebas.afirma(
  (select acepta_credito from public.productos where nombre = 'Pisco Nuevo')
  and not (select acepta_credito from public.productos where nombre = 'Cigarros'),
  '10.2 por defecto acepta crédito; el admin puede crearlo solo contado');

-- 10.3 a 10.5: solo el admin del distribuidor lo cambia.
select pruebas.como(:'v1');
do $$
declare
  v_n integer;
begin
  update public.productos set acepta_credito = false
   where id = '00000000-0000-0000-0000-000000000101';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '10.3 el vendedor no lo cambia (0 filas)');
end $$;

select pruebas.como(:'c2');
do $$
declare
  v_n integer;
begin
  update public.productos set acepta_credito = false
   where id = '00000000-0000-0000-0000-000000000101';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '10.4 el cliente no lo cambia (0 filas)');
end $$;

select pruebas.como(:'a2');
do $$
declare
  v_n integer;
begin
  update public.productos set acepta_credito = false
   where id = '00000000-0000-0000-0000-000000000101';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0,
    '10.5 el admin de otro distribuidor no lo cambia (0 filas)');
end $$;

-- 10.6: mientras acepta crédito, la bodega con crédito lo pide a crédito.
select pruebas.como(:'c2');
select public.crear_pedido(
  :'d1',
  '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
  '00000000-0000-0000-0000-00000000ab01',
  p_despacho => 'recojo', p_condicion_pago => 'credito') as pedido_106 \gset
select pruebas.afirma(
  (select condicion_pago = 'credito' and total_centimos = 4000
   from public.pedidos where id = :'pedido_106'),
  '10.6 un producto que acepta crédito se pide a crédito');

-- 10.7: el admin lo deja solo al contado.
select pruebas.como(:'a1');
do $$
declare
  v_n integer;
begin
  update public.productos set acepta_credito = false
   where id = '00000000-0000-0000-0000-000000000101';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 1, '10.7 el admin lo deja solo al contado');
end $$;

-- 10.8: la bodega lo lee (la app deshabilita "Crédito").
select pruebas.como(:'c2');
select pruebas.afirma(
  not (select acepta_credito from public.productos where id = :'p1'),
  '10.8 el cliente lee que el producto es solo contado');

-- 10.9 y 10.10: a crédito se rechaza, nombrando el producto, y no deja nada.
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ab02',
       p_despacho => 'recojo', p_condicion_pago => 'credito')$q$,
  'P0004', '10.9 a crédito, un producto solo contado se rechaza');

do $$
begin
  perform public.crear_pedido(
    '00000000-0000-0000-0000-000000000d01',
    '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
    '00000000-0000-0000-0000-00000000ab02',
    p_despacho => 'recojo', p_condicion_pago => 'credito');
  perform pruebas.afirma(false, '10.10 debió rechazarse');
exception when sqlstate 'P0004' then
  perform pruebas.afirma(sqlerrm = 'Ron Añejo solo se vende al contado',
    '10.10 el mensaje nombra el producto');
end $$;

select pruebas.como_servicio();
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.pedidos
                    where clave_idempotencia = '00000000-0000-0000-0000-00000000ab02'$q$) = 0
  and (select stock_comprometido = 1 from public.productos
        where id = '00000000-0000-0000-0000-000000000101'),
  '10.10 el rechazo no crea pedido ni reserva stock');

-- 10.11: al contado se pide igual que siempre.
select pruebas.como(:'c2');
select public.crear_pedido(
  :'d1',
  '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 2}]',
  '00000000-0000-0000-0000-00000000ab03',
  p_despacho => 'recojo', p_condicion_pago => 'contado') as pedido_1011 \gset
select pruebas.afirma(
  (select condicion_pago = 'contado' and total_centimos = 8000
   from public.pedidos where id = :'pedido_1011'),
  '10.11 al contado, el producto solo contado se pide normal');

-- 10.12: tampoco el admin lo pide a crédito a nombre de la bodega.
select pruebas.como(:'a1');
select pruebas.espera_error(
  $q$select public.crear_pedido('00000000-0000-0000-0000-000000000d01',
       '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
       '00000000-0000-0000-0000-00000000ab04',
       p_despacho => 'recojo', p_condicion_pago => 'credito',
       p_cliente_id => '00000000-0000-0000-0000-000000000b02')$q$,
  'P0004', '10.12 el admin tampoco lo pide a crédito a nombre de la bodega');

-- 10.13: el pedido a crédito hecho antes del cambio sigue igual.
select pruebas.como_servicio();
select pruebas.afirma(
  (select condicion_pago = 'credito' and estado = 'recibido'
   from public.pedidos where id = :'pedido_106'),
  '10.13 el pedido a crédito anterior al cambio no se toca');

-- 10.14: al volver a aceptar crédito, se pide a crédito otra vez.
select pruebas.como(:'a1');
update public.productos set acepta_credito = true where id = :'p1';
select pruebas.como(:'c2');
select pruebas.afirma(
  public.crear_pedido(
    :'d1',
    '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
    '00000000-0000-0000-0000-00000000ab05',
    p_despacho => 'recojo', p_condicion_pago => 'credito') is not null,
  '10.14 al volver a aceptar crédito se pide a crédito');

rollback;
