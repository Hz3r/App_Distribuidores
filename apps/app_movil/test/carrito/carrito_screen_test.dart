import 'dart:async';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/carrito/domain/opciones_pedido.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_screen.dart';
import 'package:app_movil/src/features/carrito/presentation/widgets/tarjeta_entrega_pago.dart';
import 'package:app_movil/src/shared/elegir_imagen.dart';
import 'package:app_movil/src/shared/tema_app.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:app_movil/src/features/pedidos/presentation/envio_pedido.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../catalogo/fabricas.dart';
import '../catalogo/montar_cliente.dart';
import '../pagos/fabricas_pagos.dart' show pedidoConSaldo;
import '../registro/dobles.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';

/// Catálogo de la prueba: "Cerveza Rubia" (caja de S/ 62.90, stock 340),
/// "Cerveza Negra" (caja de S/ 45.00, stock 120) y "Ron" con solo 5.
Catalogo catalogoDelCarrito() => Catalogo(
  distribuidorId: 'd1',
  clienteNegocioId: 'cn-d1',
  categorias: [categoria('c1')],
  productos: [
    producto(
      'p1',
      nombre: 'Cerveza Rubia 630 ml',
      stockFisico: 340 * 12,
      presentaciones: [
        presentacion(
          'p1-caja',
          productoId: 'p1',
          nombre: 'Caja x 12',
          factor: 12,
          precioBase: 6290,
        ),
      ],
    ),
    producto(
      'p2',
      nombre: 'Cerveza Negra 330 ml',
      presentaciones: [
        presentacion(
          'p2-caja',
          productoId: 'p2',
          nombre: 'Caja x 24',
          precioBase: 4500,
        ),
      ],
    ),
    producto(
      'p3',
      nombre: 'Ron Añejo 750 ml',
      stockFisico: 5,
      presentaciones: [
        presentacion(
          'p3-bot',
          productoId: 'p3',
          nombre: 'Botella',
          precioBase: 3990,
        ),
      ],
    ),
  ],
  preciosLista: const {},
);

/// Acceso de una bodega con los datos pedidos.
ControlAccesoFalso accesoDe({
  String? direccion = 'Av. Los Olivos 123, Comas',
  bool credito = false,
  int? limite,
}) {
  final base = bodegaDePrueba();
  final bodega = base.copyWith(
    clienteNegocio: base.clienteNegocio!.copyWith(
      direccion: direccion,
      creditoHabilitado: credito,
      limiteCreditoCentimos: limite,
    ),
  );
  return ControlAccesoFalso(ConAcceso(membresias: [bodega], activa: bodega));
}

void main() {
  late ProviderContainer container;
  late GoRouter router;

  /// Monta el carrito con [lineas] (presentación → cantidad) ya dentro.
  Future<void> montar(
    WidgetTester tester, {
    Map<String, int> lineas = const {},
    ControlAccesoFalso? control,
    CreditoRepositorioFijo? credito,
    CuentaRepositorioFijo? cuenta,
    PedidosRepositorioFijo? pedidos,
    CatalogoRepositorioFijo? catalogos,
    DireccionesRepositorioFijo? direcciones,
    ComprobantesRepositorioFijo? comprobantes,
    ElegirImagenFijo? elegirImagen,
    String ubicacion = AppRutas.carrito,
  }) async {
    final montado = await montarCliente(
      tester,
      repositorio: catalogos ?? CatalogoRepositorioFijo(catalogoDelCarrito()),
      control: control ?? accesoDe(),
      credito: credito,
      cuenta: cuenta,
      pedidosCreados: pedidos,
      direcciones: direcciones,
      comprobantes: comprobantes,
      elegirImagen: elegirImagen?.call,
      ubicacion: AppRutas.catalogo,
    );
    container = montado.container;
    lineas.forEach((id, n) {
      container
          .read(carritoActualProvider.notifier)
          .agregar(id, n, disponible: 1000);
    });
    router = montado.router;
    montado.router.go(ubicacion);
    await tester.pumpAndSettle();
  }

  Finder linea(String presentacionId) =>
      find.byKey(ValueKey('linea-$presentacionId'));

  Finder enLinea(String presentacionId, Finder buscado) =>
      find.descendant(of: linea(presentacionId), matching: buscado);

  int cantidadDe(String id) =>
      container.read(carritoActualProvider).cantidadDe(id);

  FilledButton botonConfirmar(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Confirmar pedido'));

  Future<void> tocar(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('carrito vacío: mensaje y botón al catálogo', (tester) async {
    await montar(tester);

    expect(find.text('Tu carrito está vacío'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Ir al catálogo'), findsOne);
    expect(find.text('Confirmar pedido'), findsNothing);

    await tester.tap(find.text('Ir al catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo'), findsWidgets);
    expect(find.text('Tu carrito está vacío'), findsNothing);
  });

  testWidgets('con dos líneas: nombres, subtotal y total', (tester) async {
    await montar(tester, lineas: {'p1-caja': 1, 'p2-caja': 2});

    expect(find.text('Cerveza Rubia 630 ml'), findsOneWidget);
    expect(find.text('Cerveza Negra 330 ml'), findsOneWidget);
    expect(find.text('Subtotal (3 productos)'), findsOneWidget);
    // 62.90 + 2 × 45.00 = 152.90, en el subtotal y en el total.
    expect(find.text('S/ 152.90'), findsNWidgets(2));
    expect(find.text('Total'), findsOneWidget);
  });

  testWidgets('una sola unidad dice "producto" en singular', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1});

    expect(find.text('Subtotal (1 producto)'), findsOneWidget);
  });

  testWidgets('(+) sube la cantidad y el total', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tester.tap(enLinea('p2-caja', find.byTooltip('Sumar uno')));
    await tester.pumpAndSettle();

    expect(cantidadDe('p2-caja'), 2);
    expect(find.text('Subtotal (2 productos)'), findsOneWidget);
    expect(find.text('S/ 90.00'), findsNWidgets(3)); // línea, subtotal, total
  });

  testWidgets('(+) se deshabilita al llegar a lo disponible', (tester) async {
    await montar(tester, lineas: {'p3-bot': 4});
    final mas = enLinea('p3-bot', find.byTooltip('Sumar uno'));

    await tester.tap(mas);
    await tester.pumpAndSettle();

    expect(cantidadDe('p3-bot'), 5);
    expect(
      tester
          .widget<IconButton>(
            enLinea('p3-bot', find.widgetWithIcon(IconButton, Icons.add)),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('(−) en 1 quita la línea', (tester) async {
    await montar(tester, lineas: {'p1-caja': 1, 'p2-caja': 2});

    await tester.tap(enLinea('p1-caja', find.byTooltip('Restar uno')));
    await tester.pumpAndSettle();

    expect(cantidadDe('p1-caja'), 0);
    expect(linea('p1-caja'), findsNothing);
    expect(linea('p2-caja'), findsOneWidget);

    await tester.tap(enLinea('p2-caja', find.byTooltip('Restar uno')));
    await tester.pumpAndSettle();
    expect(cantidadDe('p2-caja'), 1);
  });

  testWidgets('"Vaciar" pide confirmación y vacía solo al aceptar', (
    tester,
  ) async {
    await montar(tester, lineas: {'p1-caja': 1});

    await tester.tap(find.text('Vaciar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(cantidadDe('p1-caja'), 1);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('Vaciar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vaciar carrito'));
    await tester.pumpAndSettle();
    expect(container.read(carritoActualProvider).lineas, 0);
    expect(find.text('Tu carrito está vacío'), findsOneWidget);
  });

  testWidgets('excede el stock: "Solo quedan N", "Ajustar a N" y confirmar '
      'bloqueado con el motivo', (tester) async {
    await montar(tester, lineas: {'p3-bot': 8});

    expect(find.text('Solo quedan 5'), findsOneWidget);
    expect(find.text('Ajustar a 5'), findsOneWidget);
    expect(botonConfirmar(tester).onPressed, isNull);
    expect(
      find.text('Corrige los productos marcados para continuar.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Ajustar a 5'));
    await tester.pumpAndSettle();

    expect(cantidadDe('p3-bot'), 5);
    expect(find.text('Solo quedan 5'), findsNothing);
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('presentación que ya no está: "Ya no está disponible" y '
      '"Quitar"', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1, 'fantasma': 2});

    expect(find.text('Ya no está disponible'), findsOneWidget);
    expect(botonConfirmar(tester).onPressed, isNull);
    expect(find.text('Subtotal (1 producto)'), findsOneWidget);

    await tester.tap(find.text('Quitar'));
    await tester.pumpAndSettle();

    expect(cantidadDe('fantasma'), 0);
    expect(find.text('Ya no está disponible'), findsNothing);
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('sin crédito habilitado no existe la opción "Crédito"', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    expect(find.text('Contado'), findsOneWidget);
    expect(find.text('Crédito'), findsNothing);
    expect(find.textContaining('Disponible S/'), findsNothing);
  });

  testWidgets('con crédito habilitado muestra el disponible', (tester) async {
    final credito = CreditoRepositorioFijo(18000);
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(credito: true, limite: 50000),
      credito: credito,
    );

    expect(find.text('Crédito'), findsOneWidget);
    expect(find.text('Disponible S/ 320.00'), findsOneWidget);
    expect(credito.lecturas, [(distribuidorId: 'd1', clienteId: 'cn-d1')]);
  });

  testWidgets('con un producto solo contado, "Crédito" se ve pero no se puede '
      'elegir, y vuelve al quitarlo', (tester) async {
    final base = catalogoDelCarrito();
    final catalogo = Catalogo(
      distribuidorId: base.distribuidorId,
      clienteNegocioId: base.clienteNegocioId,
      categorias: base.categorias,
      productos: [
        for (final p in base.productos)
          p.id == 'p3' ? p.copyWith(aceptaCredito: false) : p,
      ],
      preciosLista: base.preciosLista,
    );
    await montar(
      tester,
      lineas: {'p2-caja': 1, 'p3-bot': 1},
      control: accesoDe(credito: true, limite: 500000),
      catalogos: CatalogoRepositorioFijo(catalogo),
    );
    // La bodega había elegido crédito antes de sumar el ron.
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));
    await tester.pumpAndSettle();

    ChoiceChip chip(String texto) =>
        tester.widget(find.widgetWithText(ChoiceChip, texto));

    expect(chip('Crédito').onSelected, isNull);
    expect(chip('Crédito').selected, isFalse);
    expect(chip('Contado').selected, isTrue);
    expect(
      find.text(
        'Ron Añejo 750 ml solo se vende al contado. Para pagar a crédito, '
        'quítalo del carrito.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Disponible S/'), findsNothing);
    // Al contado se puede confirmar.
    expect(botonConfirmar(tester).onPressed, isNotNull);

    container.read(carritoActualProvider.notifier).quitar('p3-bot');
    await tester.pumpAndSettle();

    // Sin el ron vuelve lo que había elegido.
    expect(chip('Crédito').onSelected, isNotNull);
    expect(chip('Crédito').selected, isTrue);
    expect(find.textContaining('solo se vende al contado'), findsNothing);
    expect(find.text('Disponible S/ 5,000.00'), findsOneWidget);
  });

  testWidgets('crédito: el total que supera lo disponible bloquea confirmar', (
    tester,
  ) async {
    await montar(
      tester,
      lineas: {'p1-caja': 1},
      control: accesoDe(credito: true, limite: 5000),
    );

    await tocar(tester, find.text('Crédito'));

    // Bajo el selector y como motivo del botón.
    expect(
      find.text('El total supera tu crédito disponible.'),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: find.byType(TarjetaEntregaPago),
        matching: find.text('El total supera tu crédito disponible.'),
      ),
      findsOneWidget,
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    await tocar(tester, find.text('Contado'));
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('con deuda vencida el crédito aparece bloqueado y no se puede '
      'confirmar a crédito', (tester) async {
    // Hoy es el 26 de noviembre: el #1042 venció el 23.
    final cuenta = CuentaRepositorioFijo(
      pedidos: [
        pedidoConSaldo(
          'ped-1042',
          numero: 1042,
          condicion: CondicionPago.credito,
          total: 20000,
          saldo: 12000,
          venceEn: DateTime(2026, 11, 23),
        ),
      ],
    );
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(credito: true, limite: 500000),
      credito: CreditoRepositorioFijo(12000),
      cuenta: cuenta,
    );

    expect(find.text('Crédito'), findsOneWidget);
    expect(find.text('Bloqueado por deuda vencida'), findsOneWidget);
    expect(find.textContaining('Disponible S/'), findsNothing);

    await tocar(tester, find.text('Crédito'));

    expect(
      find.text('Tienes deuda vencida. Paga para volver a comprar a crédito.'),
      findsOneWidget,
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    await tocar(tester, find.text('Contado'));
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('crédito sin poder consultar la deuda bloquea y deja '
      'reintentar', (tester) async {
    final credito = CreditoRepositorioFijo()..error = Exception('sin red');
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(credito: true, limite: 50000),
      credito: credito,
    );

    await tocar(tester, find.text('Crédito'));

    expect(
      find.text('No pudimos consultar tu crédito. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    credito
      ..error = null
      ..deudaCentimos = 0;
    await tocar(tester, find.text('Reintentar'));
    expect(find.text('Disponible S/ 500.00'), findsOneWidget);
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('reparto muestra la dirección y "Recojo" la oculta', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    expect(find.text('Av. Los Olivos 123, Comas'), findsOneWidget);
    expect(find.text('Cambiar'), findsOneWidget);

    await tocar(tester, find.text('Recojo'));

    expect(find.text('Av. Los Olivos 123, Comas'), findsNothing);
    expect(find.text('Cambiar'), findsNothing);
  });

  testWidgets('reparto sin dirección: muestra el motivo y deshabilita; '
      '"Recojo" habilita', (tester) async {
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(direccion: null),
    );

    expect(
      find.text('Agrega la dirección de tu negocio para pedir con reparto.'),
      findsOneWidget,
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    await tocar(tester, find.text('Recojo'));

    expect(
      find.text('Agrega la dirección de tu negocio para pedir con reparto.'),
      findsNothing,
    );
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('"Cambiar" abre las direcciones; editar la del negocio lleva a '
      'Datos del negocio', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tocar(tester, find.text('Cambiar'));
    expect(find.text('¿A dónde enviamos tu pedido?'), findsOneWidget);
    expect(find.text('Dirección del negocio'), findsOneWidget);

    await tocar(tester, find.text('Editar la dirección del negocio'));

    expect(router.state.matchedLocation, AppRutas.datosNegocio);
    expect(router.state.uri.queryParameters['volver'], 'carrito');
  });

  testWidgets('"Administrar direcciones" lleva a Direcciones de entrega', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tocar(tester, find.text('Cambiar'));
    await tocar(tester, find.text('Administrar direcciones'));

    expect(router.state.matchedLocation, AppRutas.direcciones);
  });

  testWidgets('elegir otra dirección la muestra y viaja con el pedido; se '
      'puede volver a la del negocio', (tester) async {
    final pedidos = PedidosRepositorioFijo();
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      pedidos: pedidos,
      direcciones: DireccionesRepositorioFijo([direccionDePrueba('dir-1')]),
    );

    await tocar(tester, find.text('Cambiar'));
    await tocar(tester, find.text('Almacén'));

    expect(find.text('Almacén: Jr. Unión 456, Comas'), findsOneWidget);
    expect(find.text('Av. Los Olivos 123, Comas'), findsNothing);
    expect(
      container.read(opcionesPedidoActualesProvider).direccion?.id,
      'dir-1',
    );

    await tocar(tester, find.text('Cambiar'));
    await tocar(tester, find.text('Dirección del negocio'));
    expect(find.text('Av. Los Olivos 123, Comas'), findsOneWidget);
    expect(container.read(opcionesPedidoActualesProvider).direccion, isNull);

    await tocar(tester, find.text('Cambiar'));
    await tocar(tester, find.text('Almacén'));
    await tocar(tester, find.text('Confirmar pedido'));

    expect(pedidos.llamadasCrear.single.direccionEntregaId, 'dir-1');
  });

  testWidgets('sin dirección del negocio, una dirección elegida permite '
      'pedir con reparto', (tester) async {
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(direccion: null),
      direcciones: DireccionesRepositorioFijo([direccionDePrueba('dir-1')]),
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    await tocar(tester, find.text('Cambiar'));
    await tocar(tester, find.text('Almacén'));

    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  group('comprobante de pago', () {
    late ComprobantesRepositorioFijo comprobantes;
    late ElegirImagenFijo elegir;
    late PedidosRepositorioFijo pedidos;

    setUp(() {
      comprobantes = ComprobantesRepositorioFijo();
      elegir = ElegirImagenFijo();
      pedidos = PedidosRepositorioFijo();
    });

    Future<void> montarConYape(WidgetTester tester) async {
      await montar(
        tester,
        lineas: {'p2-caja': 1},
        pedidos: pedidos,
        comprobantes: comprobantes,
        elegirImagen: elegir,
      );
      await tocar(tester, find.text('Yape/Plin'));
    }

    const motivo = 'Adjunta el comprobante de tu pago para enviar el pedido.';

    testWidgets('en efectivo no se pide y el pedido se puede confirmar', (
      tester,
    ) async {
      await montar(tester, lineas: {'p2-caja': 1});

      expect(find.text('Comprobante de pago'), findsNothing);
      expect(find.text(motivo), findsNothing);
      expect(botonConfirmar(tester).onPressed, isNotNull);
    });

    testWidgets('con Yape/Plin se pide: sin él no se confirma', (tester) async {
      await montarConYape(tester);

      expect(find.text('Comprobante de pago'), findsOneWidget);
      expect(find.text('Adjuntar comprobante'), findsOneWidget);
      expect(find.text(motivo), findsOneWidget);
      expect(botonConfirmar(tester).onPressed, isNull);
    });

    testWidgets('con transferencia también', (tester) async {
      await montar(tester, lineas: {'p2-caja': 1});
      await tocar(tester, find.text('Transferencia'));

      expect(
        find.textContaining('la foto de tu transferencia'),
        findsOneWidget,
      );
      expect(botonConfirmar(tester).onPressed, isNull);
    });

    testWidgets('al adjuntarlo se sube, se confirma y viaja con el pedido', (
      tester,
    ) async {
      await montarConYape(tester);

      await tocar(tester, find.text('Adjuntar comprobante'));
      await tocar(tester, find.text('Elegir de la galería'));

      expect(elegir.origenes, [OrigenImagen.galeria]);
      expect(comprobantes.subidas.single, (
        distribuidorId: 'd1',
        clienteId: 'cn-d1',
        bytes: 3,
        extension: 'jpg',
        tipoMime: 'image/jpeg',
      ));
      expect(find.text('Comprobante adjunto'), findsOneWidget);
      expect(find.text('Adjuntar comprobante'), findsNothing);
      expect(find.text(motivo), findsNothing);
      expect(botonConfirmar(tester).onPressed, isNotNull);

      await tocar(tester, find.text('Confirmar pedido'));

      final llamada = pedidos.llamadasCrear.single;
      expect(llamada.metodo, MetodoPago.billeteraDigital);
      expect(llamada.comprobanteRuta, 'd1/cn-d1/pago-1.jpg');
    });

    testWidgets('se puede tomar con la cámara', (tester) async {
      await montarConYape(tester);

      await tocar(tester, find.text('Adjuntar comprobante'));
      await tocar(tester, find.text('Tomar foto'));

      expect(elegir.origenes, [OrigenImagen.camara]);
      expect(find.text('Comprobante adjunto'), findsOneWidget);
    });

    testWidgets('quitarlo vuelve a bloquear el pedido', (tester) async {
      await montarConYape(tester);
      await tocar(tester, find.text('Adjuntar comprobante'));
      await tocar(tester, find.text('Elegir de la galería'));

      await tocar(tester, find.byTooltip('Quitar comprobante'));

      expect(find.text('Adjuntar comprobante'), findsOneWidget);
      expect(botonConfirmar(tester).onPressed, isNull);
    });

    testWidgets('si la persona cancela la imagen, no se adjunta nada', (
      tester,
    ) async {
      elegir.imagen = null;
      await montarConYape(tester);

      await tocar(tester, find.text('Adjuntar comprobante'));
      await tocar(tester, find.text('Elegir de la galería'));

      expect(comprobantes.subidas, isEmpty);
      expect(find.text('Adjuntar comprobante'), findsOneWidget);
    });

    testWidgets('si no se puede subir, avisa y sigue sin comprobante', (
      tester,
    ) async {
      comprobantes.error = Exception('sin red');
      await montarConYape(tester);

      await tocar(tester, find.text('Adjuntar comprobante'));
      await tocar(tester, find.text('Elegir de la galería'));

      expect(find.text(avisoComprobanteFallido), findsOneWidget);
      expect(find.text('Adjuntar comprobante'), findsOneWidget);
      expect(botonConfirmar(tester).onPressed, isNull);
      await dejarPasarAviso(tester);
    });

    testWidgets('mientras sube, lo dice', (tester) async {
      comprobantes.respuesta = Completer<void>();
      await montarConYape(tester);

      await tocar(tester, find.text('Adjuntar comprobante'));
      await tester.tap(find.text('Elegir de la galería'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Subiendo comprobante…'), findsOneWidget);

      comprobantes.respuesta!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Comprobante adjunto'), findsOneWidget);
    });

    testWidgets('a crédito no se pide: el pedido se envía directo', (
      tester,
    ) async {
      await montar(
        tester,
        lineas: {'p2-caja': 1},
        pedidos: pedidos,
        control: accesoDe(credito: true, limite: 50000),
      );
      await tocar(tester, find.text('Yape/Plin'));
      expect(find.text('Comprobante de pago'), findsOneWidget);

      await tocar(tester, find.text('Crédito'));

      expect(find.text('Comprobante de pago'), findsNothing);
      expect(
        find.text('A crédito tu pedido se envía directo, sin comprobante.'),
        findsOneWidget,
      );
      expect(botonConfirmar(tester).onPressed, isNotNull);

      await tocar(tester, find.text('Confirmar pedido'));

      final llamada = pedidos.llamadasCrear.single;
      expect(llamada.condicion, CondicionPago.credito);
      expect(llamada.comprobanteRuta, isNull);
    });

    testWidgets('si la base rechaza el comprobante, lo quita y lo dice', (
      tester,
    ) async {
      pedidos.errorCrear = const PostgrestException(
        message: 'El comprobante de pago ya se usó en otro pedido',
        code: 'P0007',
      );
      await montarConYape(tester);
      await tocar(tester, find.text('Adjuntar comprobante'));
      await tocar(tester, find.text('Elegir de la galería'));

      await tocar(tester, find.text('Confirmar pedido'));

      expect(
        find.text(
          'No pudimos usar tu comprobante de pago. Adjúntalo de nuevo.',
        ),
        findsOneWidget,
      );
      expect(find.text('Adjuntar comprobante'), findsOneWidget);
      expect(botonConfirmar(tester).onPressed, isNull);
    });
  });

  testWidgets('el método de pago y la nota quedan en las opciones', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tocar(tester, find.text('Yape/Plin'));
    await tester.enterText(find.byType(TextField), 'Dejar en la puerta');
    await tester.pumpAndSettle();

    final opciones = container.read(opcionesPedidoActualesProvider);
    expect(opciones.metodo, MetodoPago.billeteraDigital);
    expect(opciones.nota, 'Dejar en la puerta');
  });

  testWidgets('la nota no pasa de $largoMaximoNotaEsperado caracteres', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tester.enterText(find.byType(TextField), 'a' * 400);
    await tester.pumpAndSettle();

    expect(
      container.read(opcionesPedidoActualesProvider).nota.length,
      largoMaximoNotaEsperado,
    );
  });

  testWidgets('con el carrito bloqueado los controles están deshabilitados', (
    tester,
  ) async {
    await montar(tester, lineas: {'p3-bot': 8, 'p2-caja': 2});
    container.read(carritoBloqueadoProvider.notifier).fijar(true);
    await tester.pumpAndSettle();

    for (final icono in [Icons.add, Icons.remove]) {
      final botones = find.widgetWithIcon(IconButton, icono);
      expect(botones, findsNWidgets(2));
      for (final boton in tester.widgetList<IconButton>(botones)) {
        expect(boton.onPressed, isNull, reason: '$icono');
      }
    }
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Ajustar a 5'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Vaciar'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('con el carrito bloqueado, "Confirmar pedido" se deshabilita '
      'aunque el carrito sea válido', (tester) async {
    await montar(tester, lineas: {'p2-caja': 2});
    expect(botonConfirmar(tester).onPressed, isNotNull);

    container.read(carritoBloqueadoProvider.notifier).fijar(true);
    await tester.pumpAndSettle();

    expect(botonConfirmar(tester).onPressed, isNull);
  });

  testWidgets('mientras carga el catálogo, "Cargando…" no se pinta como '
      'error y el botón está deshabilitado', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: temaApp(),
          home: const Scaffold(
            body: BotonConfirmarPedido(
              motivoBloqueo: null,
              cargando: true,
              totalCentimos: 0,
            ),
          ),
        ),
      ),
    );

    final texto = tester.widget<Text>(find.text('Cargando…'));
    expect(texto.style?.color, isNot(ColoresApp.error));
    expect(botonConfirmar(tester).onPressed, isNull);
  });

  group('confirmar pedido', () {
    testWidgets('al tocar muestra "Enviando…" y deshabilita; al crear, '
        'navega a "Pedido enviado" con el carrito vacío', (tester) async {
      final pedidos = PedidosRepositorioFijo()
        ..respuestaCrear = Completer<String>();
      await montar(tester, lineas: {'p2-caja': 2}, pedidos: pedidos);

      await tester.tap(find.text('Confirmar pedido'));
      await tester.pump();

      expect(find.text('Enviando…'), findsOneWidget);
      expect(find.text('Confirmar pedido'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Enviando…'),
            )
            .onPressed,
        isNull,
      );

      pedidos.respuestaCrear!.complete('ped-1');
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRutas.pedidoEnviado('ped-1'));
      expect(find.text('¡Pedido enviado!'), findsOneWidget);
      expect(container.read(carritoActualProvider).lineas, 0);
      expect(pedidos.llamadasCrear, hasLength(1));
      expect(pedidos.llamadasCrear.single.items, [
        (presentacionId: 'p2-caja', cantidad: 2),
      ]);
    });

    testWidgets('un doble toque envía una sola vez', (tester) async {
      final pedidos = PedidosRepositorioFijo()
        ..respuestaCrear = Completer<String>();
      await montar(tester, lineas: {'p2-caja': 1}, pedidos: pedidos);

      await tester.tap(find.text('Confirmar pedido'));
      await tester.pump();
      await tester.tap(find.text('Enviando…'), warnIfMissed: false);
      await tester.pump();
      pedidos.respuestaCrear!.complete('ped-1');
      await tester.pumpAndSettle();

      expect(pedidos.llamadasCrear, hasLength(1));
    });

    testWidgets('un rechazo deja un aviso en la pantalla y el carrito '
        'intacto; el aviso se puede cerrar', (tester) async {
      final pedidos = PedidosRepositorioFijo()
        ..errorCrear = PostgrestException(
          message: 'Stock insuficiente de Cerveza Negra 330 ml.',
          code: 'P0001',
        );
      await montar(tester, lineas: {'p2-caja': 2}, pedidos: pedidos);

      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Stock insuficiente de Cerveza Negra 330 ml. Ajusta la cantidad.',
        ),
        findsOneWidget,
      );
      expect(router.state.matchedLocation, AppRutas.carrito);
      expect(cantidadDe('p2-caja'), 2);
      expect(botonConfirmar(tester).onPressed, isNotNull);

      await tester.tap(find.byTooltip('Cerrar aviso'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Stock insuficiente'), findsNothing);
    });

    testWidgets('el aviso se quita al cambiar el carrito', (tester) async {
      final pedidos = PedidosRepositorioFijo()..errorCrear = Exception('x');
      await montar(tester, lineas: {'p2-caja': 2}, pedidos: pedidos);
      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
        ),
        findsOneWidget,
      );

      await tester.tap(enLinea('p2-caja', find.byTooltip('Sumar uno')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Revisa tu conexión'), findsNothing);
    });

    testWidgets('si no se puede comprobar el pedido: carrito bloqueado y '
        '"Comprobar de nuevo"', (tester) async {
      final pedidos = PedidosRepositorioFijo()
        ..errorCrear = Exception('socket')
        ..errorIdPorClave = Exception('sin red');
      await montar(tester, lineas: {'p2-caja': 2}, pedidos: pedidos);

      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();

      expect(
        find.text('No pudimos comprobar si tu pedido se envió.'),
        findsOneWidget,
      );
      expect(find.text('Comprobar de nuevo'), findsOneWidget);
      expect(find.text('Confirmar pedido'), findsNothing);
      expect(container.read(carritoBloqueadoProvider), isTrue);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Vaciar'))
            .onPressed,
        isNull,
      );

      pedidos
        ..errorIdPorClave = null
        ..idExistente = 'ped-9';
      await tester.tap(find.text('Comprobar de nuevo'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRutas.pedidoEnviado('ped-9'));
      expect(container.read(carritoActualProvider).lineas, 0);
      expect(pedidos.llamadasCrear, hasLength(1));
    });

    testWidgets('si el pedido anterior sí se había enviado y el carrito se '
        'editó, la confirmación avisa que los cambios no se incluyeron', (
      tester,
    ) async {
      final pedidos = PedidosRepositorioFijo()
        ..errorCrear = Exception('socket');
      await montar(tester, lineas: {'p2-caja': 1}, pedidos: pedidos);
      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();
      expect(container.read(carritoBloqueadoProvider), isFalse);

      await tester.tap(enLinea('p2-caja', find.byTooltip('Sumar uno')));
      await tester.pumpAndSettle();
      pedidos.idExistente = 'ped-9';
      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRutas.pedidoEnviado('ped-9'));
      expect(router.state.uri.queryParameters['anterior'], '1');
    });

    testWidgets('un pedido normal no lleva el aviso del pedido anterior', (
      tester,
    ) async {
      final pedidos = PedidosRepositorioFijo();
      await montar(tester, lineas: {'p2-caja': 1}, pedidos: pedidos);

      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRutas.pedidoEnviado('ped-1'));
      expect(router.state.uri.queryParameters, isEmpty);
    });

    testWidgets('"Comprobar de nuevo" se deshabilita mientras comprueba', (
      tester,
    ) async {
      final pedidos = PedidosRepositorioFijo()
        ..errorCrear = Exception('socket')
        ..errorIdPorClave = Exception('sin red');
      await montar(tester, lineas: {'p2-caja': 1}, pedidos: pedidos);
      await tester.tap(find.text('Confirmar pedido'));
      await tester.pumpAndSettle();
      expect(container.read(envioPedidoProvider).porComprobar, isTrue);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Comprobar de nuevo'),
            )
            .onPressed,
        isNotNull,
      );

      pedidos
        ..errorIdPorClave = null
        ..idExistente = 'ped-9'
        ..respuestaIdPorClave = Completer<void>();
      await tester.tap(find.text('Comprobar de nuevo'));
      await tester.pump();

      expect(find.text('Comprobar de nuevo'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Comprobando…'),
            )
            .onPressed,
        isNull,
      );

      pedidos.respuestaIdPorClave!.complete();
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, AppRutas.pedidoEnviado('ped-9'));
    });
  });

  testWidgets('el carrito abierto desde el detalle usa la misma pantalla', (
    tester,
  ) async {
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      ubicacion: AppRutas.carritoDesdeDetalle('p2'),
    );

    expect(find.byType(CarritoScreen), findsOneWidget);
    expect(find.text('Cerveza Negra 330 ml'), findsOneWidget);
  });
}

const largoMaximoNotaEsperado = 300;
