-- Migración 8: imagen de la categoría.
-- Las siete migraciones anteriores ya están aplicadas en DEV: no se editan.
--
-- La app del cliente muestra las categorías como recuadros, hasta ahora solo
-- con un icono. Desde el panel, el distribuidor le pone una foto a cada una.
--
-- La imagen se guarda igual que la de un producto: el archivo va al bucket
-- catalogo (lectura pública por URL), en <distribuidor_id>/categorias/, y
-- aquí queda su URL. Las políticas de Storage del módulo 2 ya cubren esa
-- ruta: solo el admin de ese distribuidor escribe en su carpeta.

alter table public.categorias add column imagen_url text;

comment on column public.categorias.imagen_url is
  'URL pública de la foto de la categoría en el bucket catalogo. Nula: la app muestra un icono.';

-- Los permisos de categorias son por columna (módulo 2): sin estos, ni el
-- admin podría guardar la imagen. Quién puede escribir la fila lo siguen
-- decidiendo las políticas categorias_insert y categorias_update (solo el
-- admin del distribuidor).
grant insert (imagen_url) on public.categorias to authenticated;
grant update (imagen_url) on public.categorias to authenticated;
