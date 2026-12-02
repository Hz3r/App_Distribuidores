import 'package:app_movil/src/config/rutas.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/montar_cliente.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';

void main() {
  late UsuariosNegocioRepositorioFijo usuarios;

  setUp(() {
    usuarios = UsuariosNegocioRepositorioFijo([
      usuarioDePrueba('p1', nombre: 'José Ramírez', telefono: '51987654321'),
      usuarioDePrueba(
        'p2',
        nombre: 'Ana Torres',
        estado: EstadoMembresia.suspendida,
        desde: DateTime.utc(2025, 3, 2, 15),
      ),
    ]);
  });

  Future<void> montar(WidgetTester tester) => montarCliente(
    tester,
    repositorio: CatalogoRepositorioVacio(),
    usuarios: usuarios,
    ubicacion: AppRutas.usuariosNegocio,
  );

  testWidgets('lista a las personas de la bodega y marca a quien mira', (
    tester,
  ) async {
    await montar(tester);

    expect(find.text('Usuarios del negocio'), findsOneWidget);
    expect(usuarios.lecturas, ['d1']);
    expect(
      find.text('2 personas hacen pedidos a nombre de Bodega Don Pepe.'),
      findsOneWidget,
    );
    expect(find.text('José Ramírez (tú)'), findsOneWidget);
    expect(find.text('51987654321'), findsOneWidget);
    expect(find.text('Desde el 20 nov'), findsOneWidget);
    expect(find.text('Ana Torres'), findsOneWidget);
    expect(find.text('Desde el 2 mar 2025'), findsOneWidget);
    expect(find.text('Suspendido'), findsOneWidget);
    // Iniciales, sin foto.
    expect(find.text('JR'), findsOneWidget);
    expect(find.text('AT'), findsOneWidget);
    expect(
      find.textContaining('Pídele a tu distribuidor un código de invitación'),
      findsOneWidget,
    );
  });

  testWidgets('con una sola persona lo dice en singular', (tester) async {
    usuarios.usuarios = [usuarioDePrueba('p1', nombre: '')];
    await montar(tester);

    expect(
      find.text('1 persona hace pedidos a nombre de Bodega Don Pepe.'),
      findsOneWidget,
    );
    expect(find.text('Sin nombre (tú)'), findsOneWidget);
  });

  testWidgets('si no cargan, "Reintentar" los vuelve a leer', (tester) async {
    usuarios.error = Exception('sin red');
    await montar(tester);

    expect(
      find.text('No pudimos cargar los usuarios de tu negocio.'),
      findsOneWidget,
    );

    usuarios.error = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('José Ramírez (tú)'), findsOneWidget);
  });
}
