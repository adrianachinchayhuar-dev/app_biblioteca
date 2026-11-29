# Mi Biblioteca – CRUD con SQLite en Flutter

Aplicación móvil Android desarrollada en Flutter para el curso de Desarrollo Multiplataforma (Laboratorio de Base de Datos, Semana 13).

Administra una biblioteca personal de libros con un **CRUD completo sobre SQLite local** (librería `sqflite`). Los datos se guardan en el propio celular; internet solo se usa para descargar las portadas (Open Library) y las fuentes de texto la primera vez.

## Funcionalidades

- **Crear** libros con título, autor, género, año, páginas, estado de lectura, calificación, ISBN/URL de portada, reseña y recordatorio.
- **Leer** la lista de libros con búsqueda, filtros por estado y género, y cambio entre cuadrícula y lista.
- **Editar** cualquier dato de un libro, incluido el progreso de lectura.
- **Eliminar** un libro con confirmación.
- Calendario con recordatorios de lectura y notificaciones locales.
- Estadísticas de lectura (meta anual, libros por estado y por género).
- Modo claro y modo oscuro.
- Al primer arranque se precargan 12 libros de ejemplo.

## Requisitos

| Herramienta | Versión / nota |
|---|---|
| Flutter SDK | 3.35.3 (canal stable) o compatible |
| Android Studio | Con Android SDK, Build-Tools y Command-line Tools instalados |
| Dispositivo | Celular Android (o emulador) con Android 8.0 o superior |
| Internet | Solo para portadas y fuentes la primera vez |

> La app es **solo para Android**. SQLite con `sqflite` no funciona en Flutter Web.

Comprueba tu instalación con:

```
flutter doctor
```

El apartado de Android debe aparecer sin errores graves.

## Cómo levantar el proyecto

1. **Clonar el repositorio**

   ```
   git clone <URL-DEL-REPOSITORIO>
   cd app_biblioteca
   ```

2. **Instalar las dependencias**

   ```
   flutter pub get
   ```

3. **Preparar el celular**
   - Activa las *Opciones de desarrollador* (toca 7 veces el *Número de compilación* en Acerca del teléfono).
   - Activa la **Depuración USB** y conecta el celular con un cable que transmita datos.
   - Acepta el aviso «¿Permitir depuración USB?» en la pantalla del celular.

4. **Verificar que Flutter ve el dispositivo**

   ```
   flutter devices
   ```

   Debe aparecer tu celular con el tipo `mobile`.

5. **Ejecutar la app**

   ```
   flutter run -d <ID-DEL-DISPOSITIVO>
   ```

   El primer arranque tarda varios minutos porque Gradle compila el proyecto. Las siguientes ejecuciones son mucho más rápidas.

### Alternativa: instalar el APK sin cable

```
flutter build apk --debug
```

El archivo se genera en `build/app/outputs/flutter-apk/app-debug.apk`. Pásalo al celular e instálalo (si lo pide, permite instalar apps de orígenes desconocidos).

## Recordatorios y notificaciones

- En Android 13 o superior, acepta el permiso de notificaciones cuando la app lo pida.
- En Android 12 o superior, activa en *Ajustes → Apps → Mi Biblioteca → Alarmas y recordatorios* el permiso para alarmas exactas. Si no, el recordatorio puede no llegar a la hora indicada.

## Ver la base de datos SQLite

La base de datos se llama `biblioteca.db` y tiene la tabla `libros`. Para verla con la app en ejecución:

1. Abre Android Studio y ve a **View → Tool Windows → App Inspection**.
2. Elige tu celular y el proceso `pe.tecsup.appbiblioteca`.
3. Abre la pestaña **Database Inspector** y haz doble clic en la tabla `libros`.

Las consultas SQL en Database Inspector se escriben sin punto y coma final, por ejemplo: `SELECT * FROM libros`.

## Tecnologías

- Flutter y Dart
- SQLite con `sqflite` y `path`
- `cached_network_image` (portadas), `google_fonts` (tipografías) y `table_calendar` (calendario)
- `flutter_local_notifications` y `timezone` (recordatorios)
- `shared_preferences` (modo oscuro y preferencias)

El detalle completo de versiones está en `pubspec.yaml`.

## Solución de problemas

| Problema | Qué hacer |
|---|---|
| `flutter devices` no muestra el celular | Revisa el cable, la Depuración USB y el aviso de autorización en el celular; reinicia adb con `adb kill-server` y `adb start-server` |
| Falla el primer build en Gradle | Es normal que tarde: descarga componentes del SDK. Verifica que Build-Tools esté instalado en Android Studio |
| El aviso de licencias en `flutter doctor` | Suele no impedir compilar; si el build lo exige, acepta las licencias desde Android Studio (SDK Manager) |
| No llega la notificación | Activa el permiso de notificaciones y de alarmas y recordatorios para la app |