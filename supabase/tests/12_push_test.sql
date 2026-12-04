-- Pruebas de la migración 12: notificaciones push.
-- El Postgres de las pruebas no tiene pg_net ni Vault: aquí se simulan con un
-- esquema `net` y otro `vault` mínimos para ver qué pide el trigger.
-- Ids del módulo 1: D1 0d01; bodega 0b02 (C2 00c2); A1 00a1; C1 00c1.
-- Los casos corren en orden dentro de una transacción.
begin;
\ir soporte/datos_m3.sql

\set d1 00000000-0000-0000-0000-000000000d01
\set a1 00000000-0000-0000-0000-0000000000a1
\set c1 00000000-0000-0000-0000-0000000000c1
\set c2 00000000-0000-0000-0000-0000000000c2

-- 12.1: sin pg_net ni Vault, una notificación se crea igual y no pasa nada.
select pruebas.como(:'c2');
select public.registrar_dispositivo('token-c2', 'android');
select pruebas.como_servicio();
insert into public.notificaciones (distribuidor_id, perfil_id, titulo)
values (:'d1', :'c2', 'Sin pg_net');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.notificaciones where titulo = 'Sin pg_net'$q$) = 1,
  '12.1 sin pg_net ni Vault la notificación se crea y el trigger no hace nada');

-- Dobles de pg_net y de Vault.
create schema net;
create table net.llamadas (url text, body jsonb, headers jsonb, timeout_milliseconds integer);
create function net.http_post(
  url text, body jsonb, headers jsonb, timeout_milliseconds integer
) returns bigint
language plpgsql
as $$
begin
  if url = 'https://falla.test' then
    raise exception 'pg_net caído';
  end if;
  insert into net.llamadas values (url, body, headers, timeout_milliseconds);
  return 1;
end $$;
create schema vault;
create table vault.decrypted_secrets (name text, decrypted_secret text);

-- 12.2: con pg_net pero sin los secretos, tampoco pide nada.
insert into public.notificaciones (distribuidor_id, perfil_id, titulo)
values (:'d1', :'c2', 'Sin secretos');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from net.llamadas$q$) = 0,
  '12.2 sin la dirección y el secreto en Vault no se pide el push');

insert into vault.decrypted_secrets values
  ('push_funcion_url', '  https://proyecto.test/functions/v1/enviar-push '),
  ('push_secreto', 'secreto-de-prueba');

-- 12.3: con todo, pide el push con el id de la notificación y el secreto.
insert into public.notificaciones (id, distribuidor_id, perfil_id, titulo)
values ('00000000-0000-0000-0000-00000000f001', :'d1', :'c2', 'Con push');
select pruebas.afirma(
  (select count(*) = 1
          and bool_and(url = 'https://proyecto.test/functions/v1/enviar-push')
          and bool_and(body = '{"notificacion_id": "00000000-0000-0000-0000-00000000f001"}'::jsonb)
          and bool_and(headers ->> 'x-push-secreto' = 'secreto-de-prueba')
          and bool_and(headers ->> 'Content-Type' = 'application/json')
   from net.llamadas),
  '12.3 pide el push con el id de la notificación y el secreto; nada más viaja');

-- 12.4: quien no tiene dispositivos no genera ninguna petición.
insert into public.notificaciones (distribuidor_id, perfil_id, titulo)
values (:'d1', :'c1', 'Sin dispositivo');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from net.llamadas$q$) = 1,
  '12.4 sin dispositivos registrados no se pide el push');

-- 12.5: el aviso de un pedido también lo pide (trigger de la migración 10).
select pruebas.como(:'a1');
select public.crear_pedido(
  :'d1',
  '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 1}]',
  '00000000-0000-0000-0000-00000000ad01',
  p_despacho => 'recojo', p_condicion_pago => 'contado',
  p_cliente_id => '00000000-0000-0000-0000-000000000b02') as pedido_125 \gset
select pruebas.como_servicio();
select pruebas.afirma(
  (select count(*) = 1 from net.llamadas l
   join public.notificaciones n on n.id = (l.body ->> 'notificacion_id')::uuid
   where n.pedido_id = :'pedido_125' and n.perfil_id = :'c2'),
  '12.5 el aviso de un pedido nuevo pide su push');

-- 12.6: si pg_net falla, la notificación se crea igual.
update vault.decrypted_secrets set decrypted_secret = 'https://falla.test'
where name = 'push_funcion_url';
insert into public.notificaciones (distribuidor_id, perfil_id, titulo)
values (:'d1', :'c2', 'Con pg_net caído');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.notificaciones
                    where titulo = 'Con pg_net caído'$q$) = 1,
  '12.6 un fallo al pedir el push no impide crear la notificación');

-- 12.7 a 12.10: quitar_dispositivo.
select pruebas.como(:'c1');
select pruebas.afirma(
  public.quitar_dispositivo('token-c2') = 0,
  '12.7 nadie quita el dispositivo de otra persona');
select pruebas.como(:'c2');
select pruebas.afirma(
  public.quitar_dispositivo('  token-c2 ') = 1
  and public.quitar_dispositivo('token-c2') = 0,
  '12.8 la persona quita su dispositivo, una sola vez');
select pruebas.afirma(
  public.quitar_dispositivo(null) = 0 and public.quitar_dispositivo('no-existe') = 0,
  '12.9 un token nulo o desconocido no falla');
select pruebas.como_anon();
select pruebas.espera_error(
  $q$select public.quitar_dispositivo('token-c2')$q$,
  '42501', '12.10 sin sesión no se puede');

select pruebas.como_servicio();
rollback;
