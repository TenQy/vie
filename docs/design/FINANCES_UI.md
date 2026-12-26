# Diseño de UI — Módulo de Finanzas (`finances`)

> Composición y reglas de interacción **exclusivas de Finanzas**.  
> Los tokens, superficies, tipografía y componentes `Ice*` globales están en [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).

---

## 1. Inicio (`FinancesHomeScreen`)

Orden vertical simple y sereno (usa `IceLoadingView` mientras SQLite arranca para evitar parpadeo de `EmptyState`):

1. **Header:** título `Finanzas` + botón discreto **`⚙`** (`LucideIcons.settings`) para abrir `Ajustes`.
2. **Hero de Balance (`BalanceHeroCard` sobre `HeroGlassSurface`):** `Disponible libre` grande + botón **`eye` / `eyeOff`** (activa `PrivacyModeScope` en toda la app) + fila compacta de `Apartados`, `Deuda TDC` y `Patrimonio`.
3. **Avisos priorizados (`HomeAlertsStrip`):** máx. **3 avisos** simultáneos por prioridad:
   - Regla manual vencida/hoy (`Registrar` / `Omitir`).
   - Pago TDC próximo (≤ 3 días, deuda > 0) → abre `Pago TDC` preseleccionado.
   - Saldo bajo para fijo automático próximo (≤ 3 días) → abre su pantalla.
   - Corte TDC o ingreso automático próximo (≤ 2 días).
4. **Respaldo de Crédito (`CreditCoverageCard`):** solo visible si existen tarjetas o deuda TDC; muestra `Cubierto (+$X)` / `Faltan $X`, barra de uso y disponible.
5. **Accesos Rápidos (`QuickActionsRow`):** 1 toque con `IceToast` + **`Deshacer`** (4 s) y bloqueo de ese acceso mientras el toast siga visible (`onLongPress` edita).
6. **Recientes (`GroupedTransactionsList`):** últimos 8 movimientos agrupados por día. *(La tira de `Apartados` se retiró de `Inicio` para mantenerlo limpio; los apartados viven en `Cuentas`.)*

---

## 2. Cuentas, Tarjetas y Apartados

### `AccountsScreen`
- Header **`Cuentas`** con botón **`+`** arriba a la derecha (sin necesidad de bajar hasta el final). Usa `IceLoadingView` durante la carga inicial.
- **`AccountCard`** (`AccountGlassSurface` con watermark difuminado, sin menú `⋮` ni puntos `•`):
  - **Banco / App (`institution`):** cabecera con **total neto** (`Débito + Apartados - Deuda`, en `iceCoral` si es negativo) y subtítulo `Neto · $X apartados`.
  - **Efectivo / cuenta suelta con apartados:** cabecera con **total real** (`Libre + Apartados`) y subtítulo `Total · $X libre · $Y apartados`.
  - **Tarjetas de crédito anidadas:** aviso discreto `Pago hoy / mañana / en X días` (≤ 5 días con deuda) o `Corte en X días` (≤ 3 días), más **barra fina de uso (`2.5px`)** (cambia a `iceCoral` al ≥ 85%).
- Tocar cualquier cuenta o tarjeta abre **`AccountDetailScreen`**.

### `AccountDetailScreen`
- **Banco / App (`institution`):** hero neto (`libre + apartados - deuda`), `Saldo libre`, `Apartados` (`iceMint`) y `Deuda` (`iceCoral`). Pestañas **`Tarjetas` | `Apartados`** (ordenados por **mayor saldo primero**).
- **Efectivo / tarjetas individuales:** hero adaptado + acciones rápidas (`Transferir` en débito/efectivo, `Nueva compra` en crédito; `Prepago` no muestra transferencia).
- **Edición:** lápiz en el header → `account_form_sheet.dart` (altura estable, `Banco / App`, `Prepago`, paleta curada, fechas de corte y pago TDC).

### `PocketDetailScreen`
- Pantalla dedicada por apartado: saldo, meta con progreso, **proyección de fecha (`Meta aprox. ... · X aportes`) únicamente cuando existen meta sin alcanzar + ahorro automático activo**, acciones `Mover` / `Ajustar` / `Editar`, **Archivar** (`IceArchiveAction` solo texto), **`Respaldo de crédito`** (`CreditBackingCard` — se autoactiva al elegir icono `Crédito`), **`Ahorro automático`** (`PocketAutoSaveCard`) y movimientos propios del apartado.
- Los apartados usan **icono con color propio**.

---

## 3. Movimientos y Análisis

### `TransactionsScreen`
- **`MonthSummaryBanner` (`HeroGlassSurface`):** `MonthStepperHeader` acotado **únicamente a meses con movimientos (+ mes actual)**; tocar el nombre del mes abre **`showMonthPickerSheet`**.
- **Filtros + Búsqueda difusa en línea:** píldoras por tipo + botón circular de lupa que se expande en línea con `FocusNode` (`requestFocus()` al abrir, `unfocus()` al cerrar). Tolerante a acentos y errores de dedo en concepto, nota, cuenta, apartado y categoría.
- **Agrupado por día** con acceso a **`DayHistoryScreen`** (navegación horizontal entre días).

### `MonthBreakdownScreen`
- El mes vive como **título interactivo en el header** (`Diciembre 2026 ▾` vía `onTitleTap`, evitando doble `<`), sincronizado con `Movimientos`.
- **`CategoryDonutChart`:** dona cristalina (`StrokeCap.butt`, barrido `850ms`, toque en centro deselecciona).
- **Drill-down en línea (`AnimatedSwitcher`):** al tocar una categoría, las tarjetas se reemplazan por sus movimientos (agrupados en **`Conceptos`** con botón **`Por día`**); tocar un concepto agrupado (ej. *Camión · 66 registros*) filtra directamente esos movimientos para revisarlos o editarlos.

---

## 4. Modal `+ Anotar` (`TransactionFormSheet`)

1. **Selector de tipo** (`Gasto`, `Ingreso`, `Transf.`, `Pago TDC`, `Reemb.`).
2. **Monto grande centrado (`HeroAmountField`)** con `MoneyInputFormatter` + **saldo proyectado en vivo** (`Quedarían $X` / `Disponible TDC: $X`) cuando hay saldo suficiente, o advertencia (`confirmOutgoingBalance`) si se excede.
3. **Concepto con sugerencias rápidas (`TitleSuggestionsStrip`):** al enfocar o escribir al crear un movimiento, muestra hasta 3 conceptos frecuentes/recientes que autorrellenan **concepto + categoría + cuenta(s)**.
4. **Origen / Destino (`EndpointPickerPanel`):** agrupa `Cuentas | Apartados` con altura fija y **orden inteligente por uso**.
5. **Categorías (`CategoryPickerRow`):** 3 chips rápidos + `Más`; si eliges una fuera de las 3 iniciales, **se coloca primero** en la fila.
6. **Fecha (`IceDatePickerPanel`)**, nota opcional y **`Guardar como acceso rápido`** (solo al editar un movimiento existente no-ajuste).
7. **Ajustes:** editar título, nota, fecha o monto preserva siempre la cuenta/apartado original.

---

## 5. Ajustes (`FinancesSettingsScreen`)

Solo secciones funcionales reales con `IceSectionLabel` e `IceGroupedList`:

- **Fijos y recurrentes (`RecurringRulesScreen`):**
  - Tres pantallas separadas: **`Gastos fijos`** (inicia con categoría `Suscripciones`), **`Transferencias fijas`** (ej. recargas o ahorro automático sin duplicar gasto) e **`Ingresos fijos`**.
  - Hero con estimado mensual, equivalente anual y línea `Próximo: ...`.
  - Filas limpias sin badges `Auto` repetidos: icono de categoría, **`Banco · Tarjeta`**, frecuencia y próxima fecha. Si conviven manuales y automáticas, se separan con `IceSectionLabel` (`Manuales`, `Automáticos`, `Pausadas`).
  - Tocar una fila abre **`RecurringRuleActionsSheet`**: `Registrar ahora/adelantado`, **`Cambiar próxima fecha`** (solo esta vez sin desfasar el ciclo), **`Omitir próximo ciclo`** y `Editar regla`.
  - Sheet de edición compacto (`RecurringRuleFormSheet`): `HeroAmountField`, nombre a ancho completo, barra de frecuencia común por tipo + `Más` (`RecurringFrequencyPanel`), `Origen ⇄ Destino` lado a lado en transferencias, y **`RuleModeBar`** de 3 estados (`Manual | Auto | Pausada`).
- **Organización:**
  - **`Categorías`** (`CategoriesScreen` + `CategoryFormSheet`): pestañas `Gastos | Ingresos`, **cuadrícula cristalina de 3 columnas** con halo pastel, conteo de uso real (`14 mov.` / `Sin uso`) y tarjeta **`+ Nueva`**. Personalizar categorías base persiste entre reinicios.
  - **`Archivados`** (`ArchivedItemsScreen`): solo visible en Ajustes cuando existe al menos 1 cuenta o apartado archivado; restauración en 1 toque.
- **Respaldo local:**
  - **`Exportar respaldo (.json)`** (`Vie Finanzas YYYY-MM-DD.json`) e **`Importar respaldo (.json)`** con validación estricta, integridad referencial y vista previa de conteos.
