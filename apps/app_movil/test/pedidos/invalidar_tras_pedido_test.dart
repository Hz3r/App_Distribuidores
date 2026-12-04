import 'package:app_movil/src/features/pagos/presentation/cuenta_providers.dart';
import 'package:app_movil/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/montar_cliente.dart';
import '../pagos/fabricas_pagos.dart';
import '../soporte/dobles_cliente.dart';

void main() {
  testWidgets('invalidarTrasPedido vuelve a leer la deuda y los pagos', (
    tester,
  ) async {
    final cuenta = CuentaRepositorioFijo(
      pedidos: [pedidoConSaldo('a', numero: 7, total: 5000)],
    );
    final (router: _, :container) = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioVacio(),
      cuenta: cuenta,
    );
    // Como lo haría una pantalla que los muestra.
    container
      ..listen(estadoCuentaProvider, (_, _) {})
      ..listen(listaPagosProvider, (_, _) {});
    await container.read(estadoCuentaProvider.future);
    await container.read(listaPagosProvider.future);
    expect(cuenta.llamadasPedidos, hasLength(1));
    expect(cuenta.llamadasPagos, hasLength(1));

    cuenta.pedidos = [pedidoConSaldo('a', numero: 7, total: 9000)];
    // Lo que hacen enviar y cancelar un pedido.
    container.read(Provider<void>(invalidarTrasPedido));
    final estado = await container.read(estadoCuentaProvider.future);
    await container.read(listaPagosProvider.future);

    expect(cuenta.llamadasPedidos, hasLength(2));
    expect(cuenta.llamadasPagos, hasLength(2));
    expect(estado.estadoA(ahoraDePrueba).deudaCentimos, 9000);
  });
}
