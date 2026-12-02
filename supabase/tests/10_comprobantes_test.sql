-- Pruebas de la migración 10: comprobantes de pago.
-- Ids del módulo 1: D1 0d01, D2 0d02; bodegas 0b01 (C1), 0b02 (C2, con
-- crédito: límite 100000) en D1; A1 00a1, V1 00b1, R1 00e1, C1 00c1, C2 00c2,
-- A2 00a2.
-- Ids del módulo 2: P1 0101; PR1 0201 (P1 x1, 4200; a 4000 en la lista de
-- 0b02).
-- Los casos corren en orden dentro de una transacción: cada uno parte del
-- estado que dejan los anteriores.
--
-- Ped = pedido de C1 por PR1 x10 al contado (total 42000), confirmado y
-- asignado a R1. Las fotos se "suben" insertando en storage.objects.
begin;
\ir soporte/datos_m3.sql

\set d1 00000000-0000-0000-0000-000000000d01
\set p1 00000000-0000-0000-0000-000000000101
\set a1 00000000-0000-0000-0000-0000000000a1
\set v1 00000000-0000-0000-0000-0000000000b1
\set r1 00000000-0000-0000-0000-0000000000e1
\set c1 00000000-0000-0000-0000-0000000000c1
\set c2 00000000-0000-0000-0000-0000000000c2
\set a2 00000000-0000-0000-0000-0000000000a2
\set pr1x10 '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 10}]'
\set pr1x5 '[{"presentacion_id": "00000000-0000-0000-0000-000000000201", "cantidad": 5}]'
-- Carpetas de cada bodega en el bucket.
\set dir1 00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b01
\set dir2 00000000-0000-0000-0000-000000000d01/00000000-0000-0000-0000-000000000b02

select pruebas.como_servicio();
select privado.aplicar_movimiento_stock(:'p1', 'ingreso', 300, 0, null, 'stock para pruebas');

-- Ped.
select pruebas.como(:'c1');
select public.crear_pedido(:'d1', :'pr1x10', gen_random_uuid(),
                           p_despacho => 'reparto', p_condicion_pago => 'contado') as ped \gset
select pruebas.como(:'a1');
select public.cambiar_estado_pedido(:'ped', 'confirmado');
select public.asignar_repartidor(:'ped', :'r1');

-- 11.1: el bucket es privado y limita tamaño y tipo.
select pruebas.como_servicio();
select pruebas.afirma(
  (select not public and file_size_limit = 5242880
          and allowed_mime_types = '{image/jpeg,image/png,image/webp}'
   from storage.buckets where id = 'comprobantes'),
  '11.1 el bucket comprobantes es privado y acepta solo imágenes de hasta 5 MB');

-- 11.2: la bodega sube a su carpeta y a ninguna otra.
select pruebas.como(:'c1');
insert into storage.objects (bucket_id, name) values
  ('comprobantes', :'dir1' || '/f1.jpg'),
  ('comprobantes', :'dir1' || '/f2.jpg'),
  ('comprobantes', :'dir1' || '/f3.jpg'),
  ('comprobantes', :'dir1' || '/f4.jpg'),
  ('comprobantes', :'dir1' || '/f5.jpg'),
  ('comprobantes', :'dir1' || '/f6.jpg');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 6,
  '11.2 la bodega sube fotos a su carpeta y las lee');
select pruebas.espera_error(
  format($q$insert into storage.objects (bucket_id, name)
            values ('comprobantes', %L)$q$, :'dir2' || '/ajena.jpg'),
  '42501', '11.2 no sube a la carpeta de otra bodega');
select pruebas.espera_error(
  $q$insert into storage.objects (bucket_id, name) values ('comprobantes', 'suelta.jpg')$q$,
  '42501', '11.2 no sube fuera de una carpeta de bodega');
select pruebas.como(:'a1');
select pruebas.espera_error(
  format($q$insert into storage.objects (bucket_id, name)
            values ('comprobantes', %L)$q$, :'dir1' || '/del-admin.jpg'),
  '42501', '11.2 el admin no sube comprobantes');

-- 11.3: quién lee las fotos.
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 6,
  '11.3 el admin lee las fotos de sus bodegas');
select pruebas.como(:'v1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 6,
  '11.3 el vendedor lee las fotos de sus bodegas');
select pruebas.como(:'c2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 0,
  '11.3 otra bodega no las lee');
select pruebas.como(:'r1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 0,
  '11.3 el repartidor no las lee');
select pruebas.como(:'a2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects where bucket_id = 'comprobantes'$q$) = 0,
  '11.3 el admin de otro distribuidor no las lee');

-- 11.4: una foto subida no se cambia ni se borra (ni la bodega ni el admin).
select pruebas.como(:'c1');
update storage.objects set name = name || '.cambiada' where bucket_id = 'comprobantes';
delete from storage.objects where bucket_id = 'comprobantes';
select pruebas.como(:'a1');
update storage.objects set name = name || '.cambiada' where bucket_id = 'comprobantes';
delete from storage.objects where bucket_id = 'comprobantes';
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from storage.objects
                    where bucket_id = 'comprobantes' and name like '%.jpg'$q$) = 6,
  '11.4 nadie cambia ni borra una foto subida');

-- 11.5: la bodega envía el comprobante; el saldo no se mueve hasta aprobarlo.
select pruebas.como(:'c1');
select public.enviar_comprobante_pago(:'ped', 20000, 'billetera_digital',
                                      :'dir1' || '/f1.jpg', '  OP-001  ') as comp1 \gset
select pruebas.afirma(
  (select estado = 'pendiente' and monto_centimos = 20000 and metodo = 'billetera_digital'
          and numero_operacion = 'OP-001'
          and imagen_ruta = :'dir1' || '/f1.jpg'
          and pedido_id = :'ped'
          and cliente_id = '00000000-0000-0000-0000-000000000b01'
          and distribuidor_id = '00000000-0000-0000-0000-000000000d01'
          and enviado_por = '00000000-0000-0000-0000-0000000000c1'
          and pago_id is null and revisado_en is null and revisado_por is null
          and motivo_rechazo is null
   from public.comprobantes_pago where id = :'comp1'),
  '11.5 el comprobante nace pendiente, con el número de operación sin espacios');
select pruebas.afirma(
  (select saldo_pendiente_centimos = 42000 and estado_pago = 'pendiente'
   from public.pedidos where id = :'ped')
  and pruebas.cuenta($q$select 1 from public.pagos$q$) = 0,
  '11.5 enviar el comprobante no mueve el saldo ni crea pagos');

-- 11.6: un solo comprobante en revisión por pedido.
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  'P0006', '11.6 con uno en revisión no se envía otro');

-- 11.7: quién lee el comprobante.
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 1,
  '11.7 la bodega lee su comprobante');
select pruebas.como(:'a1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 1,
  '11.7 el admin lo lee');
select pruebas.como(:'v1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 1,
  '11.7 el vendedor lo lee');
select pruebas.como(:'c2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 0,
  '11.7 otra bodega no lo lee');
select pruebas.como(:'r1');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 0,
  '11.7 el repartidor asignado no lo lee');
select pruebas.como(:'a2');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 0,
  '11.7 el admin de otro distribuidor no lo lee');

-- 11.8: nadie escribe la tabla directamente.
select pruebas.como(:'a1');
select pruebas.espera_error(
  format($q$update public.comprobantes_pago set estado = 'aprobado' where id = %L$q$, :'comp1'),
  '42501', '11.8 el admin no actualiza la tabla a mano');
select pruebas.espera_error(
  format($q$delete from public.comprobantes_pago where id = %L$q$, :'comp1'),
  '42501', '11.8 el admin no borra comprobantes');
select pruebas.como(:'c1');
select pruebas.espera_error(
  format($q$insert into public.comprobantes_pago
              (distribuidor_id, pedido_id, cliente_id, monto_centimos, metodo, imagen_ruta)
            values (%L, %L, '00000000-0000-0000-0000-000000000b01', 100, 'transferencia',
                    'x')$q$, :'d1', :'ped'),
  '42501', '11.8 la bodega no inserta comprobantes a mano');

-- 11.9: quién revisa. La bodega no; otro distribuidor ni lo ve.
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp1'),
  '42501', '11.9 la bodega no aprueba su propio comprobante');
select pruebas.espera_error(
  format($q$select public.rechazar_comprobante_pago(%L, 'no')$q$, :'comp1'),
  '42501', '11.9 la bodega no rechaza comprobantes');
select pruebas.como(:'a2');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp1'),
  'P0002', '11.9 el admin de otro distribuidor no lo encuentra (aprobar)');
select pruebas.espera_error(
  format($q$select public.rechazar_comprobante_pago(%L, 'no')$q$, :'comp1'),
  'P0002', '11.9 el admin de otro distribuidor no lo encuentra (rechazar)');
select pruebas.como(:'r1');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp1'),
  'P0002', '11.9 el repartidor no revisa comprobantes');

-- 11.10: rechazar exige motivo; la bodega lo lee y el saldo no cambia.
select pruebas.como(:'v1');
select pruebas.espera_error(
  format($q$select public.rechazar_comprobante_pago(%L, '   ')$q$, :'comp1'),
  '22023', '11.10 rechazar sin motivo no se acepta');
select public.rechazar_comprobante_pago(:'comp1', '  No llegó el Yape  ');
select pruebas.como(:'c1');
select pruebas.afirma(
  (select estado = 'rechazado' and motivo_rechazo = 'No llegó el Yape'
          and revisado_por = '00000000-0000-0000-0000-0000000000b1'
          and revisado_en is not null and pago_id is null
   from public.comprobantes_pago where id = :'comp1')
  and (select saldo_pendiente_centimos = 42000 from public.pedidos where id = :'ped'),
  '11.10 el vendedor lo rechaza con motivo; la bodega lo ve y el saldo sigue igual');
select pruebas.como(:'a1');
select pruebas.espera_error(
  format($q$select public.rechazar_comprobante_pago(%L, 'otra vez')$q$, :'comp1'),
  'P0006', '11.10 un comprobante rechazado no se vuelve a rechazar');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp1'),
  'P0006', '11.10 un comprobante rechazado no se aprueba');

-- 11.11: datos inválidos al enviar.
select pruebas.como(:'c1');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'efectivo', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  '22023', '11.11 el efectivo no lleva comprobante');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, null, %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  '22023', '11.11 sin método no se envía');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 0, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  '22023', '11.11 el monto debe ser mayor a cero');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 42001, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  '22023', '11.11 el monto no supera el saldo');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L, %L)$q$,
         :'ped', :'dir1' || '/f2.jpg', repeat('9', 61)),
  '22023', '11.11 el número de operación tiene un largo máximo');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/no-existe.jpg'),
  '22023', '11.11 la foto tiene que estar subida');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', null)$q$, :'ped'),
  '22023', '11.11 sin foto no se envía');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f1.jpg'),
  '22023', '11.11 una foto ya usada no sirve para otro comprobante');
-- La foto de otra bodega (subida por C2) tampoco sirve.
select pruebas.como(:'c2');
insert into storage.objects (bucket_id, name) values ('comprobantes', :'dir2' || '/g1.jpg');
select pruebas.como(:'c1');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir2' || '/g1.jpg'),
  '22023', '11.11 la foto tiene que estar en la carpeta de su bodega');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.comprobantes_pago$q$) = 1,
  '11.11 ningún intento inválido dejó un comprobante');

-- 11.12: quién envía. Solo la bodega del pedido.
select pruebas.como(:'c2');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir2' || '/g1.jpg'),
  'P0002', '11.12 otra bodega no encuentra el pedido');
select pruebas.como(:'a1');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  '42501', '11.12 el admin no envía comprobantes: registra el pago');
select pruebas.como(:'r1');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  '42501', '11.12 el repartidor asignado tampoco');
select pruebas.como(:'a2');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f2.jpg'),
  'P0002', '11.12 el admin de otro distribuidor no encuentra el pedido');

-- 11.13: tras el rechazo la bodega envía otro, y el admin lo aprueba: se
-- registra el pago con el método y el número de operación del comprobante.
select pruebas.como(:'c1');
select public.enviar_comprobante_pago(:'ped', 20000, 'billetera_digital',
                                      :'dir1' || '/f2.jpg', 'OP-002') as comp2 \gset
select pruebas.como(:'a1');
select public.aprobar_comprobante_pago(:'comp2') as pago2 \gset
select pruebas.afirma(
  (select estado = 'aprobado' and pago_id = :'pago2'
          and revisado_por = '00000000-0000-0000-0000-0000000000a1'
          and revisado_en is not null and motivo_rechazo is null
   from public.comprobantes_pago where id = :'comp2'),
  '11.13 el comprobante queda aprobado con su pago');
select pruebas.afirma(
  (select pedido_id = :'ped' and monto_centimos = 20000 and metodo = 'billetera_digital'
          and referencia = 'OP-002' and nota = 'Comprobante enviado por la bodega'
          and registrado_por = '00000000-0000-0000-0000-0000000000a1'
          and cliente_id = '00000000-0000-0000-0000-000000000b01'
          and anulado_en is null
   from public.pagos where id = :'pago2')
  and (select saldo_pendiente_centimos = 22000 and estado_pago = 'parcial'
       from public.pedidos where id = :'ped'),
  '11.13 aprobar registra el pago y baja el saldo');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp2'),
  'P0006', '11.13 un comprobante aprobado no se aprueba otra vez');
select pruebas.espera_error(
  format($q$select public.rechazar_comprobante_pago(%L, 'tarde')$q$, :'comp2'),
  'P0006', '11.13 un comprobante aprobado no se rechaza');
select pruebas.afirma(
  pruebas.cuenta($q$select 1 from public.pagos$q$) = 1,
  '11.13 el segundo intento no creó otro pago');

-- 11.14: el vendedor aprueba corrigiendo el monto que escribió la bodega.
select pruebas.como(:'c1');
select public.enviar_comprobante_pago(:'ped', 22000, 'transferencia',
                                      :'dir1' || '/f3.jpg') as comp3 \gset
select pruebas.como(:'v1');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L, 22001)$q$, :'comp3'),
  '22023', '11.14 el monto corregido no supera el saldo');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L, 0)$q$, :'comp3'),
  '22023', '11.14 el monto corregido debe ser mayor a cero');
select pruebas.afirma(
  (select estado = 'pendiente' from public.comprobantes_pago where id = :'comp3')
  and (select saldo_pendiente_centimos = 22000 from public.pedidos where id = :'ped'),
  '11.14 un aprobar fallido deja el comprobante pendiente y el saldo igual');
select public.aprobar_comprobante_pago(:'comp3', 12000) as pago3 \gset
select pruebas.afirma(
  (select monto_centimos = 12000 and metodo = 'transferencia' and referencia is null
          and registrado_por = '00000000-0000-0000-0000-0000000000b1'
   from public.pagos where id = :'pago3')
  and (select estado = 'aprobado' and monto_centimos = 22000 and pago_id = :'pago3'
       from public.comprobantes_pago where id = :'comp3')
  and (select saldo_pendiente_centimos = 10000 from public.pedidos where id = :'ped'),
  '11.14 se cobra el monto corregido; el comprobante conserva lo que dijo la bodega');

-- 11.15: si el admin anula el pago, el saldo vuelve, el comprobante sigue
-- aprobado (es historia) y la bodega puede enviar otro.
select pruebas.como(:'a1');
select public.anular_pago(:'pago3', 'Transferencia devuelta');
select pruebas.afirma(
  (select saldo_pendiente_centimos = 22000 from public.pedidos where id = :'ped')
  and (select estado = 'aprobado' and pago_id = :'pago3'
       from public.comprobantes_pago where id = :'comp3'),
  '11.15 anular el pago devuelve el saldo y no toca el comprobante');
select pruebas.como(:'c1');
select public.enviar_comprobante_pago(:'ped', 22000, 'transferencia',
                                      :'dir1' || '/f4.jpg') as comp4 \gset

-- 11.16: si el saldo bajó por otro lado (el admin cobró en efectivo), el
-- comprobante pendiente por más que el saldo no se aprueba tal cual.
select pruebas.como(:'a1');
select public.registrar_pago(:'ped', 22000, 'efectivo');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp4'),
  '22023', '11.16 no se aprueba por más que el saldo');
select public.rechazar_comprobante_pago(:'comp4', 'Ya pagaste en efectivo');

-- 11.17: un pedido pagado no admite comprobantes.
select pruebas.como(:'c1');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 100, 'transferencia', %L)$q$,
         :'ped', :'dir1' || '/f5.jpg'),
  'P0006', '11.17 un pedido ya pagado no admite comprobantes');

-- 11.18: pedido cancelado. Con un comprobante en revisión el pedido se puede
-- cancelar (no es un pago); después solo queda rechazarlo.
select public.crear_pedido(:'d1', :'pr1x10', gen_random_uuid(),
                           p_despacho => 'reparto', p_condicion_pago => 'contado') as otro \gset
select public.enviar_comprobante_pago(:'otro', 42000, 'billetera_digital',
                                      :'dir1' || '/f5.jpg') as comp5 \gset
select pruebas.como(:'a1');
select public.cambiar_estado_pedido(:'otro', 'cancelado', 'Sin stock');
select pruebas.espera_error(
  format($q$select public.aprobar_comprobante_pago(%L)$q$, :'comp5'),
  'P0006', '11.18 no se aprueba el comprobante de un pedido cancelado');
select pruebas.afirma(
  (select estado = 'pendiente' from public.comprobantes_pago where id = :'comp5'),
  '11.18 el comprobante sigue pendiente tras el intento');
select public.rechazar_comprobante_pago(:'comp5', 'Pedido cancelado: te devolvemos el Yape');
select pruebas.como(:'c1');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 100, 'transferencia', %L)$q$,
         :'otro', :'dir1' || '/f6.jpg'),
  'P0006', '11.18 un pedido cancelado no admite comprobantes');

-- 11.19: también sirve para pagar un pedido a crédito, en partes.
select pruebas.como(:'c2');
select public.crear_pedido(:'d1', :'pr1x5', gen_random_uuid(),
                           p_despacho => 'recojo', p_condicion_pago => 'credito') as cred \gset
insert into storage.objects (bucket_id, name) values ('comprobantes', :'dir2' || '/g2.jpg');
select public.enviar_comprobante_pago(:'cred', 5000, 'transferencia',
                                      :'dir2' || '/g2.jpg', 'TRF-9') as comp6 \gset
select pruebas.como(:'v1');
select public.aprobar_comprobante_pago(:'comp6');
select pruebas.afirma(
  (select total_centimos = 20000 and saldo_pendiente_centimos = 15000
          and estado_pago = 'parcial'
   from public.pedidos where id = :'cred'),
  '11.19 un comprobante parcial baja la deuda de un pedido a crédito');
select pruebas.como(:'c1');
select pruebas.afirma(
  pruebas.cuenta(format($q$select 1 from public.comprobantes_pago where id = %L$q$,
                        :'comp6')) = 0,
  '11.19 la bodega 0b01 no ve el comprobante de la 0b02');

-- 11.20: una bodega desactivada ya no envía (su membresía deja de contar).
select pruebas.como_servicio();
update public.clientes_negocio set activo = false
where id = '00000000-0000-0000-0000-000000000b02';
select pruebas.como(:'c2');
select pruebas.espera_error(
  format($q$insert into storage.objects (bucket_id, name)
            values ('comprobantes', %L)$q$, :'dir2' || '/g3.jpg'),
  '42501', '11.20 una bodega inactiva no sube fotos');
select pruebas.espera_error(
  format($q$select public.enviar_comprobante_pago(%L, 1000, 'transferencia', %L)$q$,
         :'cred', :'dir2' || '/g1.jpg'),
  'P0002', '11.20 una bodega inactiva no envía comprobantes');

-- 11.21: la tabla está en la publicación de Realtime.
select pruebas.como_servicio();
select pruebas.afirma(
  exists (select 1 from pg_publication_tables
          where pubname = 'supabase_realtime' and schemaname = 'public'
            and tablename = 'comprobantes_pago'),
  '11.21 comprobantes_pago se publica por Realtime');

-- 11.22: las tres funciones son solo para authenticated, y la tabla no tiene
-- escritura directa (ni por columna).
select pruebas.afirma(
  not has_function_privilege('anon',
    'public.enviar_comprobante_pago(uuid, bigint, public.metodo_pago, text, text)', 'EXECUTE')
  and not has_function_privilege('anon',
    'public.aprobar_comprobante_pago(uuid, bigint)', 'EXECUTE')
  and not has_function_privilege('anon',
    'public.rechazar_comprobante_pago(uuid, text)', 'EXECUTE'),
  '11.22 anon no ejecuta las funciones de comprobantes');
select pruebas.afirma(
  not has_table_privilege('authenticated', 'public.comprobantes_pago', 'INSERT')
  and not has_table_privilege('authenticated', 'public.comprobantes_pago', 'UPDATE')
  and not has_table_privilege('authenticated', 'public.comprobantes_pago', 'DELETE')
  and not has_any_column_privilege('authenticated', 'public.comprobantes_pago', 'INSERT')
  and not has_any_column_privilege('authenticated', 'public.comprobantes_pago', 'UPDATE'),
  '11.22 authenticated no escribe comprobantes_pago directamente');

rollback;
