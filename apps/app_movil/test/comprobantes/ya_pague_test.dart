import 'dart:async';
import 'dart:typed_data';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/comprobantes/domain/aviso_pago.dart';
import 'package:app_movil/src/features/comprobantes/presentation/enviar_comprobante_screen.dart';
import 'package:app_movil/src/features/comprobantes/presentation/seccion_pagos_pedido.dart';
import 'package:app_movil/src/shared/elegir_imagen.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../catalogo/montar_cliente.dart';
import '../pedidos/fabricas_linea_tiempo.dart';
import '../soporte/dobles_cliente.dart';
import '../pagos/fabricas_pagos.dart';
import 'dobles_comprobantes.dart';

/// El pedido #1043 de S/ 152.90, entregado y sin pagar.
Pedido pedidoPorPagar({
  EstadoPedido estado = EstadoPedido.entregado,
  MetodoPago? metodo = MetodoPago.billeteraDigital,
  int? saldo,
}) => pedidoConEventos(
  estado: estado,
  metodo: metodo,
  items: [itemPedido('p1-caja', cantidad: 2)],
  eventos: [
    evento(EstadoPedido.recibido, creadoEn: DateTime.utc(2026, 11, 26, 14, 24)),
  ],
).copyWith(saldoPendienteCentimos: saldo ?? 15290);

void main() {
  Future<
    ({
      PedidosRepositorioFijo pedidos,
      AvisosPagoRepositorioFijo avisos,
      ComprobantesRepositorioFijo fotos,
      ElegirImagenFijo elegir,
    })
  >
  montar(
    WidgetTester tester, {
    Pedido? pedido,
    AvisosPagoRepositorioFijo? avisos,
    ComprobantesRepositorioFijo? fotos,
    ElegirImagen? elegirImagen,
    CuentaRepositorioFijo? cuenta,
    double ancho = 390,
  }) async {
    final pedidos = PedidosRepositorioFijo(pedido: pedido ?? pedidoPorPagar());
    final losAvisos = avisos ?? AvisosPagoRepositorioFijo();
    // La subida de la foto y el selector son los mismos del carrito.
    final lasFotos = fotos ?? ComprobantesRepositorioFijo();
    final elegir = ElegirImagenFijo()..imagen = imagenDePrueba();
    await montarCliente(
      tester,
      repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
      pedidosCreados: pedidos,
      avisosPago: losAvisos,
      cuenta: cuenta,
      comprobantes: lasFotos,
      elegirImagen: elegirImagen ?? elegir.call,
      ubicacion: AppRutas.detallePedido('ped-1'),
      ancho: ancho,
    );
    return (
      pedidos: pedidos,
      avisos: losAvisos,
      fotos: lasFotos,
      elegir: elegir,
    );
  }

  /// Lleva a la vista algo del detalle o del formulario y lo toca.
  Future<void> tocar(WidgetTester tester, Finder objetivo) async {
    await tester.ensureVisible(objetivo);
    await tester.pumpAndSettle();
    await tester.tap(objetivo);
    await tester.pumpAndSettle();
  }

  Future<void> verSeccion(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Pagos'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }

  Future<void> abrirYaPague(WidgetTester tester) async {
    await verSeccion(tester);
    await tocar(tester, find.widgetWithText(OutlinedButton, 'Ya pagué'));
    expect(find.byType(EnviarComprobanteScreen), findsOneWidget);
  }

  Future<void> elegirFoto(
    WidgetTester tester, {
    String origen = 'Elegir de la galería',
    String boton = 'Agregar foto',
  }) async {
    await tocar(tester, find.text(boton));
    await tester.tap(find.text(origen));
    await tester.pumpAndSettle();
  }

  Finder campo(String etiqueta) => find.descendant(
    of: find
        .ancestor(of: find.text(etiqueta), matching: find.byType(Column))
        .first,
    matching: find.byType(TextFormField),
  );

  group('en el detalle del pedido', () {
    testWidgets('con saldo por pagar ofrece "Ya pagué"', (tester) async {
      final m = await montar(tester);
      await verSeccion(tester);

      expect(find.widgetWithText(OutlinedButton, 'Ya pagué'), findsOneWidget);
      expect(find.textContaining('¿Ya pagaste por Yape, Plin'), findsOneWidget);
      expect(m.avisos.lecturas, ['ped-1']);
    });

    testWidgets('pagado o cancelado, y sin avisos, no muestra la tarjeta', (
      tester,
    ) async {
      for (final pedido in [
        pedidoPorPagar(saldo: 0),
        pedidoPorPagar(estado: EstadoPedido.cancelado),
      ]) {
        await montar(tester, pedido: pedido);
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, -3000),
          3000,
        );
        await tester.pumpAndSettle();

        expect(find.byType(SeccionPagosPedido), findsOneWidget);
        expect(find.text('Pagos'), findsNothing);
        expect(find.text('Ya pagué'), findsNothing);
      }
    });

    testWidgets('una sola tarjeta "Pagos": el botón, los pagos registrados y '
        'los comprobantes enviados, en ese orden', (tester) async {
      await montar(
        tester,
        cuenta: CuentaRepositorioFijo(
          pagosGuardados: [
            (
              pago: pagoDePrueba('pg-1', monto: 5000, referencia: '777'),
              numeroPedido: 1043,
            ),
          ],
        ),
        avisos: AvisosPagoRepositorioFijo(
          enviados: [
            comprobanteDePrueba(
              'cp-1',
              estado: EstadoComprobante.rechazado,
              motivoRechazo: 'No se ve el monto',
            ),
          ],
        ),
      );
      await verSeccion(tester);
      await tester.ensureVisible(find.text('Comprobantes enviados'));
      await tester.pumpAndSettle();

      // Un solo título, y ya no hay una tarjeta aparte de avisos.
      expect(find.text('Pagos'), findsOneWidget);
      expect(find.text('Aviso de pago'), findsNothing);
      final tarjeta = find.byType(SeccionPagosPedido);
      Finder enTarjeta(Finder f) => find.descendant(of: tarjeta, matching: f);
      expect(enTarjeta(find.text('Ya pagué')), findsOneWidget);
      expect(enTarjeta(find.text('Pagos registrados')), findsOneWidget);
      expect(enTarjeta(find.text('Yape / Plin · Ref. 777')), findsOneWidget);
      expect(enTarjeta(find.text('Comprobantes enviados')), findsOneWidget);
      expect(enTarjeta(find.text('Motivo: No se ve el monto')), findsOneWidget);

      double alto(String texto) => tester.getTopLeft(find.text(texto)).dy;
      expect(alto('Ya pagué'), lessThan(alto('Pagos registrados')));
      expect(
        alto('Pagos registrados'),
        lessThan(alto('Comprobantes enviados')),
      );
    });

    testWidgets('con pagos registrados y nada más, la tarjeta solo los '
        'muestra', (tester) async {
      await montar(
        tester,
        pedido: pedidoPorPagar(saldo: 0),
        cuenta: CuentaRepositorioFijo(
          pagosGuardados: [
            (pago: pagoDePrueba('pg-1', monto: 15290), numeroPedido: 1043),
          ],
        ),
      );
      await verSeccion(tester);

      expect(find.text('Pagos registrados'), findsOneWidget);
      expect(find.text('Comprobantes enviados'), findsNothing);
      expect(find.text('Ya pagué'), findsNothing);
    });

    testWidgets('con un aviso en revisión lo muestra y no deja enviar otro', (
      tester,
    ) async {
      await montar(
        tester,
        avisos: AvisosPagoRepositorioFijo(
          enviados: [comprobanteDePrueba('cp-1', operacion: '00123')],
        ),
      );
      await verSeccion(tester);

      expect(find.text('S/ 152.90 · Yape / Plin'), findsOneWidget);
      expect(find.text('En revisión'), findsOneWidget);
      expect(
        find.text('Enviado: Hoy, 9:40 a.m. · operación 00123'),
        findsOneWidget,
      );
      expect(find.text('Tu distribuidor lo está revisando.'), findsOneWidget);
      expect(find.text('Ya pagué'), findsNothing);
    });

    testWidgets('uno rechazado dice el motivo y deja enviar otro; uno '
        'confirmado no se lista (ya es un pago registrado)', (tester) async {
      await montar(
        tester,
        pedido: pedidoPorPagar(saldo: 5290),
        avisos: AvisosPagoRepositorioFijo(
          enviados: [
            comprobanteDePrueba(
              'cp-2',
              monto: 5290,
              estado: EstadoComprobante.rechazado,
              motivoRechazo: 'No llegó el pago',
            ),
            comprobanteDePrueba(
              'cp-1',
              monto: 10000,
              metodo: MetodoPago.transferencia,
              estado: EstadoComprobante.aprobado,
            ),
          ],
        ),
      );
      await verSeccion(tester);
      await tester.ensureVisible(find.text('Motivo: No llegó el pago'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(OutlinedButton, 'Ya pagué'), findsOneWidget);
      expect(find.text('Rechazado'), findsOneWidget);
      expect(find.text('Motivo: No llegó el pago'), findsOneWidget);
      expect(find.text('S/ 100.00 · Transferencia'), findsNothing);
      expect(find.text('Pago confirmado'), findsNothing);
    });

    testWidgets('con solo comprobantes confirmados no hay lista de '
        'comprobantes; el pago se ve en "Pagos registrados"', (tester) async {
      await montar(
        tester,
        pedido: pedidoPorPagar(saldo: 0),
        cuenta: CuentaRepositorioFijo(
          pagosGuardados: [
            (pago: pagoDePrueba('pg-1', monto: 15290), numeroPedido: 1043),
          ],
        ),
        avisos: AvisosPagoRepositorioFijo(
          enviados: [
            comprobanteDePrueba('cp-1', estado: EstadoComprobante.aprobado),
          ],
        ),
      );
      await verSeccion(tester);

      expect(find.text('Pagos registrados'), findsOneWidget);
      expect(find.text('Comprobantes enviados'), findsNothing);
      expect(find.text('Pago confirmado'), findsNothing);
    });

    testWidgets('si no se pueden leer los avisos, lo dice y deja reintentar', (
      tester,
    ) async {
      final avisos = AvisosPagoRepositorioFijo()..errorLeer = Exception('x');
      await montar(tester, avisos: avisos);
      await verSeccion(tester);

      expect(
        find.text('No pudimos cargar tus avisos de pago.'),
        findsOneWidget,
      );
      expect(find.text('Ya pagué'), findsNothing);

      avisos.errorLeer = null;
      await tocar(tester, find.text('Reintentar'));

      expect(find.widgetWithText(OutlinedButton, 'Ya pagué'), findsOneWidget);
    });

    testWidgets('al deslizar para actualizar se vuelven a leer los avisos', (
      tester,
    ) async {
      final avisos = AvisosPagoRepositorioFijo(
        enviados: [comprobanteDePrueba('cp-1')],
      );
      await montar(tester, avisos: avisos);

      // El distribuidor lo confirmó mientras tanto.
      avisos.enviados = [
        comprobanteDePrueba('cp-1', estado: EstadoComprobante.aprobado),
      ];
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      await verSeccion(tester);

      expect(avisos.lecturas, ['ped-1', 'ped-1']);
      // Ya confirmado, sale de la lista de comprobantes.
      expect(find.text('En revisión'), findsNothing);
      expect(find.text('Comprobantes enviados'), findsNothing);
    });
  });

  group('enviar el comprobante', () {
    testWidgets('propone lo que falta pagar y el método con que pidió', (
      tester,
    ) async {
      await montar(
        tester,
        pedido: pedidoPorPagar(metodo: MetodoPago.transferencia),
      );
      await abrirYaPague(tester);

      expect(find.text('Pedido #1043 · falta pagar S/ 152.90'), findsOneWidget);
      expect(
        find.descendant(
          of: campo('Monto que pagaste (S/)'),
          matching: find.text('152.90'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, 'Transferencia'),
            )
            .selected,
        isTrue,
      );
      // El efectivo no lleva comprobante.
      expect(find.widgetWithText(ChoiceChip, 'Efectivo'), findsNothing);
    });

    testWidgets('exige la foto y un monto que no pase del saldo', (
      tester,
    ) async {
      final m = await montar(tester);
      await abrirYaPague(tester);

      await tocar(tester, find.text('Enviar comprobante'));
      expect(find.text('Agrega la foto del comprobante.'), findsOneWidget);

      await elegirFoto(tester);
      expect(find.text('Agrega la foto del comprobante.'), findsNothing);
      expect(find.text('Cambiar foto'), findsOneWidget);

      await tester.enterText(campo('Monto que pagaste (S/)'), '200');
      await tocar(tester, find.text('Enviar comprobante'));
      expect(find.text('Lo que falta pagar es S/ 152.90.'), findsOneWidget);
      expect(m.fotos.subidas, isEmpty);
      expect(m.avisos.llamadasEnviar, isEmpty);
    });

    testWidgets('sube la foto a la carpeta de la bodega, avisa el pago y '
        'vuelve al pedido con el aviso en revisión', (tester) async {
      final m = await montar(tester);
      await abrirYaPague(tester);

      await elegirFoto(tester, origen: 'Tomar foto');
      await tester.enterText(campo('Monto que pagaste (S/)'), '100');
      await tocar(tester, find.widgetWithText(ChoiceChip, 'Transferencia'));
      await tester.enterText(campo('N.º de operación (opcional)'), '00123');
      await tocar(tester, find.text('Enviar comprobante'));

      expect(m.elegir.origenes, [OrigenImagen.camara]);
      expect(m.fotos.subidas, [
        (
          distribuidorId: 'd1',
          clienteId: 'cn-d1',
          bytes: pngDePrueba.length,
          extension: 'png',
          tipoMime: 'image/png',
        ),
      ]);
      expect(m.avisos.llamadasEnviar, [
        (
          pedidoId: 'ped-1',
          montoCentimos: 10000,
          metodo: MetodoPago.transferencia,
          imagenRuta: m.fotos.ruta,
          numeroOperacion: '00123',
        ),
      ]);

      // De vuelta en el pedido, con el aviso a la vista.
      expect(find.byType(EnviarComprobanteScreen), findsNothing);
      expect(find.text(avisoComprobanteEnviado), findsOneWidget);
      expect(find.text('S/ 100.00 · Transferencia'), findsOneWidget);
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.text('Ya pagué'), findsNothing);
      await dejarPasarAviso(tester);
    });

    testWidgets('mientras envía no deja enviar dos veces', (tester) async {
      final avisos = AvisosPagoRepositorioFijo()
        ..respuestaEnviar = Completer<void>();
      await montar(tester, avisos: avisos);
      await abrirYaPague(tester);
      await elegirFoto(tester);

      await tester.ensureVisible(find.text('Enviar comprobante'));
      await tester.tap(find.text('Enviar comprobante'));
      await tester.pump();
      await tester.pump();

      final boton = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(boton.onPressed, isNull);
      expect(avisos.llamadasEnviar, hasLength(1));

      avisos.respuestaEnviar!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(EnviarComprobanteScreen), findsNothing);
      await dejarPasarAviso(tester);
    });

    testWidgets('si el pedido ya no admite el aviso, lo explica, relee el '
        'pedido y al reintentar no sube la foto otra vez', (tester) async {
      final avisos = AvisosPagoRepositorioFijo()
        ..errorEnviar = const PostgrestException(
          message: 'El pedido ya tiene un comprobante en revisión',
          code: 'P0006',
        );
      final m = await montar(tester, avisos: avisos);
      await abrirYaPague(tester);
      await elegirFoto(tester);
      final lecturasAntes = m.pedidos.llamadasPorId.length;

      await tocar(tester, find.text('Enviar comprobante'));

      expect(
        find.textContaining('Este pedido ya no admite un aviso de pago'),
        findsOneWidget,
      );
      expect(find.byType(EnviarComprobanteScreen), findsOneWidget);

      avisos.errorEnviar = null;
      await tocar(tester, find.text('Enviar comprobante'));

      expect(m.fotos.subidas, hasLength(1));
      expect(avisos.llamadasEnviar, hasLength(2));
      expect(
        avisos.llamadasEnviar.last.imagenRuta,
        avisos.llamadasEnviar.first.imagenRuta,
      );
      expect(find.byType(EnviarComprobanteScreen), findsNothing);
      // De vuelta en el detalle, el pedido se leyó otra vez: había cambiado.
      expect(m.pedidos.llamadasPorId.length, greaterThan(lecturasAntes));
      await dejarPasarAviso(tester);
    });

    testWidgets('si la foto no sube, pide revisar la conexión y no avisa el '
        'pago', (tester) async {
      final fotos = ComprobantesRepositorioFijo()..error = Exception('x');
      final m = await montar(tester, fotos: fotos);
      await abrirYaPague(tester);
      await elegirFoto(tester);

      await tocar(tester, find.text('Enviar comprobante'));

      expect(
        find.textContaining('No pudimos enviar el comprobante'),
        findsOneWidget,
      );
      expect(m.avisos.llamadasEnviar, isEmpty);

      // Al reintentar sube la foto de nuevo.
      fotos.error = null;
      await tocar(tester, find.text('Enviar comprobante'));

      expect(fotos.subidas, hasLength(2));
      expect(m.avisos.llamadasEnviar, hasLength(1));
      await dejarPasarAviso(tester);
    });

    testWidgets('una foto que no sirve o que no se pudo abrir se explica; sin '
        'elegir, no cambia nada', (tester) async {
      // Lo que devuelve el selector en cada intento.
      Future<ImagenElegida?> Function() respuesta = () async => (
        bytes: Uint8List(maxBytesFoto + 1),
        extension: 'jpg',
        tipoMime: 'image/jpeg',
      );
      var veces = 0;
      await montar(
        tester,
        elegirImagen: (_) {
          veces++;
          return respuesta();
        },
      );
      await abrirYaPague(tester);

      await elegirFoto(tester);
      expect(
        find.text('La foto pesa demasiado. Elige otra o tómala de nuevo.'),
        findsOneWidget,
      );
      expect(find.text('Cambiar foto'), findsNothing);

      // Sin permiso para la cámara o la galería.
      respuesta = () async => throw Exception('sin permiso');
      await elegirFoto(tester);
      expect(
        find.textContaining('No pudimos abrir la cámara ni la galería'),
        findsOneWidget,
      );

      // Abre la galería y vuelve sin elegir.
      respuesta = () async => null;
      await elegirFoto(tester);
      expect(find.text('Agregar foto'), findsOneWidget);
      expect(veces, 3);
    });

    testWidgets('en un teléfono angosto todo entra en la pantalla', (
      tester,
    ) async {
      await montar(tester, ancho: 360);
      await verSeccion(tester);
      expect(tester.takeException(), isNull);

      await tocar(tester, find.widgetWithText(OutlinedButton, 'Ya pagué'));
      // El formulario, en el teléfono más angosto.
      tester.view.physicalSize = const Size(320 * 3, 2532);
      await tester.pumpAndSettle();
      await elegirFoto(tester);
      await tester.ensureVisible(find.text('Enviar comprobante'));
      await tester.pumpAndSettle();

      expect(find.text('Cambiar foto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
