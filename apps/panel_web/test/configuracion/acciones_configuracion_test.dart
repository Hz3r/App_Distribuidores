import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_web/src/features/configuracion/domain/configuracion_repositorio.dart';
import 'package:panel_web/src/features/configuracion/presentation/configuracion_providers.dart';
import 'package:panel_web/src/shared/imagenes.dart';
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';

import '../soporte/dobles.dart';
import '../soporte/dobles_configuracion.dart';

void main() {
  late ConfiguracionDoble repositorio;
  late ProviderContainer contenedor;

  void crear(ConfigTema tema) {
    repositorio = ConfiguracionDoble(
      distribuidor: distribuidorDePrueba(tema: tema),
    );
    contenedor = ProviderContainer(
      overrides: [
        controlAccesoProvider.overrideWith(
          () => ControlAccesoFalso(
            accesoCon(
              membresia('d1').copyWith(distribuidor: repositorio.distribuidor),
            ),
          ),
        ),
        configuracionRepositorioProvider.overrideWithValue(repositorio),
      ],
    );
    addTearDown(contenedor.dispose);
  }

  AccionesConfiguracion acciones() =>
      contenedor.read(accionesConfiguracionProvider);

  ConfigTema? temaEnAcceso() =>
      contenedor.read(membresiaActivaProvider)?.distribuidor?.configTema;

  Future<void> guardar(
    CambioImagen logo, {
    String nombre = 'Licores',
    DatosMarcaApp? app,
  }) => acciones().guardarMarca(
    nombreComercial: nombre,
    colorPrimario: '#0F766E',
    colorSecundario: '#F2A900',
    logo: logo,
    app: app,
  );

  DatosMarcaApp marcaApp(CambioImagen logo) => DatosMarcaApp(
    colorPrimario: '#C2410C',
    colorSecundario: '#5B21B6',
    logo: logo,
  );

  /// Logo de la app subido por el panel, distinto del de [urlLogoD1].
  const urlLogoAppD1 =
      'https://demo.supabase.co/storage/v1/object/public/catalogo/d1/marca/logo-2.png';

  test('mantener el logo guarda el tema con el mismo logo y no borra nada', () async {
    crear(const ConfigTema(logoUrl: urlLogoD1));

    await guardar(const MantenerImagen(), nombre: '  Licores del Norte  ');

    expect(repositorio.llamadas, [
      'guardarTema d1 nombre=Licores del Norte logo=$urlLogoD1 #0F766E #F2A900',
    ]);
    expect(temaEnAcceso()?.colorPrimario, '#0F766E');
  });

  test('un logo nuevo se sube, se guarda y se borra el anterior', () async {
    crear(const ConfigTema(logoUrl: urlLogoD1));

    await guardar(NuevaImagen(pngDePrueba));

    final nuevo = temaEnAcceso()?.logoUrl;
    expect(nuevo, endsWith('/catalogo/d1/marca/logo-nuevo-1.png'));
    expect(repositorio.llamadas, [
      'subirLogo d1 png ${pngDePrueba.length}',
      'guardarTema d1 nombre=Licores logo=$nuevo #0F766E #F2A900',
      'borrarArchivo d1/marca/logo-1.png',
    ]);
  });

  test(
    'si el guardado falla, borra lo recién subido y conserva el anterior',
    () async {
      crear(const ConfigTema(logoUrl: urlLogoD1));
      repositorio.fallarEn = 'guardarTema';

      await expectLater(
        guardar(NuevaImagen(pngDePrueba)),
        throwsA(isA<ErrorConfiguracion>()),
      );

      expect(repositorio.llamadas, [
        'subirLogo d1 png ${pngDePrueba.length}',
        'borrarArchivo d1/marca/logo-nuevo-1.png',
      ]);
      expect(temaEnAcceso()?.logoUrl, urlLogoD1);
    },
  );

  test(
    'si no se puede borrar el logo anterior, igual queda guardado',
    () async {
      crear(const ConfigTema(logoUrl: urlLogoD1));
      repositorio.fallarEn = 'borrarArchivo';

      await guardar(const QuitarImagen());

      expect(repositorio.llamadas.single, startsWith('guardarTema d1'));
      expect(temaEnAcceso()?.logoUrl, isNull);
    },
  );

  test('quitar un logo que no subió el panel no intenta borrarlo', () async {
    crear(const ConfigTema(logoUrl: 'https://otro.com/logo.png'));

    await guardar(const QuitarImagen());

    expect(repositorio.llamadas, hasLength(1));
    expect(temaEnAcceso()?.logoUrl, isNull);
  });

  group('marca individual (panel y app distintos)', () {
    test('al separar las marcas, la app empieza con el logo de siempre y no '
        'se borra nada', () async {
      crear(const ConfigTema(logoUrl: urlLogoD1));

      await guardar(
        const MantenerImagen(),
        app: marcaApp(const MantenerImagen()),
      );

      expect(repositorio.llamadas, [
        'guardarTema d1 nombre=Licores logo=$urlLogoD1 #0F766E #F2A900 '
            'app: logo=$urlLogoD1 #C2410C #5B21B6',
      ]);
      expect(temaEnAcceso()?.marcaDeLaApp.colorPrimario, '#C2410C');
      expect(temaEnAcceso()?.colorPrimario, '#0F766E');
    });

    test('un logo nuevo para la app se sube y deja el del panel', () async {
      crear(const ConfigTema(logoUrl: urlLogoD1));

      await guardar(
        const MantenerImagen(),
        app: marcaApp(NuevaImagen(pngDePrueba)),
      );

      final logoApp = temaEnAcceso()?.marcaDeLaApp.logoUrl;
      expect(logoApp, endsWith('/catalogo/d1/marca/logo-nuevo-1.png'));
      expect(temaEnAcceso()?.logoUrl, urlLogoD1);
      expect(repositorio.llamadas, [
        'subirLogo d1 png ${pngDePrueba.length}',
        'guardarTema d1 nombre=Licores logo=$urlLogoD1 #0F766E #F2A900 '
            'app: logo=$logoApp #C2410C #5B21B6',
      ]);
    });

    test('cambiar el logo del panel no borra el anterior si la app todavía '
        'lo usa', () async {
      crear(const ConfigTema(logoUrl: urlLogoD1));

      await guardar(
        NuevaImagen(pngDePrueba),
        app: marcaApp(const MantenerImagen()),
      );

      expect(temaEnAcceso()?.marcaDeLaApp.logoUrl, urlLogoD1);
      expect(
        repositorio.llamadas.where((l) => l.startsWith('borrarArchivo')),
        isEmpty,
      );
    });

    test(
      'quitar el logo de la app borra su archivo y deja el del panel',
      () async {
        crear(
          const ConfigTema(
            logoUrl: urlLogoD1,
            app: MarcaApp(logoUrl: urlLogoAppD1),
          ),
        );

        await guardar(
          const MantenerImagen(),
          app: marcaApp(const QuitarImagen()),
        );

        expect(temaEnAcceso()?.marcaDeLaApp.logoUrl, isNull);
        expect(temaEnAcceso()?.logoUrl, urlLogoD1);
        expect(repositorio.llamadas.last, 'borrarArchivo d1/marca/logo-2.png');
      },
    );

    test('al volver a una sola marca, la app toma la del panel y se borra el '
        'logo que era solo de la app', () async {
      crear(
        const ConfigTema(
          logoUrl: urlLogoD1,
          app: MarcaApp(logoUrl: urlLogoAppD1, colorPrimario: '#C2410C'),
        ),
      );

      await guardar(const MantenerImagen());

      expect(temaEnAcceso()?.esIndividual, isFalse);
      expect(temaEnAcceso()?.marcaDeLaApp.logoUrl, urlLogoD1);
      expect(repositorio.llamadas, [
        'guardarTema d1 nombre=Licores logo=$urlLogoD1 #0F766E #F2A900',
        'borrarArchivo d1/marca/logo-2.png',
      ]);
    });

    test('si el guardado falla, borra los dos logos recién subidos', () async {
      crear(const ConfigTema(logoUrl: urlLogoD1));
      repositorio.fallarEn = 'guardarTema';

      await expectLater(
        guardar(
          NuevaImagen(pngDePrueba),
          app: marcaApp(NuevaImagen(pngDePrueba)),
        ),
        throwsA(isA<ErrorConfiguracion>()),
      );

      expect(repositorio.llamadas, [
        'subirLogo d1 png ${pngDePrueba.length}',
        'subirLogo d1 png ${pngDePrueba.length}',
        'borrarArchivo d1/marca/logo-nuevo-1.png',
        'borrarArchivo d1/marca/logo-nuevo-2.png',
      ]);
      expect(temaEnAcceso()?.logoUrl, urlLogoD1);
      expect(temaEnAcceso()?.esIndividual, isFalse);
    });

    test('si falla la subida del logo de la app, borra el del panel recién '
        'subido', () async {
      crear(const ConfigTema());
      var subidas = 0;
      repositorio.alSubir = () {
        subidas++;
        if (subidas == 2) {
          throw const ErrorConfiguracion(MotivoErrorConfiguracion.desconocido);
        }
      };

      await expectLater(
        guardar(
          NuevaImagen(pngDePrueba),
          app: marcaApp(NuevaImagen(pngDePrueba)),
        ),
        throwsA(isA<ErrorConfiguracion>()),
      );

      expect(
        repositorio.llamadas.last,
        'borrarArchivo d1/marca/logo-nuevo-1.png',
      );
    });
  });

  test('un archivo que no es imagen no se sube', () async {
    crear(const ConfigTema());

    await expectLater(
      guardar(NuevaImagen(Uint8List.fromList('%PDF-1.7'.codeUnits))),
      throwsA(
        isA<ErrorConfiguracion>().having(
          (e) => e.motivo,
          'motivo',
          MotivoErrorConfiguracion.datoInvalido,
        ),
      ),
    );
    expect(repositorio.llamadas, isEmpty);
  });

  test('guardarNegocio actualiza el distribuidor del acceso', () async {
    crear(const ConfigTema());

    await acciones().guardarNegocio(
      const DatosNegocio(nombre: 'Licores SAC', telefono: ''),
    );

    final distribuidor = contenedor.read(membresiaActivaProvider)?.distribuidor;
    expect(distribuidor?.nombre, 'Licores SAC');
    expect(distribuidor?.telefono, isNull);
  });

  test('mensajes de error en lenguaje simple', () {
    expect(
      mensajeDeConfiguracion(
        const ErrorConfiguracion(MotivoErrorConfiguracion.sinPermiso),
      ),
      contains('administrador'),
    );
    expect(mensajeDeConfiguracion(StateError('x')), contains('conexión'));
  });
}
