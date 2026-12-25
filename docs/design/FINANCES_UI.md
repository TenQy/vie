# Diseño de UI — Módulo de Finanzas (`finances`)

> Reglas visuales específicas de las pantallas de Finanzas. Complementa [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).

---

## 1. Inicio (`FinancesHomeScreen`)

Orden vertical pensado para entender tu situación en **2 segundos**:

1. **Header minimalista:** transparente, solo el título `Finanzas` (sin `"Vie ·"`, sin subtítulo de relleno y sin botón `+` duplicado).
2. **Hero de Balance (`BalanceHeroCard`):**
   - Degradado oscuro azul profundo con brillo sutil en la esquina superior derecha.
   - Etiqueta `Disponible libre` + cifra gigante con `MoneyText` (decimales tenues).
   - 3 métricas compactas en fila: `Apartados`, `Deuda TDC`, `Patrimonio` (sin cajas pesadas).
3. **Respaldo de Crédito (`CreditCoverageCard`):**
   - Solo aparece si hay tarjetas o deuda.
   - Indicador claro `Cubierto (+$X)` o `Faltan $X`, barra delgada de uso total y disponible.
4. **Mis Cuentas (tira horizontal compacta):**
   - Píldoras con punto de color del banco/cuenta, nombre y saldo en `MoneyText` para checar `Efectivo`, `Urbani`, `MP`, `Nu` sin cambiar de pestaña.
5. **Accesos Rápidos (1 toque):**
   - Píldoras compactas con icono en círculo tintado, título y monto. Más densas y ligeras que tarjetas grandes.
6. **Apartados (tira horizontal):**
   - Tarjetas limpias con línea/acento superior de color, saldo, cuenta padre y barra de progreso si tienen meta.
7. **Recientes (lista agrupada):**
   - Una sola superficie `surfaceCard` redondeada con divisores internos muy sutiles en lugar de una caja con borde por cada movimiento.

---

## 2. Cuentas (`AccountsScreen` + `AccountDetailScreen`)

- **Modelo contenedor real:** cada **Banco / App** (`AccountType.institution`) solo guarda `Nombre` + `Color` y agrupa sus **Tarjetas** (`Débito` y/o `Crédito`). Los **Apartados** solo están disponibles en `Efectivo` o si el banco tiene al menos una tarjeta de `Débito`.
- **Sin menú `⋮`:** tocar cualquier tarjeta en `Cuentas` abre su pantalla dedicada **`AccountDetailScreen`** (hero inteligente según tipo, acciones rápidas, tarjetas, apartados, últimos movimientos y lápiz para editar/archivar).
- **Sin subtítulo redundante** debajo del header `Cuentas`; `Prepago` (ej. Urbani, vales, gift cards) vive aparte sin crédito ni apartados.
- **Al crear un `Banco / App`:** abre directo su `AccountDetailScreen` para agregar `Débito` y/o `Crédito`.
- **Botón `IceGhostButton` (`Agregar cuenta`)** al final de la lista.

---

## 3. Movimientos (`TransactionsScreen`)

- **Banner mensual:** selector `‹ Diciembre 2026 ›` + 3 columnas (`Ingresos`, `Gasto neto`, `Balance`) con números tabulares.
- **Filtros:** chips horizontales tipo pill.
- **Grupos por día:** encabezado discreto + una sola superficie agrupada por día con filas limpias y divisores sutiles.

---

## 4. Modal `+ Anotar` (`showTransactionFormSheet`)

Diseñado estilo fintech para registrar un movimiento en **2–3 segundos**:

1. **Barra superior:** tirador (handle) centrado, título breve y botón de borrar si se edita.
2. **Selector de tipo:** píldoras compactas horizontales (`Gasto`, `Ingreso`, `Transf.`, `Pago TDC`, `Reemb.`).
3. **Monto gigante centrado:** estilo calculadora (`$ 0` en `Outfit` 40px tabular, sin borde de input rectangular pesado).
4. **Concepto:** campo limpio y discreto.
5. **Origen / Destino por chips táctiles (`EndpointChipSelector`):** reemplaza los dropdowns. Muestra punto de color, nombre y saldo compacto para seleccionar con **1 toque**.
6. **Categorías:** chips con icono pequeño.
7. **Fecha + nota opcional** en fila compacta + CTA primario de ancho completo.

---

## 5. Modal de Nueva / Editar Cuenta (`account_form_sheet.dart`)

- **Sheet de cristal helado** (`BackdropFilter` blur + degradado ahumado + borde superior fino + handle centrado).
- **Vista previa en vivo (`AccountPreviewCard`)** mostrando icono, nombre, tipo, `MoneyText` y barra de uso si es crédito.
- **Selector de tipo por píldoras (`AccountTypeChips`)**: `Efectivo`, `Débito`, `Prepago`, `Crédito` (sin dropdown).
- **Paleta curada de 20 colores pastel (`color_palette_sheet.dart`)** organizada en 4 familias (*Fríos*, *Morados y rosas*, *Verdes*, *Cálidos y neutros*, sin nombres de bancos ni rueda libre). En el formulario se muestran 5 tonos rápidos + separador con hasta **2 colores recientes** + botón **Más** que cambia suavemente **dentro del mismo sheet** (`AnimatedSwitcher`, sin modales apilados). Si ya elegiste un color, cambiar entre `Bancaria` y `Prepago` lo conserva.
- **Botón principal** en cápsula degradada hielo pastel (`#CDE5F7` → `#8ABBE0`), más opción de **Archivar cuenta** con confirmación al editar.

---

## 6. Notas / Ajustes Pendientes tras Prueba en Teléfono

*(Iremos anotando aquí todo lo que te agrade o no te agrade al probarla).*
