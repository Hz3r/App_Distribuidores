import 'package:app_movil/src/features/pedidos/domain/linea_tiempo.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fabricas_linea_tiempo.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 26, 15, 24);
  final t1 = DateTime.utc(2026, 11, 26, 16);
  final t2 = DateTime.utc(2026, 11, 26, 18);
  final t3 = DateTime.utc(2026, 11, 27, 14);

  List<String> titulos(List<PasoPedido> pasos) => [
    for (final p in pasos) p.titulo,
  ];
  List<EstadoPaso> estados(List<PasoPedido> pasos) => [
    for (final p in pasos) p.estado,
  ];

  test('recién creado: Enviado cumplido, Confirmado es el siguiente', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(eventos: [evento(EstadoPedido.recibido, creadoEn: t0)]),
    );

    expect(titulos(pasos), [
      'Enviado',
      'Confirmado por el distribuidor',
      'En camino',
      'Entregado',
    ]);
    expect(estados(pasos), [
      EstadoPaso.cumplido,
      EstadoPaso.siguiente,
      EstadoPaso.pendiente,
      EstadoPaso.pendiente,
    ]);
    expect(pasos.first.fecha, t0);
    expect(pasos[1].fecha, isNull);
  });

  test('"Enviado" usa la fecha del pedido si no hay evento de creación', () {
    final pasos = lineaDeTiempo(pedidoConEventos(creadoEn: t0));

    expect(pasos.first.estado, EstadoPaso.cumplido);
    expect(pasos.first.fecha, t0);
  });

  test('el recojo usa "Listo para recoger" en vez de "En camino"', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(despacho: DespachoPedido.recojo),
    );

    expect(titulos(pasos), [
      'Enviado',
      'Confirmado por el distribuidor',
      'Listo para recoger',
      'Entregado',
    ]);
  });

  test('entregado: todo cumplido, con la fecha de cada evento', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(
        estado: EstadoPedido.entregado,
        eventos: [
          evento(EstadoPedido.recibido, creadoEn: t0),
          evento(
            EstadoPedido.confirmado,
            anterior: EstadoPedido.recibido,
            creadoEn: t1,
          ),
          evento(
            EstadoPedido.enCamino,
            anterior: EstadoPedido.confirmado,
            creadoEn: t2,
          ),
          evento(
            EstadoPedido.entregado,
            anterior: EstadoPedido.enCamino,
            creadoEn: t3,
          ),
        ],
      ),
    );

    expect(estados(pasos), List.filled(4, EstadoPaso.cumplido));
    expect([for (final p in pasos) p.fecha], [t0, t1, t2, t3]);
  });

  test('en camino: el siguiente es "Entregado"', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(
        estado: EstadoPedido.enCamino,
        eventos: [
          evento(EstadoPedido.recibido, creadoEn: t0),
          evento(EstadoPedido.confirmado, creadoEn: t1),
          evento(EstadoPedido.enCamino, creadoEn: t2),
        ],
      ),
    );

    expect(estados(pasos), [
      EstadoPaso.cumplido,
      EstadoPaso.cumplido,
      EstadoPaso.cumplido,
      EstadoPaso.siguiente,
    ]);
  });

  test('cancelado desde recibido: Enviado y Cancelado con el motivo', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(
        estado: EstadoPedido.cancelado,
        motivo: 'Me equivoqué de producto',
        eventos: [
          evento(EstadoPedido.recibido, creadoEn: t0),
          evento(
            EstadoPedido.cancelado,
            anterior: EstadoPedido.recibido,
            creadoEn: t1,
            nota: 'Me equivoqué de producto',
          ),
        ],
      ),
    );

    expect(titulos(pasos), ['Enviado', 'Cancelado']);
    expect(estados(pasos), [EstadoPaso.cumplido, EstadoPaso.cancelado]);
    expect(pasos.last.fecha, t1);
    expect(pasos.last.detalle, 'Me equivoqué de producto');
  });

  test('cancelado tras confirmar: conserva los pasos cumplidos', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(
        estado: EstadoPedido.cancelado,
        motivo: 'Sin stock',
        eventos: [
          evento(EstadoPedido.recibido, creadoEn: t0),
          evento(
            EstadoPedido.confirmado,
            anterior: EstadoPedido.recibido,
            creadoEn: t1,
          ),
          evento(
            EstadoPedido.cancelado,
            anterior: EstadoPedido.confirmado,
            creadoEn: t2,
          ),
        ],
      ),
    );

    expect(titulos(pasos), [
      'Enviado',
      'Confirmado por el distribuidor',
      'Cancelado',
    ]);
    expect(pasos[1].fecha, t1);
    expect(pasos.last.fecha, t2);
  });

  test('los eventos en orden inverso dan las mismas fechas', () {
    final eventos = [
      evento(EstadoPedido.recibido, creadoEn: t0),
      evento(EstadoPedido.confirmado, creadoEn: t1),
      evento(EstadoPedido.enCamino, creadoEn: t2),
    ];
    Pedido con(List<PedidoEvento> e) =>
        pedidoConEventos(estado: EstadoPedido.enCamino, eventos: e);

    final derecho = lineaDeTiempo(con(eventos));
    final inverso = lineaDeTiempo(con(eventos.reversed.toList()));

    expect(
      [for (final p in inverso) p.fecha],
      [for (final p in derecho) p.fecha],
    );
    expect([for (final p in inverso) p.fecha], [t0, t1, t2, null]);
  });

  test('con dos eventos del mismo estado, la fecha es la del primero', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(
        estado: EstadoPedido.confirmado,
        eventos: [
          evento(EstadoPedido.confirmado, creadoEn: t2),
          evento(EstadoPedido.recibido, creadoEn: t0),
          evento(EstadoPedido.confirmado, creadoEn: t1),
        ],
      ),
    );

    expect(pasos[1].fecha, t1);
  });

  test('en camino sin evento "confirmado": Confirmado cumplido sin fecha', () {
    final pasos = lineaDeTiempo(
      pedidoConEventos(
        estado: EstadoPedido.enCamino,
        eventos: [
          evento(EstadoPedido.recibido, creadoEn: t0),
          evento(EstadoPedido.enCamino, creadoEn: t2),
        ],
      ),
    );

    expect(pasos[1].estado, EstadoPaso.cumplido);
    expect(pasos[1].fecha, isNull);
    expect(pasos[2].fecha, t2);
  });
}
