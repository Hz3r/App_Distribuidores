import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/shared/tema_app.dart';
import 'package:app_movil/src/shared/widgets/logo_distribuidor.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';

/// La marca de "Licores del Norte" tal como la guarda el panel.
const licores = ConfigTema(
  nombre: 'Licores del Norte',
  colorPrimario: '#15803D',
  colorSecundario: '#F2A900',
);

const verde = Color(0xFF15803D);
const ambar = Color(0xFFF2A900);

void main() {
  group('colorDeHex', () {
    test('lee #RRGGBB con o sin #, en mayúsculas o minúsculas', () {
      expect(colorDeHex('#15803D'), verde);
      expect(colorDeHex('15803d'), verde);
      expect(colorDeHex('  #F2A900 '), ambar);
    });

    test('lo que no tiene esa forma es null', () {
      for (final malo in ['', '#FFF', 'verde', '#15803D80', '#GGGGGG']) {
        expect(colorDeHex(malo), isNull, reason: '"$malo"');
      }
    });
  });

  group('contraste y legibilidad', () {
    test('contraste va de 1 a 21 y no depende del orden', () {
      expect(contraste(Colors.white, Colors.white), closeTo(1, 0.001));
      expect(contraste(Colors.black, Colors.white), closeTo(21, 0.001));
      expect(contraste(verde, Colors.white), contraste(Colors.white, verde));
    });

    test('sobre un color oscuro se escribe en blanco; sobre uno claro, en '
        'oscuro', () {
      expect(colorSobre(verde), Colors.white);
      expect(colorSobre(const Color(0xFF0B2A5B)), Colors.white);
      expect(colorSobre(ambar), ColoresApp.texto);
      expect(colorSobre(const Color(0xFFFFEB3B)), ColoresApp.texto);
    });

    test('un color que ya se lee no cambia; uno claro se oscurece hasta '
        'leerse', () {
      expect(legibleSobre(verde), verde);
      final ambarLegible = legibleSobre(ambar);
      expect(ambarLegible, isNot(ambar));
      expect(contraste(ambarLegible, Colors.white), greaterThanOrEqualTo(4.5));
      // Sigue siendo del mismo tono.
      expect(
        HSLColor.fromColor(ambarLegible).hue,
        closeTo(HSLColor.fromColor(ambar).hue, 2),
      );
      expect(
        contraste(legibleSobre(Colors.white), Colors.white),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('ColoresMarca', () {
    test('con marcas separadas en el panel, la app usa la de la app', () {
      // El panel con un morado; la app de los clientes con la marca de la
      // empresa (config_tema.app).
      const individual = ConfigTema(
        colorPrimario: '#7E22CE',
        colorSecundario: '#14B8A6',
        app: MarcaApp(colorPrimario: '#15803D', colorSecundario: '#F2A900'),
      );

      final marca = ColoresMarca.de(individual);

      expect(marca.primario, verde);
      expect(marca.secundario, ambar);
    });

    test('sin distribuidor es la marca de la app', () {
      expect(ColoresMarca.de(null), ColoresMarca.porDefecto);
      expect(ColoresMarca.porDefecto.primario, ColoresApp.azul);
    });

    test('toma los dos colores del distribuidor y deriva el resto', () {
      final marca = ColoresMarca.de(licores);

      expect(marca.primario, verde);
      expect(marca.sobrePrimario, Colors.white);
      expect(marca.secundario, ambar);
      expect(marca.sobreSecundario, ColoresApp.texto);
      // Un verde muy claro de fondo y, para escribir encima, el verde de la
      // marca apenas oscurecido: sobre ese fondo el original no llega al
      // contraste mínimo.
      expect(marca.suave.computeLuminance(), greaterThan(0.8));
      expect(contraste(marca.texto, marca.suave), greaterThanOrEqualTo(4.5));
      expect(
        HSLColor.fromColor(marca.texto).hue,
        closeTo(HSLColor.fromColor(verde).hue, 2),
      );
      expect(contraste(marca.texto, verde), lessThan(1.3));
    });

    test('con un primario claro todo sigue siendo legible', () {
      final marca = ColoresMarca.de(
        const ConfigTema(colorPrimario: '#FFD400', colorSecundario: '#FFFFFF'),
      );

      expect(marca.primario, const Color(0xFFFFD400));
      expect(marca.sobrePrimario, ColoresApp.texto);
      expect(
        contraste(marca.sobrePrimario, marca.primario),
        greaterThanOrEqualTo(4.5),
      );
      expect(contraste(marca.texto, Colors.white), greaterThanOrEqualTo(4.5));
      expect(contraste(marca.texto, marca.suave), greaterThanOrEqualTo(4.5));
      expect(
        contraste(marca.sobreSecundario, marca.secundario),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('un color mal guardado usa el de la app, sin romper nada', () {
      final marca = ColoresMarca.de(
        const ConfigTema(colorPrimario: 'rojo', colorSecundario: ''),
      );

      expect(marca.primario, ColoresApp.azul);
      expect(marca.secundario, ColoresApp.turquesa);
    });

    test('un config_tema vacío usa los colores por defecto del contrato', () {
      final marca = ColoresMarca.de(ConfigTema.fromJson(const {}));

      expect(marca.primario, const Color(0xFF1F3A5F));
      expect(marca.secundario, ambar);
    });
  });

  group('temaApp', () {
    test('sin distribuidor, el azul de la app', () {
      final tema = temaApp();
      expect(tema.colorScheme.primary, ColoresApp.azul);
      expect(tema.extension<ColoresMarca>(), ColoresMarca.porDefecto);
    });

    test('con distribuidor, su marca en el esquema de colores', () {
      final tema = temaApp(licores);

      expect(tema.colorScheme.primary, verde);
      expect(tema.colorScheme.onPrimary, Colors.white);
      expect(tema.colorScheme.secondary, ambar);
      expect(tema.colorScheme.error, ColoresApp.error);
      expect(tema.extension<ColoresMarca>()?.primario, verde);
    });
  });

  group('en la app', () {
    Membresia bodegaCon(ConfigTema tema) {
      final base = bodegaDePrueba();
      return base.copyWith(
        distribuidor: base.distribuidor!.copyWith(configTema: tema),
      );
    }

    ControlAccesoFijo accesoCon(ConfigTema tema) {
      final bodega = bodegaCon(tema);
      return ControlAccesoFijo(ConAcceso(membresias: [bodega], activa: bodega));
    }

    ThemeData temaDe(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(Scaffold).first));

    testWidgets('la app toma los colores del distribuidor activo', (
      tester,
    ) async {
      final montado = await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        control: accesoCon(licores),
        ubicacion: AppRutas.inicio,
      );

      expect(temaDe(tester).colorScheme.primary, verde);
      // Sin logo: el icono de tienda sobre el color de la marca.
      final avatar = tester.widget<CircleAvatar>(
        find.descendant(
          of: find.byType(LogoDistribuidor),
          matching: find.byType(CircleAvatar),
        ),
      );
      expect(avatar.backgroundColor, verde);

      // La insignia del carrito lleva el color secundario.
      montado.container
          .read(carritoActualProvider.notifier)
          .agregar('p1-caja', 2, disponible: 100);
      await tester.pumpAndSettle();
      final insignia = tester.widget<Badge>(find.byType(Badge).first);
      expect(insignia.backgroundColor, ambar);
      expect(insignia.textColor, ColoresApp.texto);

      // En el catálogo, la categoría elegida va con el primario.
      montado.router.go(AppRutas.catalogo);
      await tester.pumpAndSettle();
      final elegidos = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .where((c) => c.selected);
      expect(elegidos, isNotEmpty);
      for (final chip in elegidos) {
        expect(chip.selectedColor, verde);
        expect(chip.labelStyle?.color, Colors.white);
      }
    });

    testWidgets('al deslizar el inicio llegan los colores nuevos del panel', (
      tester,
    ) async {
      final control = accesoCon(licores);
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        control: control,
        ubicacion: AppRutas.inicio,
      );
      expect(temaDe(tester).colorScheme.primary, verde);

      // El distribuidor cambió su color en el panel.
      final nueva = bodegaCon(licores.copyWith(colorPrimario: '#B91C1C'));
      control.tras = ConAcceso(membresias: [nueva], activa: nueva);
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(control.refrescos, 1);
      expect(temaDe(tester).colorScheme.primary, const Color(0xFFB91C1C));
    });

    testWidgets('con marcas separadas en el panel, la app muestra el color y '
        'el logo de la app', (tester) async {
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        control: accesoCon(
          licores.copyWith(
            colorPrimario: '#7E22CE',
            logoUrl: 'https://ejemplo.test/panel.png',
            app: const MarcaApp(
              colorPrimario: '#15803D',
              colorSecundario: '#F2A900',
              logoUrl: 'https://ejemplo.test/app.png',
            ),
          ),
        ),
        ubicacion: AppRutas.inicio,
      );

      expect(temaDe(tester).colorScheme.primary, verde);
      expect(
        tester.widget<LogoDistribuidor>(find.byType(LogoDistribuidor)).url,
        'https://ejemplo.test/app.png',
      );
    });

    testWidgets('otro distribuidor, otra marca', (tester) async {
      final verdeD1 = bodegaCon(licores);
      final rojoD2 = bodegaDePrueba().copyWith(
        id: 'm-d2',
        distribuidorId: 'd2',
        distribuidor: bodegaDePrueba().distribuidor!.copyWith(
          id: 'd2',
          configTema: const ConfigTema(colorPrimario: '#B91C1C'),
        ),
      );
      final control = ControlAccesoFijo(
        ConAcceso(membresias: [verdeD1, rojoD2], activa: verdeD1),
      );
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioVacio(),
        control: control,
        ubicacion: AppRutas.perfil,
      );
      expect(temaDe(tester).colorScheme.primary, verde);

      control.fijar(ConAcceso(membresias: [verdeD1, rojoD2], activa: rojoD2));
      await tester.pumpAndSettle();

      expect(temaDe(tester).colorScheme.primary, const Color(0xFFB91C1C));
    });
  });
}
