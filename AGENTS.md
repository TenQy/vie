# AGENTS.md — Reglas de Trabajo para Vie

> Guía de colaboración adaptada a cómo se construye este proyecto. Respétala en cada sesión.

---

## 1. Forma de Trabajo (Prioridad Máxima)

- **Paso a paso, sin adelantarse:** haz **únicamente** el cambio pedido en ese turno. No rediseñes ni modifiques otras pantallas, widgets o módulos por iniciativa propia.
- **Primero proponer cuando se pidan ideas:** si el usuario pide opciones o brainstorm, responde con ideas concretas y espera confirmación antes de editar archivos.
- **Construir con cariño y detalle:** priorizar acabados limpios, animaciones suaves y coherencia visual. Aunque Vie sea una app personal (y futuro portafolio), los detalles estéticos importan tanto como la arquitectura.
- **No hacer `git push` sin confirmación explícita.** Los commits solo se crean cuando el usuario lo pide.

---

## 2. Identidad de Diseño ("Hielo / Escarcha")

- La marca visual general de **Vie** (aplicable a toda la app) gira en torno al **hielo**: tonos obsidiana profundos, Electric Celeste / cyan frío, efectos cristalinos, facetas, nieve, escarcha y animaciones sutiles de congelación.
- Cada decisión visual aprobada se documenta en:
  - `docs/design/DESIGN_SYSTEM.md` (sistema global de Vie)
  - `docs/design/FINANCES_UI.md` (decisiones específicas de Finanzas)
- Los efectos secundarios y micro-interacciones se diseñan y agregan **uno por uno** cuando el usuario lo indique.

---

## 3. Estándares Técnicos (resumen de `docs/ARCHITECTURE.md`)

- **Arquitectura:** Clean Architecture por feature (`domain` Dart puro, `data`, `presentation`), offline-first con Drift/SQLite y Riverpod 2.x.
- **Idioma:** código en **inglés**; textos de UI y docs en **español**.
- **Tamaño:** objetivo máx. **200 líneas** por archivo y **30 líneas** por método cuando sea razonable.
- **Changelog (`CHANGELOG.md` y `app/assets/changelog.md`):** mantener ambos sincronizados, siempre en **español**, usando únicamente las categorías necesarias (`Novedades`, `Mejoras`, `Diseño`, `Correcciones`; añadir `Eliminado` o `Cambios importantes` solo si aplica). Redactar cada punto en **lenguaje humano, corto y sin jerga técnica**, explicando qué se puede hacer con la app o qué problema se resolvió (sin nombres de clases, tablas, archivos, flags ni conceptos internos).
- **Módulo `exercise`:** pospuesto temporalmente y oculto en navegación; **no modificarlo** salvo indicación explícita.
- **Verificación:** al terminar cambios en código Dart, ejecutar `flutter analyze --no-fatal-infos` (0 errores, 0 advertencias) y las pruebas relevantes (`flutter test`).
- **Auditoría post-bloque:** después de cerrar varios cambios o terminar una sección/pantalla completa, realizar una auditoría **sin modificar cómo se ve ni cómo funciona la app** revisando:
  1. Código muerto, imports/widgets/métodos sin uso o residuos de versiones anteriores.
  2. Código repetido (UI, helpers, colores literales o lógica duplicada) que convenga extraer/centralizar.
  3. Archivos (>200 líneas) o métodos (>30 líneas) demasiado extensos o complejos.
  4. Mejoras de arquitectura, acoplamiento entre capas (`domain` puro) y consistencia de tokens de diseño.
  5. Casos borde y brechas de pruebas (ej. migraciones Drift, estados vacíos o borrado/archivado en cascada).
  6. Seguridad/integridad de datos (ej. atomicidad en transacciones SQLite, validaciones de montos/límites y manejo de errores).
  Primero reportar hallazgos priorizados y esperar confirmación antes de refactorizar.

---

## 4. Notas del Entorno Local (Windows)

- `flutter` / `dart` viven en `D:\dev\flutter\bin` (SDK 3.47+).
- Iconos: se usa `lucide_icons_flutter` (no `lucide_icons`).
- Android: Gradle `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20`, NDK `28.2.13676358`, `platforms/android-34..36` instalados en `D:\Android\Sdk`.
