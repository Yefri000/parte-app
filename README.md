# PARTE!! — Control de efectivos

Aplicación Android (Flutter) para tomar, generar, guardar y compartir partes de los
residentes de una institución militar. Funciona sin internet; todos los datos se
guardan en SQLite dentro del teléfono.

## Uso rápido

1. **Primer inicio:** escriba el nombre del controlador y pulse COMENZAR.
2. **Configuración › CARGAR DATOS:** seleccione un `.xlsx` con las hojas
   `ESTUDIANTES` (NOMBRE, AÑO) y `OFICIALES` (NOMBRE). Revise el resumen y confirme.
   Hay un ejemplo en `plantilla/plantilla_parte.xlsx`.
3. **Tomar parte:** elija al capitán de servicio → entre a cada grupo → toque
   Falta / Permiso / Guardia / No forma (tocar de nuevo la quita). Todo se guarda al instante.
4. **GENERAR PARTE:** vista previa con EDITAR PARTE, COMPARTIR y GUARDAR Y SALIR.
5. **Historial:** partes de los últimos 14 días; se pueden abrir, editar y volver a compartir.
   Los partes más antiguos se eliminan solos (nunca estudiantes, oficiales, grupos ni configuración).

## Estructura

```
lib/
  database/      esquema SQLite (tablas, claves foráneas, índices)
  models/        Grupo, Estudiante, Oficial, Parte, DetalleParte, Situacion, ParteTotales
  repositories/  acceso a datos con transacciones
  services/      cálculos del parte, texto para compartir, importación Excel, preferencias
  screens/       inicio, tomar parte, historial, configuración
  widgets/       componentes reutilizables
  theme/         paleta Military Minimal — Khaki Edition
  utils/         textos, fechas, etiquetas de año
test/            pruebas unitarias, de base de datos y del flujo completo de la interfaz
```

## Desarrollo

```powershell
flutter analyze
flutter test
```

**Compilar el APK:** Java no admite `!` en las rutas y el disco C: tiene poco
espacio, así que se compila desde una copia en D: (sin `!` en la ruta):

```powershell
robocopy "C:\Users\Yefri Antony\Desktop\PARTE!!" D:\parte_build /MIR /XD build .dart_tool .idea
$env:GRADLE_USER_HOME="D:\gradle_home"; $env:TEMP="D:\jtmp"; $env:TMP="D:\jtmp"
$env:JAVA_TOOL_OPTIONS="-Djdk.net.unixdomain.tmpdir=D:\jtmp -Djava.io.tmpdir=D:\jtmp"
cd D:\parte_build; flutter build apk --release
```

El APK queda en `D:\parte_build\build\app\outputs\flutter-apk\app-release.apk`
(copia lista en `apk\PARTE.apk`).
