import 'dart:async';

import 'package:app_movil/src/features/carrito/domain/opciones_pedido.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:app_movil/src/features/catalogo/presentation/catalogo_providers.dart';
import 'package:app_movil/src/features/inicio/presentation/inicio_providers.dart';
import 'package:app_movil/src/features/pagos/presentation/cuenta_providers.dart';
import 'package:app_movil/src/features/pedidos/presentation/envio_pedido.dart';
import 'package:app_movil/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/features/sesion/presentation/control_acceso.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../catalogo/fabricas.dart';
import '../catalogo/montar_cliente.dart';
import '../pagos/fabricas_pagos.dart' show pedidoConSaldo;
import '../registro/dobles.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';

/// Catálogo de la prueba: "Cerveza Rubia" a [precio] con stock de [cajas]
/// cajas, y "Cerveza Negra" a S/ 45.00 con stock para 120 cajas, que solo se
/// vende al contado si [negraSoloContado].
Catalogo catalogoCon({
  int precio = 6290,
  int cajas = 340,
  bool negraSoloContado = false,
}) => Catalogo(
  distribuidorId: 'd1',
  clienteNegocioId: 'cn-d1',
  categorias: [categoria('c1')],
  productos: [
    producto(
      'p1',
      nombre: 'Cerveza Rubia 630 ml',
      stockFisico: cajas * 12,
      presentaciones: [
        presentacion(
          'p1-caja',
          productoId: 'p1',
          nombre: 'Caja x 12',
          factor: 12,
          precioBase: precio,
        ),
      ],
    ),
    producto(
      'p2',
      nombre: 'Cerveza Negra 330 ml',
      aceptaCredito: !negraSoloContado,
      presentaciones: [
        presentacion(
          'p2-caja',
          productoId: 'p2',
          nombre: 'Caja x 24',
          precioBase: 4500,
        ),
      ],
    ),
  ],
  preciosLista: const {},
);

PostgrestException error(String codigo, [String mensaje = 'mensaje']) =>
    PostgrestException(message: mensaje, code: codigo);

void main() {
  late ControlAccesoFijo control;
  late ProviderContainer container;
  late CatalogoRepositorioFijo catalogos;
  late PedidosRepositorioFijo pedidos;
  late CreditoRepositorioFijo credito;
  late CuentaRepositorioFijo cuenta;

  /// Bodega de d1 con dirección y, si se pide, crédito.
  Membresia bodega({bool creditoHabilitado = false, int? limite}) {
    final base = bodegaDePrueba();
    return base.copyWith(
      clienteNegocio: base.clienteNegocio!.copyWith(
        direccion: 'Av. Los Olivos 123, Comas',
        creditoHabilitado: creditoHabilitado,
        limiteCreditoCentimos: limite,
      ),
    );
  }

  void montar({Membresia? activa, List<Membresia>? membresias}) {
    final b = activa ?? bodega();
    control = ControlAccesoFijo(
      ConAcceso(membresias: membresias ?? [b], activa: b),
    );
    catalogos = CatalogoRepositorioFijo(catalogoCon());
    pedidos = PedidosRepositorioFijo();
    credito = CreditoRepositorioFijo();
    cuenta = CuentaRepositorioFijo();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        controlAccesoProvider.overrideWith(() => control),
        catalogoRepositorioProvider.overrideWithValue(catalogos),
        pedidosRepositorioProvider.overrideWithValue(pedidos),
        creditoRepositorioProvider.overrideWithValue(credito),
        cuentaRepositorioProvider.overrideWithValue(cuenta),
        relojProvider.overrideWithValue(() => ahoraDePrueba),
        tiempoEsperaEnvioProvider.overrideWithValue(
          const Duration(milliseconds: 20),
        ),
        pedidosResumenRepositorioProvider.overrideWithValue(
          PedidosResumenRepositorioFijo(),
        ),
      ],
    );
    addTearDown(container.dispose);
    // Como la app: el catálogo y el envío tienen quien los escuche.
    container.listen(catalogoProvider, (_, _) {});
    container.listen(envioPedidoProvider, (_, _) {});
    container.listen(carritoActualProvider, (_, _) {});
  }

  void agregar(String id, int cantidad) => container
      .read(carritoActualProvider.notifier)
      .agregar(id, cantidad, disponible: 1000);

  EnvioPedido envio() => container.read(envioPedidoProvider.notifier);
  EstadoEnvio estado() => container.read(envioPedidoProvider);
  bool bloqueado() => container.read(carritoBloqueadoProvider);
  Map<String, int> carrito() =>
      container.read(carritoActualProvider).cantidades;

  setUp(montar);

  test(
    'éxito: devuelve el id, vacía el carrito y reinicia las opciones',
    () async {
      agregar('p1-caja', 2);
      agregar('p2-caja', 1);
      container
          .read(opcionesPedidoActualesProvider.notifier)
          .fijar(
            const OpcionesPedido(
              despacho: DespachoPedido.recojo,
              metodo: MetodoPago.billeteraDigital,
              nota: 'Dejar en la puerta',
              comprobanteRuta: 'd1/cn-d1/pago.jpg',
            ),
          );
      pedidos.idCreado = 'ped-77';

      // 2 × 62.90 + 45.00 = 170.80
      final resultado = await envio().confirmar(totalMostrado: 17080);

      expect(resultado, (id: 'ped-77', eraPendiente: false));
      expect(pedidos.llamadasCrear, hasLength(1));
      final llamada = pedidos.llamadasCrear.single;
      expect(llamada.distribuidorId, 'd1');
      expect(llamada.items, [
        (presentacionId: 'p1-caja', cantidad: 2),
        (presentacionId: 'p2-caja', cantidad: 1),
      ]);
      expect(llamada.despacho, DespachoPedido.recojo);
      expect(llamada.condicion, CondicionPago.contado);
      expect(llamada.metodo, MetodoPago.billeteraDigital);
      expect(llamada.nota, 'Dejar en la puerta');
      expect(llamada.comprobanteRuta, 'd1/cn-d1/pago.jpg');
      expect(llamada.direccionEntregaId, isNull);
      expect(carrito(), isEmpty);
      expect(
        container.read(opcionesPedidoActualesProvider),
        const OpcionesPedido(),
      );
      expect(bloqueado(), isFalse);
      expect(estado().enviando, isFalse);
      expect(estado().porComprobar, isFalse);
      expect(estado().aviso, isNull);
    },
  );

  test('una nota en blanco se envía como null', () async {
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(nota: '   '));

    await envio().confirmar(totalMostrado: 4500);

    expect(pedidos.llamadasCrear.single.nota, isNull);
  });

  test('dos confirmar sin esperar hacen una sola llamada a crear', () async {
    agregar('p2-caja', 1);
    pedidos.respuestaCrear = Completer<String>();

    final primero = envio().confirmar(totalMostrado: 4500);
    final segundo = envio().confirmar(totalMostrado: 4500);

    expect(await segundo, isNull);
    expect(estado().enviando, isTrue);
    expect(bloqueado(), isTrue);
    pedidos.respuestaCrear!.complete('ped-1');
    expect((await primero)?.id, 'ped-1');
    expect(pedidos.llamadasCrear, hasLength(1));
  });

  test(
    'mientras envía, el carrito y las opciones no se pueden cambiar',
    () async {
      agregar('p2-caja', 1);
      pedidos.respuestaCrear = Completer<String>();

      final enviando = envio().confirmar(totalMostrado: 4500);
      agregar('p1-caja', 1);
      container
          .read(opcionesPedidoActualesProvider.notifier)
          .fijar(const OpcionesPedido(nota: 'tarde'));

      expect(carrito(), {'p2-caja': 1});
      expect(container.read(opcionesPedidoActualesProvider).nota, '');
      pedidos.respuestaCrear!.complete('ped-1');
      await enviando;
    },
  );

  test('el reintento tras un rechazo usa la misma clave', () async {
    agregar('p2-caja', 1);
    pedidos.errorCrear = error('22023');

    expect(await envio().confirmar(totalMostrado: 4500), isNull);
    expect(estado().aviso, 'No se pudo enviar el pedido.');
    expect(estado().enviando, isFalse);
    expect(bloqueado(), isFalse);
    expect(carrito(), {'p2-caja': 1});

    pedidos.errorCrear = null;
    expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-1');

    expect(pedidos.llamadasCrear, hasLength(2));
    expect(pedidos.llamadasCrear[1].clave, pedidos.llamadasCrear[0].clave);
  });

  test('cambiar una cantidad entre intentos cambia la clave', () async {
    agregar('p2-caja', 1);
    pedidos.errorCrear = error('22023');
    await envio().confirmar(totalMostrado: 4500);

    agregar('p2-caja', 1);
    await envio().confirmar(totalMostrado: 9000);

    expect(pedidos.llamadasCrear, hasLength(2));
    expect(
      pedidos.llamadasCrear[1].clave,
      isNot(pedidos.llamadasCrear[0].clave),
    );
  });

  test('cambiar la nota entre intentos cambia la clave', () async {
    agregar('p2-caja', 1);
    pedidos.errorCrear = error('22023');
    await envio().confirmar(totalMostrado: 4500);

    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(nota: 'otra'));
    await envio().confirmar(totalMostrado: 4500);

    expect(
      pedidos.llamadasCrear[1].clave,
      isNot(pedidos.llamadasCrear[0].clave),
    );
  });

  test('tras un éxito, el siguiente pedido usa otra clave', () async {
    agregar('p2-caja', 1);
    await envio().confirmar(totalMostrado: 4500);
    agregar('p2-caja', 1);
    await envio().confirmar(totalMostrado: 4500);

    expect(
      pedidos.llamadasCrear[1].clave,
      isNot(pedidos.llamadasCrear[0].clave),
    );
  });

  test(
    'si el catálogo no se puede releer, no envía y avisa de la conexión',
    () async {
      agregar('p2-caja', 1);
      catalogos.error = Exception('sin red');

      expect(await envio().confirmar(totalMostrado: 4500), isNull);

      expect(pedidos.llamadasCrear, isEmpty);
      expect(
        estado().aviso,
        'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
      );
      expect(bloqueado(), isFalse);
      expect(carrito(), {'p2-caja': 1});
    },
  );

  test('catálogo con menos stock: no envía y avisa de los productos', () async {
    agregar('p1-caja', 5);
    catalogos.catalogo = catalogoCon(cajas: 3);

    expect(await envio().confirmar(totalMostrado: 31450), isNull);

    expect(pedidos.llamadasCrear, isEmpty);
    expect(estado().aviso, 'Algunos productos cambiaron. Revisa tu carrito.');
    expect(bloqueado(), isFalse);
    expect(carrito(), {'p1-caja': 5});
  });

  test(
    'un producto que ya no está: no envía y avisa de los productos',
    () async {
      agregar('p2-caja', 1);
      agregar('fantasma', 1);

      expect(await envio().confirmar(totalMostrado: 4500), isNull);

      expect(pedidos.llamadasCrear, isEmpty);
      expect(estado().aviso, 'Algunos productos cambiaron. Revisa tu carrito.');
    },
  );

  test('otro motivo de bloqueo se avisa tal cual', () async {
    // Reparto sin dirección.
    final sinDireccion = bodegaDePrueba();
    montar(activa: sinDireccion);
    agregar('p2-caja', 1);

    expect(await envio().confirmar(totalMostrado: 4500), isNull);

    expect(pedidos.llamadasCrear, isEmpty);
    expect(
      estado().aviso,
      'Agrega la dirección de tu negocio para pedir con reparto.',
    );
  });

  test('crédito: usa la deuda actual para decidir', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 10000));
    credito.deudaCentimos = 8000;
    agregar('p2-caja', 1); // S/ 45.00 contra S/ 20.00 disponibles
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));

    expect(await envio().confirmar(totalMostrado: 4500), isNull);

    expect(pedidos.llamadasCrear, isEmpty);
    expect(estado().aviso, 'El total supera tu crédito disponible.');
    expect(credito.lecturas, [(distribuidorId: 'd1', clienteId: 'cn-d1')]);
  });

  test('crédito con deuda vencida: no envía y avisa del bloqueo', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    // Hoy es el 26 de noviembre: el #1042 venció el 23.
    cuenta.pedidos = [
      pedidoConSaldo(
        'ped-1042',
        numero: 1042,
        condicion: CondicionPago.credito,
        total: 20000,
        venceEn: DateTime(2026, 11, 23),
      ),
    ];
    credito.deudaCentimos = 20000;
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));

    expect(await envio().confirmar(totalMostrado: 4500), isNull);

    expect(pedidos.llamadasCrear, isEmpty);
    expect(
      estado().aviso,
      'Tienes deuda vencida. Paga para volver a comprar a crédito.',
    );
  });

  test('crédito con deuda vencida pero al contado: envía', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    cuenta.pedidos = [
      pedidoConSaldo(
        'ped-1042',
        numero: 1042,
        condicion: CondicionPago.credito,
        total: 20000,
        venceEn: DateTime(2026, 11, 23),
      ),
    ];
    agregar('p2-caja', 1);

    expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-1');
  });

  test('crédito: si no se puede leer el estado de cuenta, sigue como antes '
      '(la base decide)', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    cuenta.errorPedidos = Exception('sin red');
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));

    expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-1');
    expect(pedidos.llamadasCrear.single.condicion, CondicionPago.credito);
  });

  test('crédito dentro del límite: envía a crédito', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));

    expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-1');

    expect(pedidos.llamadasCrear.single.condicion, CondicionPago.credito);
  });

  test('crédito con un producto que ya se veía solo contado: envía al '
      'contado, como lo muestra el carrito', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    catalogos.catalogo = catalogoCon(negraSoloContado: true);
    // El catálogo que la bodega tiene a la vista ya trae el cambio.
    container.invalidate(catalogoProvider);
    await container.read(catalogoProvider.future);
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));

    expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-1');

    expect(pedidos.llamadasCrear.single.condicion, CondicionPago.contado);
  });

  test('crédito y el producto pasa a solo contado al confirmar: no envía y '
      'lo explica', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    await container.read(catalogoProvider.future);
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));
    // El distribuidor lo cambió mientras la bodega veía "Crédito" elegido.
    catalogos.catalogo = catalogoCon(negraSoloContado: true);

    expect(await envio().confirmar(totalMostrado: 4500), isNull);

    expect(pedidos.llamadasCrear, isEmpty);
    expect(
      estado().aviso,
      'Cerveza Negra 330 ml solo se vende al contado. Elige Contado o '
      'quítalo del carrito.',
    );
    expect(carrito(), {'p2-caja': 1});
  });

  test('P0004 por solo contado: avisa con el producto y recarga el '
      'catálogo', () async {
    montar(activa: bodega(creditoHabilitado: true, limite: 100000));
    await container.read(catalogoProvider.future);
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));
    pedidos.errorCrear = error(
      'P0004',
      'Cerveza Negra 330 ml solo se vende al contado',
    );
    final cargasAntes = catalogos.cargas;

    expect(await envio().confirmar(totalMostrado: 4500), isNull);
    await container.read(catalogoProvider.future);

    expect(
      estado().aviso,
      'Cerveza Negra 330 ml solo se vende al contado. Elige Contado o '
      'quítalo del carrito.',
    );
    expect(carrito(), {'p2-caja': 1});
    // La relectura de confirmar y la que sigue al rechazo.
    expect(catalogos.cargas, cargasAntes + 2);
  });

  test('si la bodega perdió el crédito, envía al contado', () async {
    agregar('p2-caja', 1);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido(condicion: CondicionPago.credito));

    await envio().confirmar(totalMostrado: 4500);

    expect(pedidos.llamadasCrear.single.condicion, CondicionPago.contado);
    expect(credito.lecturas, isEmpty);
  });

  test('con otro precio no envía y avisa el total nuevo; el siguiente toque '
      'con ese total sí envía', () async {
    agregar('p1-caja', 2);
    catalogos.catalogo = catalogoCon(precio: 7000);

    expect(await envio().confirmar(totalMostrado: 12580), isNull);

    expect(pedidos.llamadasCrear, isEmpty);
    expect(
      estado().aviso,
      'Los precios cambiaron. El total ahora es S/ 140.00. Confirma de nuevo.',
    );
    expect(bloqueado(), isFalse);
    expect(carrito(), {'p1-caja': 2});

    expect((await envio().confirmar(totalMostrado: 14000))?.id, 'ped-1');
    expect(pedidos.llamadasCrear, hasLength(1));
  });

  test('P0001 conserva el carrito, avisa y recarga el catálogo', () async {
    agregar('p1-caja', 2);
    pedidos.errorCrear = error('P0001', 'Stock insuficiente de Cerveza Rubia.');
    await container.read(catalogoProvider.future);
    final cargasAntes = catalogos.cargas;

    expect(await envio().confirmar(totalMostrado: 12580), isNull);
    await container.read(catalogoProvider.future);

    expect(
      estado().aviso,
      'Stock insuficiente de Cerveza Rubia. Ajusta la cantidad.',
    );
    expect(carrito(), {'p1-caja': 2});
    expect(bloqueado(), isFalse);
    // Una relectura antes de enviar y otra por el fallo.
    expect(catalogos.cargas, cargasAntes + 2);
  });

  test('P0002 también recarga el catálogo; P0003 no', () async {
    agregar('p2-caja', 1);
    await container.read(catalogoProvider.future);

    pedidos.errorCrear = error('P0003');
    await envio().confirmar(totalMostrado: 4500);
    await container.read(catalogoProvider.future);
    final tras003 = catalogos.cargas;
    expect(
      estado().aviso,
      'Tu distribuidor no está recibiendo pedidos por ahora.',
    );

    pedidos.errorCrear = error('P0002');
    await envio().confirmar(totalMostrado: 4500);
    await container.read(catalogoProvider.future);
    expect(catalogos.cargas, tras003 + 2);
  });

  test('descartarAviso limpia el aviso', () async {
    agregar('p2-caja', 1);
    pedidos.errorCrear = error('42501');
    await envio().confirmar(totalMostrado: 4500);
    expect(estado().aviso, isNotNull);

    envio().descartarAviso();

    expect(estado().aviso, isNull);
  });

  test('el éxito invalida el catálogo y el resumen de compras', () async {
    agregar('p2-caja', 1);
    await container.read(catalogoProvider.future);
    final resumenes = <Object?>[];
    container.listen(resumenComprasProvider, (_, siguiente) {
      resumenes.add(siguiente);
    });
    await container.read(resumenComprasProvider.future);
    final cargas = catalogos.cargas;
    resumenes.clear();

    await envio().confirmar(totalMostrado: 4500);
    await container.read(catalogoProvider.future);
    await container.read(resumenComprasProvider.future);

    // Una relectura antes de enviar y otra al invalidar.
    expect(catalogos.cargas, cargas + 2);
    expect(resumenes, isNotEmpty);
  });

  group('fallo ambiguo', () {
    setUp(() {
      agregar('p2-caja', 1);
      pedidos.errorCrear = Exception('socket');
    });

    test('con el pedido existente por su clave, es un éxito', () async {
      pedidos.idExistente = 'ped-9';

      expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-9');

      expect(pedidos.llamadasIdPorClave, hasLength(1));
      expect(pedidos.llamadasIdPorClave.single.distribuidorId, 'd1');
      expect(pedidos.llamadasIdPorClave.single.clienteId, 'cn-d1');
      expect(
        pedidos.llamadasIdPorClave.single.clave,
        pedidos.llamadasCrear.single.clave,
      );
      expect(carrito(), isEmpty);
      expect(bloqueado(), isFalse);
      expect(estado().porComprobar, isFalse);
    });

    test('sin pedido: avisa de la conexión y el carrito sigue editable', () async {
      pedidos.idExistente = null;

      expect(await envio().confirmar(totalMostrado: 4500), isNull);

      expect(
        estado().aviso,
        'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
      );
      expect(estado().porComprobar, isFalse);
      expect(bloqueado(), isFalse);
      expect(carrito(), {'p2-caja': 1});
      agregar('p2-caja', 1);
      expect(carrito(), {'p2-caja': 2});
    });

    test('con el pedido existente y el mismo carrito, no era una edición '
        'posterior', () async {
      pedidos.idExistente = 'ped-9';

      final resultado = await envio().confirmar(totalMostrado: 4500);

      expect(resultado, (id: 'ped-9', eraPendiente: false));
    });

    test('con el carrito editado y el pedido anterior sí creado, avisa que '
        'era el pendiente', () async {
      await envio().confirmar(totalMostrado: 4500);
      agregar('p2-caja', 1);
      pedidos.errorCrear = null;
      pedidos.idExistente = 'ped-9';

      final resultado = await envio().confirmar(totalMostrado: 9000);

      expect(resultado, (id: 'ped-9', eraPendiente: true));
      expect(carrito(), isEmpty);
    });

    test('sin pedido, el reintento usa la misma clave', () async {
      await envio().confirmar(totalMostrado: 4500);
      pedidos.errorCrear = null;

      await envio().confirmar(totalMostrado: 4500);

      expect(pedidos.llamadasCrear[1].clave, pedidos.llamadasCrear[0].clave);
    });

    test(
      'ambiguo sin pedido: con el carrito igual, reutiliza la clave sin '
      'buscar de nuevo; con el carrito editado, busca antes la clave vieja',
      () async {
        await envio().confirmar(totalMostrado: 4500);
        expect(pedidos.llamadasIdPorClave, hasLength(1));

        // Mismo carrito: la base cubre la idempotencia.
        await envio().confirmar(totalMostrado: 4500);
        expect(pedidos.llamadasCrear[1].clave, pedidos.llamadasCrear[0].clave);
        // Solo la búsqueda posterior a este nuevo fallo ambiguo.
        expect(pedidos.llamadasIdPorClave, hasLength(2));

        // Carrito editado: primero la clave vieja, después otra clave.
        agregar('p2-caja', 1);
        pedidos.errorCrear = null;
        expect((await envio().confirmar(totalMostrado: 9000))?.id, 'ped-1');

        expect(pedidos.llamadasIdPorClave, hasLength(3));
        expect(
          pedidos.llamadasIdPorClave[2].clave,
          pedidos.llamadasCrear[0].clave,
        );
        expect(pedidos.llamadasCrear, hasLength(3));
        expect(
          pedidos.llamadasCrear[2].clave,
          isNot(pedidos.llamadasCrear[0].clave),
        );
      },
    );

    test('un rechazo definitivo de la base para esa clave limpia la clave '
        'pendiente', () async {
      await envio().confirmar(totalMostrado: 4500);
      pedidos.errorCrear = error('22023');
      await envio().confirmar(totalMostrado: 4500);
      final busquedas = pedidos.llamadasIdPorClave.length;

      agregar('p2-caja', 1);
      pedidos.errorCrear = null;
      await envio().confirmar(totalMostrado: 9000);

      expect(pedidos.llamadasIdPorClave, hasLength(busquedas));
    });

    test('si no se puede comprobar: queda por comprobar y bloqueado', () async {
      pedidos.errorIdPorClave = Exception('sin red');

      expect(await envio().confirmar(totalMostrado: 4500), isNull);

      expect(estado().porComprobar, isTrue);
      expect(estado().enviando, isFalse);
      expect(estado().aviso, 'No pudimos comprobar si tu pedido se envió.');
      expect(bloqueado(), isTrue);
      expect(carrito(), {'p2-caja': 1});

      // No se puede editar ni reenviar.
      agregar('p1-caja', 1);
      expect(carrito(), {'p2-caja': 1});
      expect(await envio().confirmar(totalMostrado: 4500), isNull);
      expect(pedidos.llamadasCrear, hasLength(1));
    });

    test('comprobar con el pedido existente: éxito y desbloqueo', () async {
      pedidos.errorIdPorClave = Exception('sin red');
      await envio().confirmar(totalMostrado: 4500);
      pedidos.errorIdPorClave = null;
      pedidos.idExistente = 'ped-9';

      expect((await envio().comprobar())?.id, 'ped-9');

      expect(estado().porComprobar, isFalse);
      expect(bloqueado(), isFalse);
      expect(carrito(), isEmpty);
      expect(pedidos.llamadasCrear, hasLength(1));
    });

    test('comprobar sin pedido: aviso de conexión y desbloqueo', () async {
      pedidos.errorIdPorClave = Exception('sin red');
      await envio().confirmar(totalMostrado: 4500);
      pedidos.errorIdPorClave = null;
      pedidos.idExistente = null;

      expect(await envio().comprobar(), isNull);

      expect(estado().porComprobar, isFalse);
      expect(
        estado().aviso,
        'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
      );
      expect(bloqueado(), isFalse);
      expect(carrito(), {'p2-caja': 1});
    });

    test(
      'comprobar que vuelve a fallar sigue por comprobar y bloqueado',
      () async {
        pedidos.errorIdPorClave = Exception('sin red');
        await envio().confirmar(totalMostrado: 4500);

        expect(await envio().comprobar(), isNull);

        expect(estado().porComprobar, isTrue);
        expect(estado().enviando, isFalse);
        expect(estado().aviso, 'No pudimos comprobar si tu pedido se envió.');
        expect(bloqueado(), isTrue);
        expect(pedidos.llamadasIdPorClave, hasLength(2));
      },
    );

    test('comprobar sin nada por comprobar no hace nada', () async {
      pedidos.errorCrear = null;
      expect(await envio().comprobar(), isNull);
      expect(pedidos.llamadasIdPorClave, isEmpty);
    });
  });

  group('cambio de membresía a mitad del envío', () {
    final b2 = membresia('d2').copyWith(id: 'm-2', clienteNegocioId: 'cn-d2');

    setUp(() => montar(activa: bodega(), membresias: [bodega(), b2]));

    test('crear pendiente: al resolverse no vacía el carrito nuevo y '
        'devuelve null', () async {
      agregar('p2-caja', 1);
      pedidos.respuestaCrear = Completer<String>();
      final enviando = envio().confirmar(totalMostrado: 4500);
      await Future<void>.delayed(Duration.zero);
      expect(pedidos.llamadasCrear, hasLength(1));

      control.fijar(ConAcceso(membresias: [bodega(), b2], activa: b2));
      agregar('nuevo', 3);
      expect(carrito(), {'nuevo': 3});

      pedidos.respuestaCrear!.complete('ped-1');

      expect(await enviando, isNull);
      expect(carrito(), {'nuevo': 3});
      expect(estado().enviando, isFalse);
      expect(estado().aviso, isNull);
      expect(bloqueado(), isFalse);
    });

    test(
      'crear que falla tras el cambio: no deja avisos ni bloqueos',
      () async {
        agregar('p2-caja', 1);
        pedidos.respuestaCrear = Completer<String>();
        final enviando = envio().confirmar(totalMostrado: 4500);
        await Future<void>.delayed(Duration.zero);

        control.fijar(ConAcceso(membresias: [bodega(), b2], activa: b2));
        pedidos.respuestaCrear!.completeError(error('P0001'));

        expect(await enviando, isNull);
        expect(estado().aviso, isNull);
        expect(bloqueado(), isFalse);
      },
    );

    test(
      'comprobación pendiente: al resolverse no toca el carrito nuevo',
      () async {
        agregar('p2-caja', 1);
        pedidos.errorCrear = Exception('socket');
        pedidos.errorIdPorClave = Exception('sin red');
        await envio().confirmar(totalMostrado: 4500);
        expect(estado().porComprobar, isTrue);

        pedidos.errorIdPorClave = null;
        pedidos.idExistente = 'ped-9';
        final comprobando = envio().comprobar();
        control.fijar(ConAcceso(membresias: [bodega(), b2], activa: b2));
        agregar('nuevo', 3);

        expect(await comprobando, isNull);
        expect(carrito(), {'nuevo': 3});
        expect(estado().porComprobar, isFalse);
      },
    );

    test('cambiar de identidad limpia la clave pendiente: la sesión nueva '
        'no busca la clave de la anterior', () async {
      final original = bodega();
      agregar('p2-caja', 1);
      pedidos.errorCrear = Exception('socket');
      await envio().confirmar(totalMostrado: 4500);
      expect(pedidos.llamadasIdPorClave, hasLength(1));

      control.fijar(ConAcceso(membresias: [original, b2], activa: b2));
      await Future<void>.delayed(Duration.zero);
      control.fijar(ConAcceso(membresias: [original, b2], activa: original));
      await Future<void>.delayed(Duration.zero);

      // Sesión nueva: un rechazo, luego otro carrito.
      agregar('p2-caja', 1);
      pedidos.errorCrear = error('22023');
      await envio().confirmar(totalMostrado: 4500);
      agregar('p2-caja', 1);
      pedidos.errorCrear = null;
      expect((await envio().confirmar(totalMostrado: 9000))?.id, 'ped-1');

      expect(pedidos.llamadasIdPorClave, hasLength(1));
    });

    test('el estado del envío se reinicia al cambiar de membresía', () async {
      agregar('p2-caja', 1);
      pedidos.errorCrear = Exception('socket');
      pedidos.errorIdPorClave = Exception('sin red');
      await envio().confirmar(totalMostrado: 4500);
      expect(estado().porComprobar, isTrue);
      expect(bloqueado(), isTrue);

      control.fijar(ConAcceso(membresias: [bodega(), b2], activa: b2));

      expect(estado().porComprobar, isFalse);
      expect(estado().aviso, isNull);
      expect(bloqueado(), isFalse);
    });

    test('A→B→A durante crear: la continuación vieja no toca la sesión '
        'nueva', () async {
      final original = bodega();
      agregar('p2-caja', 1);
      pedidos.respuestaCrear = Completer<String>();
      final enviando = envio().confirmar(totalMostrado: 4500);
      await Future<void>.delayed(Duration.zero);
      expect(pedidos.llamadasCrear, hasLength(1));

      control.fijar(ConAcceso(membresias: [original, b2], activa: b2));
      await Future<void>.delayed(Duration.zero);
      control.fijar(ConAcceso(membresias: [original, b2], activa: original));
      await Future<void>.delayed(Duration.zero);
      agregar('nuevo', 3);
      expect(carrito(), {'nuevo': 3});

      pedidos.respuestaCrear!.complete('ped-1');

      expect(await enviando, isNull);
      expect(carrito(), {'nuevo': 3});
      expect(estado().enviando, isFalse);
      expect(estado().aviso, isNull);
      expect(bloqueado(), isFalse);
      // La sesión nueva puede enviar y su clave es propia.
      pedidos.respuestaCrear = null;
      expect(await envio().confirmar(totalMostrado: 0), isNull);
    });

    test('A→B→A durante la relectura del catálogo: no envía el carrito '
        'viejo', () async {
      final original = bodega();
      agregar('p2-caja', 1);
      final recarga = Completer<Catalogo>();
      catalogos.respuesta = recarga;
      final enviando = envio().confirmar(totalMostrado: 4500);
      await Future<void>.delayed(Duration.zero);

      control.fijar(ConAcceso(membresias: [original, b2], activa: b2));
      await Future<void>.delayed(Duration.zero);
      control.fijar(ConAcceso(membresias: [original, b2], activa: original));
      await Future<void>.delayed(Duration.zero);
      agregar('nuevo', 3);
      recarga.complete(catalogoCon());

      expect(await enviando, isNull);
      expect(pedidos.llamadasCrear, isEmpty);
      expect(carrito(), {'nuevo': 3});
      expect(estado().enviando, isFalse);
      expect(bloqueado(), isFalse);
    });

    test('A→B→A durante comprobar: no toca la sesión nueva', () async {
      final original = bodega();
      agregar('p2-caja', 1);
      pedidos.errorCrear = Exception('socket');
      pedidos.errorIdPorClave = Exception('sin red');
      await envio().confirmar(totalMostrado: 4500);
      pedidos.errorIdPorClave = null;
      pedidos.idExistente = 'ped-9';
      pedidos.respuestaIdPorClave = Completer<void>();

      final comprobando = envio().comprobar();
      await Future<void>.delayed(Duration.zero);
      control.fijar(ConAcceso(membresias: [original, b2], activa: b2));
      await Future<void>.delayed(Duration.zero);
      control.fijar(ConAcceso(membresias: [original, b2], activa: original));
      await Future<void>.delayed(Duration.zero);
      agregar('nuevo', 3);
      pedidos.respuestaIdPorClave!.complete();

      expect(await comprobando, isNull);
      expect(carrito(), {'nuevo': 3});
      expect(estado().porComprobar, isFalse);
    });
  });

  group('tiempo de espera', () {
    setUp(() => agregar('p2-caja', 1));

    test('relectura del catálogo que no responde: no envía y avisa de la '
        'conexión', () async {
      catalogos.respuesta = Completer<Catalogo>();

      expect(await envio().confirmar(totalMostrado: 4500), isNull);

      expect(pedidos.llamadasCrear, isEmpty);
      expect(
        estado().aviso,
        'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
      );
      expect(estado().enviando, isFalse);
      expect(bloqueado(), isFalse);
      expect(carrito(), {'p2-caja': 1});
    });

    test(
      'crear que no responde es ambiguo: busca el pedido por su clave',
      () async {
        pedidos.respuestaCrear = Completer<String>();
        pedidos.idExistente = 'ped-9';

        expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-9');

        expect(pedidos.llamadasIdPorClave, hasLength(1));
      },
    );

    const avisoTardo =
        'Tu pedido tardó demasiado en responder. Comprueba de nuevo en unos '
        'segundos.';

    /// `crear` no responde y la búsqueda por clave no encuentra nada: sigue
    /// por comprobar, con el carrito bloqueado.
    Future<void> crearQueTarda() async {
      pedidos.respuestaCrear = Completer<String>();
      expect(await envio().confirmar(totalMostrado: 4500), isNull);
    }

    test('crear que no responde y sin pedido: queda por comprobar, '
        'bloqueado y con el aviso de demora', () async {
      await crearQueTarda();

      expect(estado().porComprobar, isTrue);
      expect(estado().enviando, isFalse);
      expect(estado().aviso, avisoTardo);
      expect(bloqueado(), isTrue);
      expect(carrito(), {'p2-caja': 1});
    });

    test('comprobar sin pedido tras la demora: desbloquea con el aviso de '
        'conexión y el carrito intacto', () async {
      await crearQueTarda();

      expect(await envio().comprobar(), isNull);

      expect(estado().porComprobar, isFalse);
      expect(bloqueado(), isFalse);
      expect(
        estado().aviso,
        'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
      );
      expect(carrito(), {'p2-caja': 1});
      expect(pedidos.llamadasIdPorClave, hasLength(2));
      expect(
        pedidos.llamadasIdPorClave[1].clave,
        pedidos.llamadasCrear.single.clave,
      );
    });

    test('tras la demora, con el carrito editado y el pedido viejo '
        'encontrado: es un éxito sin una segunda crear', () async {
      await crearQueTarda();
      await envio().comprobar();
      agregar('p2-caja', 1);
      pedidos.idExistente = 'ped-viejo';

      expect((await envio().confirmar(totalMostrado: 9000))?.id, 'ped-viejo');

      expect(pedidos.llamadasCrear, hasLength(1));
      expect(
        pedidos.llamadasIdPorClave.last.clave,
        pedidos.llamadasCrear.single.clave,
      );
      expect(carrito(), isEmpty);
      expect(bloqueado(), isFalse);
      expect(estado().porComprobar, isFalse);
    });

    test('tras la demora, con el carrito editado y sin pedido viejo: crea '
        'con otra clave', () async {
      await crearQueTarda();
      await envio().comprobar();
      agregar('p2-caja', 1);
      pedidos.respuestaCrear = null;

      expect((await envio().confirmar(totalMostrado: 9000))?.id, 'ped-1');

      expect(pedidos.llamadasCrear, hasLength(2));
      expect(
        pedidos.llamadasCrear[1].clave,
        isNot(pedidos.llamadasCrear[0].clave),
      );
      expect(
        pedidos.llamadasIdPorClave.last.clave,
        pedidos.llamadasCrear[0].clave,
      );
    });

    test('tras la demora, con el carrito editado y la búsqueda del pedido '
        'viejo fallando: por comprobar, sin otra crear', () async {
      await crearQueTarda();
      await envio().comprobar();
      agregar('p2-caja', 1);
      pedidos.errorIdPorClave = Exception('sin red');

      expect(await envio().confirmar(totalMostrado: 9000), isNull);

      expect(pedidos.llamadasCrear, hasLength(1));
      expect(estado().porComprobar, isTrue);
      expect(estado().aviso, 'No pudimos comprobar si tu pedido se envió.');
      expect(bloqueado(), isTrue);

      // Comprobar busca la clave pendiente (la del pedido viejo).
      pedidos
        ..errorIdPorClave = null
        ..idExistente = 'ped-viejo';
      expect((await envio().comprobar())?.id, 'ped-viejo');
      expect(
        pedidos.llamadasIdPorClave.last.clave,
        pedidos.llamadasCrear.single.clave,
      );
      expect(pedidos.llamadasCrear, hasLength(1));
    });

    test('sin cambiar el carrito tras la demora, reutiliza la clave sin '
        'buscar otra vez', () async {
      await crearQueTarda();
      await envio().comprobar();
      final busquedas = pedidos.llamadasIdPorClave.length;
      pedidos.respuestaCrear = null;

      expect((await envio().confirmar(totalMostrado: 4500))?.id, 'ped-1');

      expect(pedidos.llamadasIdPorClave, hasLength(busquedas));
      expect(pedidos.llamadasCrear[1].clave, pedidos.llamadasCrear[0].clave);
    });

    test(
      'idPorClave que no responde: queda por comprobar y bloqueado',
      () async {
        pedidos.errorCrear = Exception('socket');
        pedidos.respuestaIdPorClave = Completer<void>();

        expect(await envio().confirmar(totalMostrado: 4500), isNull);

        expect(estado().porComprobar, isTrue);
        expect(estado().enviando, isFalse);
        expect(estado().aviso, 'No pudimos comprobar si tu pedido se envió.');
        expect(bloqueado(), isTrue);
      },
    );

    test('comprobar que no responde sigue por comprobar', () async {
      pedidos.errorCrear = Exception('socket');
      pedidos.errorIdPorClave = Exception('sin red');
      await envio().confirmar(totalMostrado: 4500);
      pedidos.errorIdPorClave = null;
      pedidos.respuestaIdPorClave = Completer<void>();

      expect(await envio().comprobar(), isNull);

      expect(estado().porComprobar, isTrue);
      expect(estado().enviando, isFalse);
      expect(bloqueado(), isTrue);
    });
  });

  group('comprobante y dirección', () {
    void fijar(OpcionesPedido opciones) =>
        container.read(opcionesPedidoActualesProvider.notifier).fijar(opciones);
    OpcionesPedido opciones() => container.read(opcionesPedidoActualesProvider);

    test('al contado con Yape y sin comprobante no se envía nada', () async {
      montar();
      agregar('p2-caja', 1);
      fijar(const OpcionesPedido(metodo: MetodoPago.billeteraDigital));

      final resultado = await envio().confirmar(totalMostrado: 4500);

      expect(resultado, isNull);
      expect(pedidos.llamadasCrear, isEmpty);
      expect(
        estado().aviso,
        'Adjunta el comprobante de tu pago para enviar el pedido.',
      );
      expect(bloqueado(), isFalse);
    });

    test('a crédito se envía directo, sin el comprobante adjuntado '
        'antes', () async {
      montar(activa: bodega(creditoHabilitado: true, limite: 100000));
      agregar('p2-caja', 1);
      fijar(
        const OpcionesPedido(
          condicion: CondicionPago.credito,
          metodo: MetodoPago.billeteraDigital,
          comprobanteRuta: 'd1/cn-d1/pago.jpg',
        ),
      );

      final resultado = await envio().confirmar(totalMostrado: 4500);

      expect(resultado?.id, 'ped-1');
      final llamada = pedidos.llamadasCrear.single;
      expect(llamada.condicion, CondicionPago.credito);
      expect(llamada.comprobanteRuta, isNull);
    });

    test('en efectivo tampoco viaja el comprobante', () async {
      montar();
      agregar('p2-caja', 1);
      fijar(const OpcionesPedido(comprobanteRuta: 'd1/cn-d1/pago.jpg'));

      await envio().confirmar(totalMostrado: 4500);

      expect(pedidos.llamadasCrear.single.comprobanteRuta, isNull);
    });

    test('envía la dirección de entrega elegida', () async {
      montar();
      agregar('p2-caja', 1);
      fijar(OpcionesPedido(direccion: direccionDePrueba('dir-9')));

      await envio().confirmar(totalMostrado: 4500);

      expect(pedidos.llamadasCrear.single.direccionEntregaId, 'dir-9');
    });

    test('P0007: quita el comprobante para que se adjunte otro', () async {
      montar();
      agregar('p2-caja', 1);
      fijar(
        const OpcionesPedido(
          metodo: MetodoPago.transferencia,
          comprobanteRuta: 'd1/cn-d1/pago.jpg',
        ),
      );
      pedidos.errorCrear = error('P0007');

      final resultado = await envio().confirmar(totalMostrado: 4500);

      expect(resultado, isNull);
      expect(opciones().comprobanteRuta, isNull);
      expect(opciones().metodo, MetodoPago.transferencia);
      expect(
        estado().aviso,
        'No pudimos usar tu comprobante de pago. Adjúntalo de nuevo.',
      );
      expect(bloqueado(), isFalse);
      expect(carrito(), {'p2-caja': 1});
    });

    test('P0008: quita la dirección elegida', () async {
      montar();
      agregar('p2-caja', 1);
      fijar(OpcionesPedido(direccion: direccionDePrueba('dir-9')));
      pedidos.errorCrear = error('P0008');

      final resultado = await envio().confirmar(totalMostrado: 4500);

      expect(resultado, isNull);
      expect(opciones().direccion, isNull);
      expect(
        estado().aviso,
        'La dirección de entrega ya no existe. Elige otra.',
      );
      expect(bloqueado(), isFalse);
    });
  });
}
