-- Migración 12: notificaciones push.
-- Las once migraciones anteriores ya están aplicadas en DEV: no se editan.
--
-- Cuando nace una notificación (migración 10), la base avisa a la Edge
-- Function `enviar-push`, que la manda por Firebase Cloud Messaging a los
-- dispositivos de la persona (`dispositivos_push`).
--
-- La base solo manda el id de la notificación: la función lee con su propia
-- clave la fila y los dispositivos. La dirección de la función y el secreto
-- compartido NO van en esta migración: se guardan en Supabase Vault con los
-- nombres `push_funcion_url` y `push_secreto`. Mientras no existan, o si la
-- base no tiene pg_net o Vault (Postgres local, CI), el trigger no hace nada:
-- las notificaciones dentro de la app funcionan igual.

-- pg_net (peticiones HTTP sin bloquear la transacción). En Supabase está
-- disponible; en el Postgres de las pruebas no, y no hace falta.
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_net') then
    create extension if not exists pg_net;
  end if;
end $$;

-- Pide el push de la notificación nueva. Nunca hace fallar la inserción: si
-- algo sale mal, lo deja como aviso en el log y la notificación queda igual.
create function privado.tg_pedir_push() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secreto text;
begin
  -- Sin dispositivos no hay a quién mandar.
  if not exists (
    select 1 from public.dispositivos_push d where d.perfil_id = new.perfil_id
  ) then
    return new;
  end if;

  -- Sin pg_net o sin Vault (local, CI) no hay push.
  if to_regnamespace('net') is null
     or to_regclass('vault.decrypted_secrets') is null then
    return new;
  end if;

  -- SQL dinámico: así la función se crea aunque esos esquemas no existan.
  execute
    'select (select s.decrypted_secret from vault.decrypted_secrets s where s.name = $1),
            (select s.decrypted_secret from vault.decrypted_secrets s where s.name = $2)'
    into v_url, v_secreto
    using 'push_funcion_url', 'push_secreto';

  if coalesce(btrim(v_url), '') = '' or coalesce(btrim(v_secreto), '') = '' then
    return new;
  end if;

  execute
    'select net.http_post(url := $1, body := $2, headers := $3, timeout_milliseconds := 10000)'
    using btrim(v_url),
          jsonb_build_object('notificacion_id', new.id),
          jsonb_build_object('Content-Type', 'application/json',
                             'x-push-secreto', btrim(v_secreto));

  return new;
exception when others then
  raise warning 'No se pudo pedir el push de la notificación %: %', new.id, sqlerrm;
  return new;
end $$;

revoke execute on function privado.tg_pedir_push() from public, anon, authenticated;

create trigger notificaciones_pedir_push after insert on public.notificaciones
  for each row execute function privado.tg_pedir_push();

-- Al cerrar sesión, la app borra su dispositivo para que el teléfono deje de
-- recibir avisos de esa cuenta. Ya podía borrar los suyos (módulo 1); esta
-- función lo hace por token, sin importar mayúsculas ni espacios, y no falla
-- si el token no existe o es de otra persona. Devuelve cuántos borró.
create function public.quitar_dispositivo(p_token text) returns integer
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

  delete from public.dispositivos_push d
  where d.perfil_id = v_uid and d.token = btrim(p_token);

  get diagnostics v_n = row_count;
  return v_n;
end $$;

revoke execute on function public.quitar_dispositivo(text) from public, anon;
grant execute on function public.quitar_dispositivo(text) to authenticated;
