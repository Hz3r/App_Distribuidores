import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/notificaciones/data/dispositivos_repositorio_supabase.dart';
import 'package:app_movil/src/features/notificaciones/data/push_servicio_firebase.dart';
import 'package:app_movil/src/features/notificaciones/domain/push.dart';
import 'package:app_movil/src/features/notificaciones/presentation/control_push.dart';
import 'package:app_movil/src/features/notificaciones/presentation/notificaciones_providers.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/features/sesion/presentation/control_acceso.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';

void main() {
  late PushServicioFijo push;
  late DispositivosRepositorioFijo dispositivos;
  late NotificacionesRepositorioFijo notificaciones;
  late ControlAccesoFijo control;
  late ProviderContainer container;

  /// Deja correr lo que el control hace solo al activarse.
  Future<void> asentar() => Future<void>.delayed(Duration.zero);

  Future<void> montar({Acceso? acceso}) async {
    final bodega = bodegaDePrueba();
    control = ControlAccesoFijo(
      acceso ?? ConAcceso(membresias: [bodega], activa: bodega),
    );
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        controlAccesoProvider.overrideWith(() => control),
        pushServicioProvider.overrideWithValue(push),
        dispositivosRepositorioProvider.overrideWithValue(dispositivos),
        notificacionesRepositorioProvider.overrideWithValue(notificaciones),
      ],
    );
    addTearDown(container.dispose);
    container.listen(controlPushProvider, (_, _) {});
    await asentar();
  }

  setUp(() {
    push = PushServicioFijo();
    dispositivos = DispositivosRepositorioFijo();
    notificaciones = NotificacionesRepositorioFijo();
  });

  test('con sesión pide permiso y registra el dispositivo', () async {
    await montar();

    expect(push.inicios, 1);
    expect(dispositivos.registrados, [(token: 'tok-1', plataforma: 'android')]);
  });

  test('sin membresía activa no toca el push', () async {
    await montar(acceso: const SinSesion());

    expect(push.inicios, 0);
    expect(dispositivos.registrados, isEmpty);
  });

  test('sin permiso (o sin push en el teléfono) no registra nada', () async {
    push.permitido = false;
    await montar();

    expect(push.inicios, 1);
    expect(dispositivos.registrados, isEmpty);
  });

  test('sin token todavía, lo registra cuando Firebase lo entrega', () async {
    push.tokenActual = null;
    await montar();
    expect(dispositivos.registrados, isEmpty);

    push.cambiaToken('tok-2');
    await asentar();

    expect(dispositivos.registrados, [(token: 'tok-2', plataforma: 'android')]);
  });

  test('si Firebase cambia el token, registra el nuevo', () async {
    push.plataforma = 'ios';
    await montar();

    push.cambiaToken('tok-2');
    await asentar();

    expect(dispositivos.registrados, [
      (token: 'tok-1', plataforma: 'ios'),
      (token: 'tok-2', plataforma: 'ios'),
    ]);
  });

  test('un fallo de Firebase o de la base no rompe nada', () async {
    push.errorIniciar = Exception('sin Google Play');
    await montar();
    expect(dispositivos.registrados, isEmpty);
    expect(container.read(controlPushProvider), isNull);

    push = PushServicioFijo();
    dispositivos = DispositivosRepositorioFijo()
      ..errorRegistrar = Exception('sin red');
    await montar();
    expect(dispositivos.registrados, isEmpty);
    // Sin registro no hay nada que quitar al salir.
    await container.read(controlPushProvider.notifier).desvincular();
    expect(dispositivos.quitados, isEmpty);
  });

  test('tocar un aviso lo publica; cada toque cuenta, aunque sea el '
      'mismo pedido', () async {
    await montar();
    final vistas = <AperturaPush?>[];
    container.listen(controlPushProvider, (_, a) => vistas.add(a));

    push.tocaAviso(pedidoId: 'ped-7', distribuidorId: 'd1');
    await asentar();
    push.tocaAviso(pedidoId: 'ped-7', distribuidorId: 'd1');
    await asentar();

    expect(vistas, hasLength(2));
    expect(vistas.last?.pedidoId, 'ped-7');
    expect(vistas.last?.distribuidorId, 'd1');
  });

  test(
    'un aviso con la app abierta vuelve a leer las notificaciones',
    () async {
      await montar();
      container.listen(notificacionesProvider, (_, _) {});
      await asentar();
      expect(notificaciones.lecturas, 1);

      push.llegaEnPrimerPlano();
      await asentar();
      await asentar();

      expect(notificaciones.lecturas, 2);
    },
  );

  test(
    'al salir quita el dispositivo de la cuenta y olvida el token',
    () async {
      await montar();

      await container.read(controlPushProvider.notifier).desvincular();

      expect(dispositivos.quitados, ['tok-1']);
      expect(push.olvidos, 1);

      // Una sola vez.
      await container.read(controlPushProvider.notifier).desvincular();
      expect(dispositivos.quitados, ['tok-1']);
    },
  );

  test('si no se puede quitar de la base, igual olvida el token', () async {
    dispositivos.errorQuitar = Exception('sin red');
    await montar();

    await container.read(controlPushProvider.notifier).desvincular();

    expect(push.olvidos, 1);
  });

  test('al cambiar de persona vuelve a registrar el dispositivo', () async {
    await montar();
    final otra = bodegaDePrueba().copyWith(id: 'm-otra', perfilId: 'p2');

    control.fijar(ConAcceso(membresias: [otra], activa: otra));
    await asentar();

    expect(push.inicios, 2);
    expect(dispositivos.registrados, hasLength(2));
  });

  group('dominio', () {
    test('lee el pedido y el distribuidor de los datos del mensaje', () {
      final apertura = aperturaDe({
        'notificacion_id': 'n1',
        'pedido_id': ' ped-7 ',
        'distribuidor_id': 'd1',
      });
      expect(apertura.pedidoId, 'ped-7');
      expect(apertura.distribuidorId, 'd1');

      final vacia = aperturaDe({'pedido_id': '', 'distribuidor_id': 7});
      expect(vacia.pedidoId, isNull);
      expect(vacia.distribuidorId, isNull);
    });

    test('abre el pedido si es del distribuidor activo; si no, '
        '"Notificaciones"', () {
      const delPedido = AperturaPush(pedidoId: 'ped-7', distribuidorId: 'd1');
      expect(
        rutaDeApertura(delPedido, distribuidorActivo: 'd1'),
        AppRutas.detallePedido('ped-7'),
      );
      expect(
        rutaDeApertura(delPedido, distribuidorActivo: 'd2'),
        AppRutas.notificaciones,
      );
      expect(
        rutaDeApertura(
          const AperturaPush(distribuidorId: 'd1'),
          distribuidorActivo: 'd1',
        ),
        AppRutas.notificaciones,
      );
      // Un mensaje viejo, sin distribuidor: se confía en el pedido.
      expect(
        rutaDeApertura(
          const AperturaPush(pedidoId: 'ped-7'),
          distribuidorActivo: 'd1',
        ),
        AppRutas.detallePedido('ped-7'),
      );
    });

    test('los parámetros de registrar_dispositivo', () {
      expect(parametrosRegistrarDispositivo(token: 't', plataforma: 'ios'), {
        'p_token': 't',
        'p_plataforma': 'ios',
      });
    });

    test('el servicio inactivo no hace nada', () async {
      const inactivo = PushServicioInactivo();
      expect(await inactivo.iniciar(), isFalse);
      expect(await inactivo.token(), isNull);
      await inactivo.olvidarToken();
    });
  });

  group('en la app', () {
    testWidgets('tocar el aviso de un pedido abre su detalle', (tester) async {
      final montado = await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        push: push,
        dispositivos: dispositivos,
        ubicacion: AppRutas.inicio,
      );
      expect(dispositivos.registrados, hasLength(1));

      push.tocaAviso(pedidoId: 'ped-7', distribuidorId: 'd1');
      await tester.pumpAndSettle();

      expect(
        montado.router.state.matchedLocation,
        AppRutas.detallePedido('ped-7'),
      );
    });

    testWidgets('el de otro distribuidor abre "Notificaciones"', (
      tester,
    ) async {
      final montado = await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        push: push,
        notificaciones: NotificacionesRepositorioFijo([
          notificacionDePrueba('n1'),
        ]),
        ubicacion: AppRutas.inicio,
      );

      push.tocaAviso(pedidoId: 'ped-9', distribuidorId: 'd2');
      await tester.pumpAndSettle();

      expect(montado.router.state.matchedLocation, AppRutas.notificaciones);
    });

    testWidgets('cerrar sesión desvincula el teléfono antes de salir', (
      tester,
    ) async {
      final bodega = bodegaDePrueba();
      final acceso = ControlAccesoFijo(
        ConAcceso(membresias: [bodega], activa: bodega),
      );
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        push: push,
        dispositivos: dispositivos,
        control: acceso,
        ubicacion: AppRutas.perfil,
      );

      await tester.ensureVisible(find.text('Cerrar sesión'));
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(dispositivos.quitados, ['tok-1']);
      expect(push.olvidos, 1);
      expect(acceso.cierres, 1);
    });
  });
}
