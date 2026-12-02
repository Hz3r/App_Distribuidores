-- Pruebas de la migración 8: imagen de la categoría.
-- Ids del módulo 1: D1 0d01, D2 0d02; A1 00a1 (admin D1), V1 00b1 (vendedor
-- D1), C2 00c2 (cliente D1), A2 00a2 (admin D2).
-- Ids del módulo 2: categorías 0ca1 (D1), 0ca2 (D2).
begin;
\ir soporte/datos_m2.sql

select pruebas.afirma(
  (select imagen_url from public.categorias
    where id = '00000000-0000-0000-0000-000000000ca1') is null,
  '9.1 una categoría empieza sin imagen');

-- 9.2 a 9.4: el admin la pone, la cambia y la quita.
select pruebas.como('00000000-0000-0000-0000-0000000000a1');
do $$
declare
  v_n integer;
begin
  update public.categorias
     set imagen_url = 'https://ejemplo.test/catalogo/d1/categorias/ron.png'
   where id = '00000000-0000-0000-0000-000000000ca1';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 1, '9.2 el admin le pone imagen a su categoría');
end $$;

insert into public.categorias (distribuidor_id, nombre, imagen_url)
values ('00000000-0000-0000-0000-000000000d01', 'Vinos',
        'https://ejemplo.test/catalogo/d1/categorias/vinos.png');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.categorias
                     where nombre = 'Vinos' and imagen_url is not null$q$) = 1,
  '9.3 el admin crea una categoría ya con imagen');

do $$
declare
  v_n integer;
begin
  update public.categorias set imagen_url = null where nombre = 'Vinos';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 1, '9.4 el admin le quita la imagen');
end $$;

-- 9.5: la bodega la lee para mostrarla en la app.
select pruebas.como('00000000-0000-0000-0000-0000000000c2');
select pruebas.afirma(
  (select imagen_url from public.categorias
    where id = '00000000-0000-0000-0000-000000000ca1')
    = 'https://ejemplo.test/catalogo/d1/categorias/ron.png',
  '9.5 el cliente lee la imagen de la categoría');

-- 9.6 a 9.8: nadie más la escribe.
do $$
declare
  v_n integer;
begin
  update public.categorias set imagen_url = 'https://ejemplo.test/x.png';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '9.6 el cliente no cambia la imagen (0 filas)');
end $$;

select pruebas.como('00000000-0000-0000-0000-0000000000b1');
do $$
declare
  v_n integer;
begin
  update public.categorias set imagen_url = 'https://ejemplo.test/x.png';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0, '9.7 el vendedor no cambia la imagen (0 filas)');
end $$;

select pruebas.como('00000000-0000-0000-0000-0000000000a2');
do $$
declare
  v_n integer;
begin
  update public.categorias set imagen_url = 'https://ejemplo.test/x.png'
   where id = '00000000-0000-0000-0000-000000000ca1';
  get diagnostics v_n = row_count;
  perform pruebas.afirma(v_n = 0,
    '9.8 el admin de otro distribuidor no cambia la imagen (0 filas)');
end $$;

select pruebas.como_servicio();
select pruebas.afirma(
  (select imagen_url from public.categorias
    where id = '00000000-0000-0000-0000-000000000ca1')
    = 'https://ejemplo.test/catalogo/d1/categorias/ron.png',
  '9.9 la imagen sigue siendo la que puso el admin');

-- 9.10: lo que ya estaba protegido sigue igual.
select pruebas.como('00000000-0000-0000-0000-0000000000a1');
select pruebas.espera_error(
  $q$update public.categorias
        set distribuidor_id = '00000000-0000-0000-0000-000000000d02'
      where id = '00000000-0000-0000-0000-000000000ca1'$q$,
  '42501', '9.10 el admin sigue sin poder mover una categoría de distribuidor');

rollback;
