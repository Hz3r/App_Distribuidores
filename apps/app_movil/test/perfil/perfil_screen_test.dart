import 'dart:async';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/shared/elegir_imagen.dart';
import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../catalogo/montar_cliente.dart';
import '../pagos/fabricas_pagos.dart';
import '../registro/dobles.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_perfil.dart';

void main() {
  late PerfilRepositorioFijo perfil;
  late List<Uri> abiertos;
  late ElegirImagenFijo elegir;

  setUp(() {
    perfil = PerfilRepositorioFijo(
      pedidos: 26,
      compradoCentimos: 1840000,
      perfil: perfilDePrueba(),
    );
    abiertos = [];
    elegir = ElegirImagenFijo();
  });

  ControlAccesoFijo accesoCon(Membresia activa, [List<Membresia>? todas]) =>
      ControlAccesoFijo(
        ConAcceso(membresias: todas ?? [activa], activa: activa),
      );

  Future<({GoRouter router, ProviderContainer container})> montar(
    WidgetTester tester,
    ControlAccesoFijo control,
  ) => montarCliente(
    tester,
    repositorio: CatalogoRepositorioVacio(),
    perfil: perfil,
    control: control,
    elegirImagen: elegir.call,
    abrirEnlace: (enlace) async {
      abiertos.add(enlace);
      return true;
    },
    ubicacion: AppRutas.perfil,
  );

  Future<void> tocar(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('cliente', () {
    testWidgets('muestra la bodega, la persona, el distribuidor y las '
        'cifras del año', (tester) async {
      await montar(tester, accesoCon(bodegaConDatos()));

      expect(find.text('Mi perfil'), findsOneWidget);
      expect(find.text('Bodega Don Pepe'), findsOneWidget);
      expect(find.text('BD'), findsOneWidget);
      expect(find.text('José Ramírez · +51 987 654 321'), findsOneWidget);
      expect(find.text('Cliente de Licores del Norte'), findsOneWidget);
      expect(find.text('Pedidos en 2026'), findsOneWidget);
      expect(find.text('26'), findsOneWidget);
      expect(find.text('Comprado en 2026'), findsOneWidget);
      expect(find.text(1840000.formatoSoles), findsOneWidget);
      expect(find.text('S/ 18,400.00'), findsOneWidget);
    });

    testWidgets('las cifras se cuentan desde el 1 de enero en la zona del '
        'distribuidor', (tester) async {
      await montar(tester, accesoCon(bodegaConDatos()));

      final lectura = perfil.lecturasCifras.single;
      expect(lectura.distribuidorId, 'd1');
      expect(lectura.clienteId, 'cn-d1');
      expect(lectura.desde, DateTime.utc(2026, 1, 1, 5));
    });

    testWidgets('sin teléfono de la bodega o sin nombre, muestra lo que '
        'hay', (tester) async {
      await montar(tester, accesoCon(bodegaConDatos(telefono: null)));

      expect(find.text('José Ramírez'), findsOneWidget);
    });

    testWidgets('mientras cargan o si fallan, las cifras muestran "—"', (
      tester,
    ) async {
      perfil.errorCifras = Exception('sin red');
      await montar(tester, accesoCon(bodegaConDatos()));

      expect(find.text('—'), findsNWidgets(2));
      expect(find.text('26'), findsNothing);
    });

    testWidgets('direcciones, usuarios y notificaciones abren su pantalla', (
      tester,
    ) async {
      final montado = await montar(tester, accesoCon(bodegaConDatos()));

      expect(find.text('Próximamente'), findsNothing);
      for (final (fila, ruta) in [
        ('Direcciones de entrega', AppRutas.direcciones),
        ('Usuarios del negocio', AppRutas.usuariosNegocio),
        ('Notificaciones', AppRutas.notificaciones),
      ]) {
        await tocar(tester, find.text(fila));
        expect(montado.router.state.matchedLocation, ruta, reason: fila);
        // Cada pantalla lleva su título.
        expect(find.text(fila), findsOneWidget);
        montado.router.go(AppRutas.perfil);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('tocar la foto y elegir de la galería la sube y avisa', (
      tester,
    ) async {
      await montar(tester, accesoCon(bodegaConDatos()));

      await tocar(tester, find.byTooltip('Cambiar foto de perfil'));
      // Sin foto no hay nada que quitar.
      expect(find.text('Quitar foto'), findsNothing);
      await tocar(tester, find.text('Elegir de la galería'));

      expect(elegir.origenes, [OrigenImagen.galeria]);
      expect(perfil.fotosSubidas.single, (
        bytes: 3,
        extension: 'jpg',
        tipoMime: 'image/jpeg',
        rutaAnterior: null,
      ));
      expect(find.text('Foto actualizada'), findsOneWidget);
      // Se volvió a leer el perfil, ya con la foto.
      expect(perfil.lecturasPerfil, 2);
      await dejarPasarAviso(tester);
    });

    testWidgets('con foto, cambiarla reemplaza la anterior y se puede quitar', (
      tester,
    ) async {
      perfil.perfil = perfilDePrueba().copyWith(avatarRuta: 'p1/foto-1.jpg');
      await montar(tester, accesoCon(bodegaConDatos()));

      await tocar(tester, find.byTooltip('Cambiar foto de perfil'));
      await tocar(tester, find.text('Tomar foto'));
      expect(elegir.origenes, [OrigenImagen.camara]);
      expect(perfil.fotosSubidas.single.rutaAnterior, 'p1/foto-1.jpg');
      await dejarPasarAviso(tester);

      await tocar(tester, find.byTooltip('Cambiar foto de perfil'));
      await tocar(tester, find.text('Quitar foto'));
      expect(perfil.fotosQuitadas, [perfil.rutaFotoNueva]);
      expect(find.text('Foto quitada'), findsOneWidget);
      await dejarPasarAviso(tester);
    });

    testWidgets('si la persona cancela, no se sube nada ni se avisa', (
      tester,
    ) async {
      elegir.imagen = null;
      await montar(tester, accesoCon(bodegaConDatos()));

      await tocar(tester, find.byTooltip('Cambiar foto de perfil'));
      await tocar(tester, find.text('Elegir de la galería'));

      expect(perfil.fotosSubidas, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('si la foto no se puede guardar, avisa', (tester) async {
      perfil.errorFoto = Exception('sin red');
      await montar(tester, accesoCon(bodegaConDatos()));

      await tocar(tester, find.byTooltip('Cambiar foto de perfil'));
      await tocar(tester, find.text('Elegir de la galería'));

      expect(
        find.text('No se pudo cambiar la foto. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      await dejarPasarAviso(tester);
    });

    group('"Pagos y deuda"', () {
      late CuentaRepositorioFijo cuenta;

      setUp(() => cuenta = CuentaRepositorioFijo());

      Future<({GoRouter router, ProviderContainer container})> montarConCuenta(
        WidgetTester tester,
        ControlAccesoFijo control,
      ) => montarCliente(
        tester,
        repositorio: CatalogoRepositorioVacio(),
        perfil: perfil,
        cuenta: cuenta,
        control: control,
        ubicacion: AppRutas.perfil,
      );

      testWidgets('con deuda muestra el monto y abre la pantalla', (
        tester,
      ) async {
        cuenta.pedidos = [pedidoConSaldo('a', numero: 5, total: 32000)];
        final montado = await montarConCuenta(
          tester,
          accesoCon(bodegaConDatos()),
        );

        expect(find.text('Pagos y deuda'), findsOneWidget);
        expect(
          find.descendant(
            of: find.widgetWithText(ListTile, 'Pagos y deuda'),
            matching: find.text('S/ 320.00'),
          ),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.text('Pagos y deuda')).dy,
          lessThan(tester.getTopLeft(find.text('Direcciones de entrega')).dy),
        );

        await tocar(tester, find.text('Pagos y deuda'));

        expect(montado.router.state.matchedLocation, AppRutas.pagos);
        expect(AppRutas.pagos, '/perfil/pagos');
      });

      testWidgets('sin deuda no muestra monto', (tester) async {
        await montarConCuenta(tester, accesoCon(bodegaConDatos()));

        expect(find.text('Pagos y deuda'), findsOneWidget);
        expect(find.byKey(const ValueKey('monto-deuda')), findsNothing);
      });

      testWidgets('mientras carga o si falla, no muestra monto', (
        tester,
      ) async {
        cuenta.errorPedidos = Exception('sin red');
        await montarConCuenta(tester, accesoCon(bodegaConDatos()));

        expect(find.text('Pagos y deuda'), findsOneWidget);
        expect(find.byKey(const ValueKey('monto-deuda')), findsNothing);
        expect(find.text('Reintentar'), findsNothing);
      });

      testWidgets('el repartidor no la ve ni lee la deuda', (tester) async {
        await montarConCuenta(tester, accesoCon(repartidorDePrueba()));

        expect(find.text('Pagos y deuda'), findsNothing);
        expect(cuenta.llamadasPedidos, isEmpty);
      });
    });

    testWidgets('"Datos del negocio" y el lápiz abren la edición', (
      tester,
    ) async {
      final montado = await montar(tester, accesoCon(bodegaConDatos()));

      await tocar(tester, find.text('Datos del negocio'));
      expect(montado.router.state.matchedLocation, AppRutas.datosNegocio);

      montado.router.go(AppRutas.perfil);
      await tester.pumpAndSettle();
      await tocar(tester, find.byTooltip('Editar datos del negocio'));
      expect(montado.router.state.matchedLocation, AppRutas.datosNegocio);
    });

    testWidgets('"Cambiar de distribuidor" no está con una sola '
        'membresía', (tester) async {
      await montar(tester, accesoCon(bodegaConDatos()));

      expect(find.text('Cambiar de distribuidor'), findsNothing);
    });

    testWidgets('"Cambiar de distribuidor" está con dos y lleva a la '
        'selección', (tester) async {
      final d1 = bodegaConDatos();
      final d2 = membresia('d2');
      final montado = await montar(tester, accesoCon(d1, [d1, d2]));

      await tocar(tester, find.text('Cambiar de distribuidor'));

      expect(
        montado.router.state.matchedLocation,
        AppRutas.seleccionDistribuidor,
      );
    });

    testWidgets('"Cerrar sesión" pide confirmación y solo cierra al '
        'aceptar', (tester) async {
      final control = accesoCon(bodegaConDatos());
      await montar(tester, control);

      await tocar(tester, find.text('Cerrar sesión'));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(control.cierres, 0);

      await tocar(tester, find.text('Cancelar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(control.cierres, 0);

      await tocar(tester, find.text('Cerrar sesión'));
      await tocar(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cerrar sesión'),
        ),
      );
      expect(control.cierres, 1);
    });

    testWidgets('si no se pudo cerrar la sesión, avisa', (tester) async {
      final control = accesoCon(bodegaConDatos())..cierreOk = false;
      await montar(tester, control);

      await tocar(tester, find.text('Cerrar sesión'));
      await tocar(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cerrar sesión'),
        ),
      );

      expect(
        find.text('No pudimos cerrar tu sesión. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      await dejarPasarAviso(tester);
    });
  });

  group('contactar al distribuidor', () {
    testWidgets('sin teléfono utilizable, lo dice', (tester) async {
      await montar(tester, accesoCon(bodegaConDatos()));

      await tocar(tester, find.text('Contactar a mi distribuidor'));

      expect(
        find.text('Tu distribuidor aún no registró un teléfono'),
        findsOneWidget,
      );
      expect(find.text('Llamar'), findsNothing);
      expect(find.text('WhatsApp'), findsNothing);
    });

    testWidgets('con un celular, ofrece Llamar y WhatsApp', (tester) async {
      await montar(
        tester,
        accesoCon(bodegaConDatos(telefonoDistribuidor: '987 654 321')),
      );

      await tocar(tester, find.text('Contactar a mi distribuidor'));
      await tocar(tester, find.text('Llamar'));
      expect(abiertos.single.toString(), 'tel:+51987654321');

      await tocar(tester, find.text('Contactar a mi distribuidor'));
      await tocar(tester, find.text('WhatsApp'));
      expect(abiertos.last.toString(), 'https://wa.me/51987654321');
    });

    testWidgets('con un fijo, ofrece solo Llamar', (tester) async {
      await montar(
        tester,
        accesoCon(bodegaConDatos(telefonoDistribuidor: '(01) 555-1234')),
      );

      await tocar(tester, find.text('Contactar a mi distribuidor'));

      expect(find.text('Llamar'), findsOneWidget);
      expect(find.text('WhatsApp'), findsNothing);
    });

    testWidgets('si no se puede abrir, avisa', (tester) async {
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioVacio(),
        perfil: perfil,
        control: accesoCon(bodegaConDatos(telefonoDistribuidor: '987654321')),
        abrirEnlace: (_) async => false,
        ubicacion: AppRutas.perfil,
      );

      await tocar(tester, find.text('Contactar a mi distribuidor'));
      await tocar(tester, find.text('Llamar'));

      expect(find.text('No pudimos abrir la aplicación.'), findsOneWidget);
      await dejarPasarAviso(tester);
    });
  });

  testWidgets('al cambiar de distribuidor no se muestran las cifras del '
      'anterior', (tester) async {
    final d1 = bodegaConDatos();
    final d2 = membresia('d2').copyWith(
      clienteNegocioId: 'cn-d2',
      clienteNegocio: d1.clienteNegocio!.copyWith(
        id: 'cn-d2',
        distribuidorId: 'd2',
        nombreNegocio: 'Tienda Norte',
      ),
    );
    final control = accesoCon(d1, [d1, d2]);
    await montar(tester, control);
    expect(find.text('26'), findsOneWidget);

    perfil.respuestaCifras = Completer<void>();
    control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
    await tester.pumpAndSettle();

    expect(find.text('Tienda Norte'), findsOneWidget);
    expect(find.text('26'), findsNothing);
    expect(find.text('S/ 18,400.00'), findsNothing);
    expect(find.text('—'), findsNWidgets(2));
    expect(perfil.lecturasCifras.last.distribuidorId, 'd2');

    perfil
      ..pedidos = 3
      ..compradoCentimos = 50000;
    perfil.respuestaCifras!.complete();
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('tras un pedido las cifras se vuelven a leer', (tester) async {
    final montado = await montar(tester, accesoCon(bodegaConDatos()));
    expect(perfil.lecturasCifras, hasLength(1));

    perfil.pedidos = 27;
    // Lo que hacen enviar y cancelar un pedido.
    montado.container.read(Provider<void>(invalidarTrasPedido));
    await tester.pumpAndSettle();

    expect(perfil.lecturasCifras, hasLength(2));
    expect(find.text('27'), findsOneWidget);
  });

  group('repartidor', () {
    testWidgets('ve su nombre, su distribuidor y cerrar sesión; nada '
        'más', (tester) async {
      await montar(tester, accesoCon(repartidorDePrueba()));

      expect(find.text('José Ramírez'), findsOneWidget);
      expect(find.text('Repartidor de Licores del Norte'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
      expect(find.text('Datos del negocio'), findsNothing);
      expect(find.text('Contactar a mi distribuidor'), findsNothing);
      expect(find.text('Direcciones de entrega'), findsNothing);
      expect(find.textContaining('Pedidos en'), findsNothing);
      expect(find.textContaining('Comprado en'), findsNothing);
      expect(find.textContaining('Cliente de'), findsNothing);
      expect(perfil.lecturasCifras, isEmpty);
    });

    testWidgets('con dos membresías puede cambiar de distribuidor', (
      tester,
    ) async {
      final repartidor = repartidorDePrueba();
      await montar(
        tester,
        accesoCon(repartidor, [repartidor, membresia('d2')]),
      );

      expect(find.text('Cambiar de distribuidor'), findsOneWidget);
    });
  });
}
