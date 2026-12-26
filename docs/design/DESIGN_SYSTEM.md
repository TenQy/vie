# Vie — Sistema de Diseño Global ("Hielo / Escarcha")

> Lenguaje visual transversal de **Vie** aplicable a **todos** los módulos (Finanzas y futuros módulos).  
> Las decisiones específicas de cada pantalla viven en `docs/design/<MODULO>_UI.md`.

---

## 1. Principios Visuales

1. **Oscuro profundo y sereno:** fondos obsidiana/azul ártico con capas translúcidas en lugar de bordes duros por todas partes.
2. **Jerarquía por tipografía, no por cajas:** los datos clave resaltan por tamaño, peso y opacidad; no por tarjetas anidadas innecesarias.
3. **Listas limpias y agrupadas:** las filas repetidas viven dentro de **una sola superficie de cristal** con divisores finos (`0.6px`), nunca en tarjetas pesadas por renglón.
4. **Acciones rápidas al pulgar:** píldoras/chips táctiles, navegación dentro del mismo sheet (`AnimatedSwitcher`) y botón principal separado en la barra inferior flotante.
5. **Color con propósito y armonía pastel:** base fría neutra con acentos **hielo pastel**; el color de cada entidad externa (cuenta, categoría, apartado) solo aporta un acento suave.
6. **Cero componentes Material genéricos sin estilo:** todo el UI usa los componentes `Ice*` y exclusivamente `lucide_icons_flutter` (nunca `Icons.*`, `showModalBottomSheet` directo, `AlertDialog`, `SnackBar`, `DropdownButton` ni `showDatePicker` por defecto).

---

## 2. Paleta Global (`AppColors`)

### Base Hielo / Escarcha (marca global de Vie)

| Token | Hex | Uso |
| :--- | :--- | :--- |
| `iceBlue` | `#9BC7E8` | Acento principal hielo pastel |
| `iceLight` | `#CDE5F7` | Extremo claro de gradientes CTA / toggles |
| `iceDeep` | `#8ABBE0` | Extremo profundo de gradientes CTA / toggles |
| `frostMist` | `#CFE4F5` | Bordes finos translúcidos (`alpha 0.08–0.30`) y divisores |
| `iceArcticSteel` | `#5C8FB5` | Halos ambientales y contraste en superficies activas |
| `iceInk` | `#0A111D` | Texto oscuro sobre botones claros o halos activos |
| `iceTextPrimary` | `#ECF6FC` | Títulos y cifras principales |
| `iceTextSoft` | `#D6E9F7` | Subtítulos, labels activos e iconos de header |
| `iceTextMuted` | `#8CA2BA` | Metadatos, etiquetas discretas y placeholders |

### Superficies de cristal y fondos

| Token | Hex | Uso |
| :--- | :--- | :--- |
| `background` | `#080C14` | Fondo raíz oscuro |
| `iceGlassTop` | `#152235` | Inicio de degradados de cristal / header al scrollear |
| `iceGlassMid` | `#0E1725` | Punto medio de sheets y modales |
| `iceGlassBottom` | `#0A111D` | Base de degradados translúcidos |
| `iceDialogSurface` | `#132033` | Fondo de diálogos `IceConfirmDialog` |

### Acentos semánticos pastel

| Token | Hex | Uso |
| :--- | :--- | :--- |
| `iceMint` | `#8ED4B8` | Ahorro, apartados, acciones positivas secundarias |
| `iceEmerald` | `#96D6A6` | Ingresos, estados cubiertos/restaurados |
| `iceCoral` | `#E59494` | Gastos, errores, acciones destructivas |
| `iceDebtAmber` | `#EFC999` | Deuda, alertas no bloqueantes, archivados |
| `iceLavender` | `#B3A4E8` | Crédito, pagos TDC, gastos fijos/recurrentes |

*(Los tokens `primary` `#38BDF8`, `surface*`, `success`/`warning`/`error` y colores musculares se mantienen solo por compatibilidad con el módulo `exercise` pospuesto.)*

---

## 3. Tipografía, Cifras y Entradas

- **Títulos y cifras:** `Outfit` con `FontFeature.tabularFigures()` en **todos los números** para evitar saltos horizontales.
- **Cuerpo y etiquetas:** `Inter`.
- **`MoneyText`:** parte entera sólida y centavos más pequeños (~62–68%) y tenues (`alpha: 0.62`), con soporte para `compactZeroDecimals` y modo privacidad futuro.
- **`MoneyInputFormatter`:** formato en vivo con separador de miles (`,`) y límite seguro de dígitos/decimales en todos los inputs monetarios.

---

## 4. Fondo Ambiental, Navegación y Headers

- **Fondo (`IceBackground`):** degradado nocturno *Glaciar nocturno* con animación `iceCaustics` + 5 facetas geométricas casi transparentes (`alpha 0.024–0.032`, trazo `0.7px`). *(Se descartaron `crystalShards` y `snowDrift` por ser demasiado llamativos.)*
- **Header (`IceScrollHeaderScaffold` + `AppHeader`):**
  - Transparente arriba; al hacer scroll (`depth == 0`, ignorando listas anidadas), desvanece suavemente un `BackdropFilter` (`sigma: 18`) con tinte `iceGlassTop` (`0.46`) → `iceGlassBottom` (`0.30`) y línea inferior `frostMist` (`0.13`).
  - Títulos breves de una palabra cuando sea posible, sin prefijos ni subtítulos de relleno.
  - Soporta `onTitleTap` opcional para convertir el título en un selector desplegable compacto (evitando doble `<` debajo del botón volver).
- **Barra de navegación inferior:** cápsula flotante de cristal esmerilado con borde refractivo diagonal, pestañas `Inicio`, `Cuentas`, `Historial` y botón circular **`+`** separado a la derecha.

---

## 5. Librería de Componentes Compartidos (`core/widgets/`)

| Componente | Uso |
| :--- | :--- |
| `HeroGlassSurface` | Tarjetas hero de resumen grandes (sin marca de agua en esquina para mantener calma visual). |
| `AccountGlassSurface` | Tarjetas compactas de entidad con icono/watermark difuminado en el fondo. |
| `IceGroupedList` + `IceSectionLabel` | Contenedor agrupado de cristal (`radius: 20`, `white @ 0.035`, `frostMist @ 0.09`, divisores `0.6px`). |
| `IceToggleSwitch` | Switch degradado suave (`iceLight` → `iceDeep`) con transición fluida y sin cápsula negra. |
| `IcePrimaryButton` | Cápsula degradada hielo pastel (`#CDE5F7` → `#8ABBE0`) para CTA principal. |
| `IceGhostButton` | Botón **sin borde**: nube radial de escarcha + subrayado frío que se ilumina al tocar. |
| `IceMoreTrigger` | Disparo compacto `"Más"` para abrir sub-paneles dentro del mismo sheet. |
| `IcePanelHeader` | Encabezado reutilizable (`‹ Título`) para sub-paneles dentro de sheets. |
| `IceDatePickerPanel` | Selector de fecha de cristal integrado en sheets (reemplaza `showDatePicker`). |
| `showIceBottomSheet` | Sheet de cristal ahumado con `BackdropFilter` y handle centrado. |
| `showIceConfirmDialog` | Diálogo de confirmación de cristal (reemplaza `AlertDialog`). |
| `showIceToast` | Notificación flotante de cristal con soporte opcional de botón interactivo (`Deshacer`) y callback `onDismissed`. |
| `IceLoadingView` | Copo de nieve cristalino de 6 puntas girando en GPU (`RepaintBoundary`, sin blur por frame) para estados de carga inicial y futura sincronización. |
| `PrivacyModeScope` | `InheritedWidget` raíz que enmascara automáticamente todos los `MoneyText` como `$••••`. |
| `IceArchiveAction` | Acción discreta de texto (sin borde ni relleno pesado) para archivar/eliminar. |
| `EmptyState` | Icono incrustado en halo de escarcha + copy breve + `IceGhostButton`. |
| `runSafeAction` | Helper uniforme para persistencia segura con `debugPrint` en debug y feedback en `IceToast`. |

---

## 6. Reglas Globales de Interacción

1. **Sin `autofocus: true` en sheets:** ningún modal abre el teclado de golpe al entrar; el usuario toca el input cuando decide escribir. *(Excepción intencional: al tocar explícitamente una lupa de búsqueda en línea, sí se enfoca con `FocusNode`).*
2. **Sin modales apilados:** paletas de color, iconos, selector de fecha y selectores largos navegan **dentro del mismo sheet** mediante `AnimatedSwitcher`.
3. **Paleta curada:** 20 colores pastel en 4 familias (*Fríos*, *Morados y rosas*, *Verdes*, *Cálidos y neutros*), sin nombres comerciales ni rueda de color libre; 5 tonos rápidos + hasta **2 recientes**.
4. **Iconos unificados:** paleta de 35 iconos (`FinancesVisuals.pocketIconGroups`) compartida entre apartados y categorías.
5. **Orden inteligente por uso:** los selectores de entidades ordenan por frecuencia/recencia de uso real.
6. **Confirmación de saldo e integridad:** las acciones destructivas o fuera de saldo muestran diálogos/advertencias claras antes de escribir en SQLite.

---

## 7. Registro de Decisiones Globales

- *2026-12-24:* Identidad **"Hielo / Escarcha"**, fondo `iceCaustics`, `MoneyText`, barra inferior de cristal, `EmptyState` e `IceGhostButton` sin borde.
- *2026-12-25 (`0.1.0`):* Consolidación total del sistema en tokens `AppColors.ice*` (`0` hex literales en `finances/`), eliminación de widgets Material Phase-1, migración a `package:vie/...`, lints estrictos, `PRAGMA foreign_keys = ON`, `IceScrollHeaderScaffold` (con `onTitleTap`), `IceDatePickerPanel`, `IceToast` con acción `Deshacer`, `IceLoadingView` optimizado en GPU, `PrivacyModeScope`, `IceConfirmDialog`, `IceGroupedList`, `IceToggleSwitch` y separación de reglas globales (`DESIGN_SYSTEM.md`) vs. por módulo (`FINANCES_UI.md`).
