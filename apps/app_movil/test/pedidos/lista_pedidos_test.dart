import 'dart:async';

import 'package:app_movil/src/features/pedidos/domain/filtro_pedidos.dart';
import 'package:app_movil/src/features/pedidos/presentation/lista_pedidos.dart';
import 'package:app_movil/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/features/sesion/presentation/control_acceso.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../registro/dobles.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_linea_tiempo.dart';

/// [n] pedidos del más reciente (número [n]) al más antiguo (número 1), todos
/// en [estado].
List<Pedido> pedidosDePrueba(
  int n, {
  EstadoPedido estado = EstadoPedido.recibido,
}) => [
  for (var i = n; i >= 1; i--)
    pedidoConEventos(
      id: 'ped-$i',
      numero: i,
      estado: estado,
      creadoEn: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
    ),
];

void main() {
  late PedidosRepositorioFijo repositorio;
  late ControlAccesoFijo control;
  late ProviderContainer container;

  final d1 = bodegaDePrueba();
  final d2 = membresia('d2').copyWith(
    clienteNegocioId: 'cn-d2',
    clienteNegocio: d1.clienteNegocio!.copyWith(
      id: 'cn-d2',
      distribuidorId: 'd2',
    ),
  );

  ProviderContainer montar() {
    control = ControlAccesoFijo(ConAcceso(membresias: [d1, d2], activa: d1));
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        controlAccesoProvider.overrideWith(() => control),
        pedidosRepositorioProvider.overrideWithValue(repositorio),
      ],
    );
    addTearDown(c.dispose);
    // Inicia el control y mantiene viva la lista, que se destruye sin
    // oyentes.
    c.read(controlAccesoProvider);
    c.listen(listaPedidosProvider, (_, _) {});
    return c;
  }

  setUp(() => repositorio = PedidosRepositorioFijo());

  test('la primera página trae 30; hayMas si llegó completa', () async {
    repositorio.listado = pedidosDePrueba(45);
    container = montar();

    final pagina = await container.read(listaPedidosProvider.future);

    expect(pagina.pedidos, hasLength(30));
    expect(pagina.hayMas, isTrue);
    expect(pagina.cargandoMas, isFalse);
    expect(pagina.filtro, FiltroPedidos.todos);
    expect((pagina.distribuidorId, pagina.clienteId), ('d1', 'cn-d1'));
    expect(repositorio.llamadasListar, [
      (
        distribuidorId: 'd1',
        clienteId: 'cn-d1',
        estados: null,
        desde: 0,
        cantidad: 30,
      ),
    ]);
  });

  test('una página incompleta no tiene más', () async {
    repositorio.listado = pedidosDePrueba(12);
    container = montar();

    final pagina = await container.read(listaPedidosProvider.future);

    expect(pagina.pedidos, hasLength(12));
    expect(pagina.hayMas, isFalse);
  });

  test('exactamente 30 todavía propone cargar más', () async {
    repositorio.listado = pedidosDePrueba(30);
    container = montar();

    final pagina = await container.read(listaPedidosProvider.future);

    expect(pagina.hayMas, isTrue);
    await container.read(listaPedidosProvider.notifier).cargarMas();
    final despues = container.read(listaPedidosProvider).requireValue;
    expect(despues.pedidos, hasLength(30));
    expect(despues.hayMas, isFalse);
  });

  test('cambiar el filtro vuelve a consultar con sus estados', () async {
    repositorio.listado = [
      ...pedidosDePrueba(3),
      ...pedidosDePrueba(2, estado: EstadoPedido.entregado),
    ];
    container = montar();
    await container.read(listaPedidosProvider.future);

    container
        .read(filtroPedidosActualProvider.notifier)
        .fijar(FiltroPedidos.entregados);
    final pagina = await container.read(listaPedidosProvider.future);

    expect(pagina.filtro, FiltroPedidos.entregados);
    expect(pagina.pedidos.map((p) => p.estado).toSet(), {
      EstadoPedido.entregado,
    });
    expect(repositorio.llamadasListar.last.estados, {EstadoPedido.entregado});
    expect(repositorio.llamadasListar.last.desde, 0);
  });

  test('cargarMas agrega la página siguiente', () async {
    repositorio.listado = pedidosDePrueba(45);
    container = montar();
    await container.read(listaPedidosProvider.future);

    await container.read(listaPedidosProvider.notifier).cargarMas();

    final pagina = container.read(listaPedidosProvider).requireValue;
    expect(pagina.pedidos, hasLength(45));
    expect(pagina.pedidos.map((p) => p.numero), [
      for (var i = 45; i >= 1; i--) i,
    ]);
    expect(pagina.hayMas, isFalse);
    expect(pagina.cargandoMas, isFalse);
    expect(repositorio.llamadasListar.last.desde, 30);
  });

  test('cargarMas que repite un id ya cargado no lo duplica', () async {
    repositorio.listado = pedidosDePrueba(40);
    container = montar();
    await container.read(listaPedidosProvider.future);
    // Llega un pedido nuevo: todo se corre uno y el siguiente tramo repite
    // el último de la primera página.
    repositorio.listado = [
      pedidoConEventos(
        id: 'ped-nuevo',
        numero: 99,
        creadoEn: DateTime.utc(2026, 12),
      ),
      ...repositorio.listado,
    ];

    await container.read(listaPedidosProvider.notifier).cargarMas();

    final ids = container
        .read(listaPedidosProvider)
        .requireValue
        .pedidos
        .map((p) => p.id)
        .toList();
    expect(ids, hasLength(40));
    expect(ids.toSet(), hasLength(40));
    expect(ids.contains('ped-nuevo'), isFalse);
  });

  test('cargarMas que falla conserva la lista y deja de cargar', () async {
    repositorio.listado = pedidosDePrueba(45);
    container = montar();
    await container.read(listaPedidosProvider.future);
    repositorio.errorListar = Exception('sin red');

    final ok = await container.read(listaPedidosProvider.notifier).cargarMas();

    expect(ok, isFalse);
    final lectura = container.read(listaPedidosProvider);
    expect(lectura.hasError, isFalse);
    final pagina = lectura.requireValue;
    expect(pagina.pedidos, hasLength(30));
    expect(pagina.cargandoMas, isFalse);
    expect(pagina.hayMas, isTrue);

    // Se puede volver a intentar.
    repositorio.errorListar = null;
    expect(
      await container.read(listaPedidosProvider.notifier).cargarMas(),
      isTrue,
    );
    expect(
      container.read(listaPedidosProvider).requireValue.pedidos,
      hasLength(45),
    );
  });

  test('cargarMas no hace nada si ya está cargando', () async {
    repositorio.listado = pedidosDePrueba(90);
    container = montar();
    await container.read(listaPedidosProvider.future);
    repositorio.respuestaListar = Completer<void>();

    final primera = container.read(listaPedidosProvider.notifier).cargarMas();
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(listaPedidosProvider).requireValue.cargandoMas,
      isTrue,
    );
    final segunda = await container
        .read(listaPedidosProvider.notifier)
        .cargarMas();
    repositorio.respuestaListar!.complete();
    await primera;

    expect(segunda, isTrue);
    expect(repositorio.llamadasListar, hasLength(2)); // 1.ª página + 1 más.
    expect(
      container.read(listaPedidosProvider).requireValue.pedidos,
      hasLength(60),
    );
  });

  test('cargarMas no hace nada sin más páginas', () async {
    repositorio.listado = pedidosDePrueba(5);
    container = montar();
    await container.read(listaPedidosProvider.future);

    await container.read(listaPedidosProvider.notifier).cargarMas();

    expect(repositorio.llamadasListar, hasLength(1));
  });

  test(
    'si cambia el filtro mientras carga más, esa página se descarta',
    () async {
      repositorio.listado = [
        ...pedidosDePrueba(40),
        ...pedidosDePrueba(
          2,
          estado: EstadoPedido.cancelado,
        ).map((p) => p.copyWith(id: 'c-${p.id}')),
      ];
      container = montar();
      await container.read(listaPedidosProvider.future);
      final espera = repositorio.respuestaListar = Completer<void>();

      final carga = container.read(listaPedidosProvider.notifier).cargarMas();
      await Future<void>.delayed(Duration.zero);
      container
          .read(filtroPedidosActualProvider.notifier)
          .fijar(FiltroPedidos.cancelados);
      repositorio.respuestaListar = null;
      espera.complete();
      await carga;
      final pagina = await container.read(listaPedidosProvider.future);

      expect(pagina.filtro, FiltroPedidos.cancelados);
      expect(pagina.pedidos.map((p) => p.id), ['c-ped-2', 'c-ped-1']);
    },
  );

  group('con otra identidad', () {
    testWidgets('al cambiar de distribuidor no se expone la página anterior', (
      tester,
    ) async {
      repositorio.listado = pedidosDePrueba(3);
      container = montar();
      await container.read(listaPedidosProvider.future);
      final espera = repositorio.respuestaListar = Completer<void>();
      PaginaPedidos? vista;
      AsyncValue<PaginaPedidos>? lectura;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              final observada = observarPedidos(ref);
              vista = observada.pagina;
              lectura = observada.lectura;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(vista?.pedidos, hasLength(3));

      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
      await tester.pump();

      expect(lectura!.isLoading, isTrue);
      expect(vista, isNull, reason: 'no muestra los pedidos del anterior');

      espera.complete();
      await tester.pumpAndSettle();
      expect(vista?.distribuidorId, 'd2');
      expect(repositorio.llamadasListar.last.distribuidorId, 'd2');
      expect(repositorio.llamadasListar.last.clienteId, 'cn-d2');
    });

    test('el filtro vuelve a Todos al cambiar de distribuidor', () async {
      container = montar();
      container
          .read(filtroPedidosActualProvider.notifier)
          .fijar(FiltroPedidos.cancelados);
      expect(
        container.read(filtroPedidosActualProvider),
        FiltroPedidos.cancelados,
      );

      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));

      expect(container.read(filtroPedidosActualProvider), FiltroPedidos.todos);
    });
  });

  test(
    'un fallo de la primera página llega como error, sin reintentos',
    () async {
      repositorio.errorListar = Exception('sin red');
      container = montar();

      await expectLater(
        container.read(listaPedidosProvider.future),
        throwsA(isA<Exception>()),
      );
      expect(repositorio.llamadasListar, hasLength(1));
    },
  );
}
