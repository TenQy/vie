# Vie — Sistema de Diseño Global

> Documento vivo del lenguaje visual de **Vie** (aplica a Finanzas y futuros módulos).
> Cada ajuste de estilo que validemos se refleja aquí para mantener consistencia en toda la app.

---

## 1. Principios Visuales

1. **Oscuro limpio, no saturado:** fondos profundos con capas tonales sutiles en lugar de bordes duros por todas partes.
2. **Jerarquía clara por tipografía:** los datos principales (saldos, métricas) resaltan por tamaño y peso, no por cajas dentro de cajas.
3. **Menos ruido en listas:** las filas de movimientos y elementos repetidos usan espaciado limpio o divisores tenues en vez de encapsular cada renglón en una tarjeta con borde.
4. **Acciones rápidas al pulgar:** controles táctiles grandes (píldoras/chips) en lugar de dropdowns largos; botón principal accesible desde la barra inferior flotante.
5. **Color con propósito:** la base es neutra/oscura con acento **Electric Celeste**; cada entidad externa (banco, tarjeta, categoría) aporta solo un **toque sutil** de su color propio.

---

## 2. Paleta y Superficies (`AppColors`)

| Token | Hex | Uso |
| :--- | :--- | :--- |
| `background` | `#080C14` | Fondo raíz de todas las pantallas |
| `surface` | `#101724` | Barra flotante, hojas modales, headers |
| `surfaceCard` | `#141C2B` | Tarjetas principales y grupos de filas |
| `surfaceElevated` | `#1B2436` | Chips inactivos, controles internos |
| `border` | `#1F2A3E` | Bordes sutiles (opacidad baja cuando aplique) |
| `primary` | `#38BDF8` | Acento global de Vie (Electric Celeste) |
| `secondary` | `#7DD3FC` | Textos de acento y estados suaves |
| `accent` | `#00E5FF` | Destellos/glow puntual en hero |
| `textPrimary` | `#F8FAFC` | Títulos y cifras principales |
| `textSecondary` | `#94A3B8` | Subtítulos, metadatos, decimales tenues |
| `textMuted` | `#64748B` | Etiquetas discretas y placeholders |
| `success` / `warning` / `error` | `#10B981` / `#F59E0B` / `#EF4444` | Estados semánticos |

---

## 3. Tipografía y Números

- **Títulos y cifras:** `Outfit` con `FontFeature.tabularFigures()` en **todos los montos** para que las columnas no "salten".
- **Texto y etiquetas:** `Inter`.
- **Formato monetario (`MoneyText`):**
  - Parte entera grande y sólida (`textPrimary` o color semántico).
  - Centavos más pequeños (~62–68% del tamaño) y más tenues (`alpha: 0.62`), ej. `$1,234` + `.56`.
  - Soporte global de **modo privacidad** (oculta montos como `$••••`).

---

## 4. Espaciado, Radios y Componentes Base

- **Radio de tarjetas hero / físicas:** `24px`
- **Radio de contenedores / grupos:** `18px`
- **Radio de botones / inputs:** `14px`
- **Radio de pills / barra inferior flotante:** `28px` / `999px`
- **Barra de navegación inferior:** cápsula flotante de cristal esmerilado (`BackdropFilter` blur + borde helado fino) con indicador activo deslizante en azul hielo pastel, y botón circular `+` separado a la derecha (evita duplicar el FAB y mantiene simetría con 3 pestañas).
- **Headers (`AppHeader`):** transparentes sin borde inferior ni fondo sólido para que el fondo hielo fluya hasta arriba. Títulos cortos de una sola palabra (`Finanzas`, `Cuentas`, `Movimientos`), **sin subtítulos de relleno** ni prefijos `"Vie · ..."`.

---

## 5. Identidad Visual: "Hielo / Escarcha"

La marca personal de **Vie** gira en torno al hielo, los cristales y el frío limpio sobre fondo oscuro profundo:

- **Fondo base ("Glaciar nocturno"):** degradado profundo obsidiana → azul ártico con halos celestes que "respiran" muy despacio.
- **Animaciones ambientales (probando una por una):**
  1. `crystalShards` *(versión marcada)* — *(Descartada: demasiado llamativa por sí sola).*
  2. `snowDrift` — *(Descartada: no convenció).*
  3. `iceCaustics` + **facetas sutiles** — **En prueba actual:** pozos de luz azul hielo pastel (`#9BC7E8`, `#CFE4F5`, `#5C8FB5`), ondas suaves de refracción y 5 facetas geométricas casi transparentes (`alpha 0.024–0.032`) con trazo `0.7px` pegadas a los bordes.
  4. `edgeFrost` — *(Alternativa disponible)* escarcha sutil en los bordes y esquinas.
- **Detalles secundarios / micro-interacciones:** se definirán y añadirán uno a uno después de validar el fondo.

---

## 6. Registro de Decisiones de Diseño

- *2026-12-24:* Se acuerda mantener un diseño general para toda la app e ir documentándolo aquí en cada iteración.
- *2026-12-24:* Decimales pequeños y tenues en `MoneyText` + números tabulares.
- *2026-12-24:* Colores de banco/cuenta usados como acento sutil (Nu morado, MP azul/celeste, Urbani verde, Efectivo esmeralda).
- *2026-12-24:* Se define la identidad de marca **"Hielo / Escarcha"**; aprobado fondo `iceCaustics` + facetas sutiles (`IceBackground`).
- *2026-12-24:* Headers minimalistas y transparentes (sin borde ni fondo sólido), títulos de una palabra (`Finanzas`, `Cuentas`, `Movimientos`), cero subtítulos de relleno y sin `+` duplicado en el header.
- *2026-12-24:* Bottom bar en cristal esmerilado flotante con borde refractivo diagonal (`_CrystalRimPainter`), tinte hielo ahumado, aura fría en pestaña activa, botón circular `+` separado a la derecha, iconos `snowflake` (temporal hasta crear logo propio de flor de hielo) / `creditCard` / `scrollText`, labels `Inicio` / `Cuentas` / `Historial`, hápticos y micro-escala.
- *2026-12-24:* `EmptyState` rediseñado con icono incrustado en halo de escarcha y 6 marcas hexagonales sutiles (sin círculo/borde duro), tipografía más limpia y copy breve. Botón `IceGhostButton` **sin borde**: nube radial de escarcha detrás del texto, halo suave en el `+` y subrayado degradado frío que se ilumina/ensancha al tocar.
