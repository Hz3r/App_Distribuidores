# App Distribuidores

SaaS de pedidos B2B para pequeños distribuidores. El piloto es un distribuidor de licores:
sus clientes (bodegas y licorerías) ven stock y precios mayoristas en la app, compran, y el
distribuidor recibe una notificación y despacha (recojo o repartidor).

## Estructura

```
apps/
  app_movil/     App Flutter (Android e iOS): rol cliente y rol repartidor
  panel_web/     Panel Flutter Web del distribuidor (rol admin)
  app_unica/     La app que se instala en Android: según la cuenta, abre app_movil o panel_web
packages/
  core/          Modelos, cliente Supabase, tema y utilidades compartidas
supabase/
  migrations/    Esquema de BD (SQL versionado)
  functions/     Edge Functions
  seed.sql       Datos de prueba para local y DEV
  tests/         Pruebas SQL (reglas de negocio, RLS y permisos)
docs/            Arquitectura, flujo de Git y contrato de datos
env/             Entornos (los reales están ignorados por git)
```

Documentación:
- [Arquitectura](docs/arquitectura.md)
- [Flujo de Git](docs/flujo-git.md)
- [Contrato de datos (BORRADOR)](docs/contrato.md)

## Requisitos

| Herramienta | Versión | Notas |
|---|---|---|
| Git | reciente | |
| FVM | 4.x | Gestiona la versión de Flutter del proyecto |
| Flutter | **3.50.0** (vía FVM) | Fijada en `.fvmrc` |
| Dart | 3.14 (incluido con Flutter) | |
| Supabase CLI | reciente | Solo para trabajar en local (`db:reset`) |
| Docker | reciente | Lo necesita `supabase start` |
| Android SDK | — | Solo para compilar APK |
| Xcode | — | Solo para iOS. Requiere macOS. |
| Chrome | — | Para el panel web |

Instalar FVM:

```bash
dart pub global activate fvm
```

## Desde cero

### 1. Clonar y fijar Flutter

```bash
git clone https://github.com/Hz3r/App_Distribuidores.git
cd App_Distribuidores
git checkout main

fvm install 3.50.0
fvm use 3.50.0
```

Después de `fvm use`, usa `fvm flutter` y `fvm dart`, o agrega `.fvm/flutter_sdk/bin` al PATH. VS Code ya apunta a `.fvm/flutter_sdk` (`.vscode/settings.json`).

### 2. Crear tu archivo de entorno

```bash
cp env/dev.example.json env/dev.json
```

Edita `env/dev.json` y pon la URL y la **publishable key** de DEV (pídela a Jair). No pongas nunca la secret key.

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
}
```

`env/dev.json` y `env/prod.json` están en `.gitignore`. **Nunca los subas al repo.**

### 3. Instalar dependencias y generar código

```bash
dart pub global activate melos   # opcional: para usar `melos` directo
flutter pub get                  # resuelve el workspace completo
dart run melos run gen           # genera freezed, json_serializable y riverpod
```

### 4. Verificar

```bash
dart run melos run analyze
dart run melos run test
```

### 5. Ejecutar

```bash
dart run melos run run:movil     # app móvil con env/dev.json
dart run melos run run:web       # panel web en Chrome con env/dev.json
```

En VS Code usa el panel **Run and Debug** (o `F5`) con una de estas configuraciones:
**App móvil en Chrome (dev)**, **App móvil en dispositivo (dev)** o **Panel web (dev)**.

> No uses el botón "Run" que aparece sobre `main()`: no pasa `env/dev.json` y la app muestra
> "Falta la configuración de Supabase". Lo mismo pasa con `flutter run` sin
> `--dart-define-from-file`.

Para la app móvil en Chrome desde la terminal:

```bash
cd apps/app_movil
flutter run -d chrome --dart-define-from-file=../../env/dev.json
```

### 6. APK para el celular (`app_unica`)

Una sola app para todos: se ingresa con la misma pantalla y, según la cuenta, abre el panel
(admin o vendedor) o la app del cliente (cliente o repartidor). Quien tiene de las dos, elige.

```bash
cd apps/app_unica
flutter build apk --release --dart-define-from-file=../../env/dev.json
```

Queda en `apps/app_unica/build/app/outputs/flutter-apk/app-release.apk`.

**Firma.** Android solo actualiza una app si el APK nuevo lleva la misma firma que el instalado.
Para que sirva el de cualquiera de las laptops, los dos socios usan la misma clave: copia
`key.properties` y `distribuidores.jks` en `apps/app_unica/android/`. No van al repositorio (están
en `.gitignore`): pídeselos a tu socio por fuera y guarda una copia, porque sin esa clave no se
puede actualizar la app una vez publicada. Sin ellos, el APK se firma con la clave de depuración de
tu laptop y solo sirve para probar.

## Comandos de Melos

| Comando | Qué hace |
|---|---|
| `dart run melos bootstrap` | Resuelve dependencias del workspace |
| `dart run melos run analyze` | Analiza todos los paquetes |
| `dart run melos run format` | Verifica formato (no modifica). Para aplicar: `dart format apps packages` |
| `dart run melos run test` | Corre los tests de cada paquete |
| `dart run melos run gen` | Corre build_runner en todos los paquetes |
| `dart run melos run run:movil` | Ejecuta la app móvil (DEV) |
| `dart run melos run run:web` | Ejecuta el panel web (DEV) |
| `dart run melos run db:reset` | Reinicia la BD local de Supabase (`supabase db reset`) |
| `dart run melos run db:test` | Corre las pruebas SQL (`bash supabase/tests/run.sh`) |

## Supabase

### Local (recomendado para probar cambios de BD)

Requiere Docker y Supabase CLI.

```bash
supabase start
dart run melos run db:reset      # aplica migraciones y seed
```

### Pruebas SQL

Solo requieren PostgreSQL (16 o 17) y `psql`; no hacen falta Docker ni Supabase CLI. Aplican las
migraciones sobre una base temporal (`distribuidores_test`), corren las pruebas y al final cargan
el seed. Usan `PGHOST`, `PGPORT`, `PGUSER` y `PGPASSWORD` del entorno y terminan con `TODO OK`.

```bash
bash supabase/tests/run.sh       # todo: migraciones, pruebas y seed
bash supabase/tests/run.sh 3     # solo las primeras 3 migraciones y sus pruebas
dart run melos run db:test       # igual que la primera línea
```

En CI corren en el job `sql` (Postgres 17). Detalle en [docs/contrato.md](docs/contrato.md), sección 8.

### Proyecto DEV

- Ref: `srsrgkwkbhhpdhaeiqyt`
- Las migraciones `20261122…` ya están aplicadas en DEV. Las nuevas se aplican (`supabase db push`)
  cuando pasan `supabase/tests/run.sh` y CI.

```bash
supabase login                                          # lo ejecuta cada socio
supabase link --project-ref srsrgkwkbhhpdhaeiqyt        # pide la contraseña de la BD
```

## Notificaciones push (Firebase)

La app móvil manda los avisos de los pedidos también como notificación push. Sin configurar
Firebase la app funciona igual: los avisos se ven dentro de la app (campana y "Notificaciones").

El código ya está; falta lo que no puede ir al repositorio. Una sola vez por entorno:

**1. Proyecto de Firebase.** Crea el proyecto y registra las dos apps:

- Android: paquete `com.example.app_distribuidores`.
- iOS: bundle `com.example.appDistribuidores`.

No hace falta `flutterfire configure`, ni `google-services.json`, ni `GoogleService-Info.plist`:
Firebase se inicia desde Dart con los valores del entorno.

**2. Valores en `env/dev.json`** (ignorado por git). Son los datos públicos de cada app, los
mismos que traen esos dos archivos:

```json
{
  "FIREBASE_PROJECT_ID": "...",
  "FIREBASE_MESSAGING_SENDER_ID": "...",
  "FIREBASE_ANDROID_API_KEY": "...",
  "FIREBASE_ANDROID_APP_ID": "1:...:android:...",
  "FIREBASE_IOS_API_KEY": "...",
  "FIREBASE_IOS_APP_ID": "1:...:ios:...",
  "FIREBASE_IOS_BUNDLE_ID": "com.example.appDistribuidores"
}
```

Si faltan los de una plataforma, esa plataforma queda sin push y lo demás funciona.

**3. Secretos de la Edge Function** `enviar-push` (Supabase CLI). La cuenta de servicio se
descarga en Firebase → Configuración del proyecto → Cuentas de servicio. **Nunca al repo.**

```bash
supabase secrets set PUSH_SECRETO="<un texto largo al azar>"
supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat cuenta-de-servicio.json)"
supabase functions deploy enviar-push
```

**4. Dirección y secreto en Vault**, para que la base sepa a quién llamar. Es lo único que se
escribe en la base fuera de una migración, porque son secretos:

```sql
select vault.create_secret('https://<ref>.supabase.co/functions/v1/enviar-push', 'push_funcion_url');
select vault.create_secret('<el mismo PUSH_SECRETO>', 'push_secreto');
```

Mientras no existan, el trigger de la migración 12 no hace nada.

**5. Solo iOS:** sube la clave APNs a Firebase (Cloud Messaging) y activa en Xcode las
capacidades *Push Notifications* y *Background Modes → Remote notifications* del target Runner.

Cómo funciona, de punta a punta: `docs/contrato.md`, sección 7 ("Notificaciones push").

## Flujo de trabajo

Ramas cortas desde `main` y Pull Request. La aprobación del otro socio es opcional. Ver [docs/flujo-git.md](docs/flujo-git.md).
