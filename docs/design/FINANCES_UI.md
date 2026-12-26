# Diseño de UI — Módulo de Finanzas (`finances`)

> Composición y reglas de interacción **exclusivas de Finanzas**.  
> Los tokens, superficies, tipografía y componentes `Ice*` globales están en [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).

---

## 1. Inicio (`FinancesHomeScreen`)

Orden vertical para entender tu situación en **2 segundos**:

1. **Header:** título `Finanzas` + botón discreto **`⚙`** (`LucideIcons.settings`) para abrir `Ajustes`.
2. **Hero de Balance (`BalanceHeroCard` sobre `HeroGlassSurface`):** `Disponible libre` grande + fila compacta de `Apartados`, `Deuda TDC` y `Patrimonio`.
3. **Pendientes recurrentes (`PendingRecurringCard`):** solo aparece si hay reglas **manuales** vencidas o de hoy; confirmación en 1 toque con `IceToast`.
4. **Respaldo de Crédito (`CreditCoverageCard`):** solo visible si existen tarjetas o deuda TDC; muestra `Cubierto (+$X)` / `Faltan $X`, barra de uso y disponible.
5. **Accesos Rápidos (`QuickActionsRow`):** píldoras compactas de 1 toque (`onLongPress` edita).
6. **Apartados (`PocketsStrip`):** tira horizontal de metas activas; tocar abre `PocketDetailScreen`.
7. **Recientes (`GroupedTransactionsList`):** últimos 8 movimientos agrupados por día.

---

## 2. Cuentas, Tarjetas y Apartados

### `AccountsScreen`
- Tarjetas `AccountGlassSurface` con icono difuminado en el fondo (sin menú `⋮`, sin puntos `•`, sin subtítulo redundante en el header).
- Tocar cualquier cuenta abre **`AccountDetailScreen`**. Al final: `IceGhostButton` (`Agregar cuenta`).

### `AccountDetailScreen`
- **Banco / App (`institution`):** hero con total neto (`libre + apartados - deuda`), `Saldo libre`, `Apartados` (en `iceMint`) y `Deuda` (en `iceCoral`). Pestañas deslizables **`Tarjetas` | `Apartados`**.
- **Efectivo (`cash`) y tarjetas individuales:** hero adaptado + acciones rápidas (`Transferir` en débito/efectivo, `Nueva compra` en crédito; `Prepago` no muestra transferencia).
- **Edición:** lápiz en el header → `account_form_sheet.dart` (altura estable, tipo `Banco / App`, `Prepago`, paleta curada). Las tarjetas de crédito permiten guardar `statementDay` y `paymentDueDay`.

### `PocketDetailScreen`
- Pantalla dedicada por apartado: saldo, meta con progreso, **Ajustar saldo**, editar, **Archivar** (`IceArchiveAction` solo texto), toggle **`Respaldo de crédito`** (`CreditBackingCard` — se autoactiva al elegir icono `Crédito` y se desactiva al cambiarlo) y movimientos propios del apartado.
- Los apartados usan **icono con color propio** (en lugar de selector libre de color).

---

## 3. Movimientos y Análisis

### `TransactionsScreen`
- **`MonthSummaryBanner` (`HeroGlassSurface`):** selector de mes + `Ingresos`, `Gasto neto`, `Balance`. Al tocarlo abre **`MonthBreakdownScreen`**.
- **Filtros por tipo** en píldoras horizontales.
- **Agrupado por día:** los últimos días se muestran abajo; al seguir bajando o abrir el historial por día se accede a **`DayHistoryScreen`** con navegación horizontal entre días.

### `MonthBreakdownScreen`
- **`CategoryDonutChart`:** dona cristalina con cortes limpios (`StrokeCap.butt`), animación de barrido (`850ms`, `easeOutQuart`) y selección interactiva por sector.

---

## 4. Modal `+ Anotar` (`TransactionFormSheet`)

1. **Selector de tipo** (`Gasto`, `Ingreso`, `Transf.`, `Pago TDC`, `Reemb.`).
2. **Monto grande centrado** con `MoneyInputFormatter` (sin cursor/barra invasiva).
3. **Origen / Destino (`EndpointPickerField` → `EndpointPickerPanel`):** agrupa `Cuentas | Apartados` con altura fija entre pestañas y **orden inteligente por uso**.
4. **Categorías (`CategoryPickerRow`):** muestra 3 chips rápidos + `Más` (`CategoryPickerPanel`); si eliges una categoría fuera de las 3 iniciales, **se coloca primero** en la fila para verla de inmediato.
5. **Fecha (`IceDatePickerPanel`)**, concepto y nota opcional.
6. **Advertencia inteligente de saldo (`confirmOutgoingBalance`):** si un gasto/transferencia supera el saldo disponible o límite TDC, avisa con el faltante antes de guardar (sin bloquear si el usuario confirma).

---

## 5. Ajustes (`FinancesSettingsScreen`)

Solo muestra secciones funcionales reales (sin botones vacíos), organizadas con `IceSectionLabel` e `IceGroupedList`:

- **Fijos y recurrentes:**
  - **`Gastos fijos`** (`RecurringRulesScreen(forIncome: false)`): hero con estimado mensual, equivalente anual y línea `Próximo: ...`; lista agrupada compacta ordenada por fecha con icono de categoría, badge `Auto`, fecha límite opcional y acción rápida `Registrar`. Pausadas aparte. Nuevo gasto fijo inicia con categoría `Suscripciones` por defecto.
  - **`Ingresos fijos`** (`RecurringRulesScreen(forIncome: true)`): mismo diseño compacto con acción rápida `Adelantar` (registra hoy sin desfasar el próximo ciclo).
- **Organización:**
  - **`Categorías`** (`CategoriesScreen` + `CategoryFormSheet`): pestañas `Gastos | Ingresos`, preview en vivo del chip, reutiliza `PocketIconRow` / `PocketIconPalettePanel` (35 iconos) y `ColorSwatchRow` / `ColorPalettePanel`. Las categorías base se pueden personalizar sin borrarse.
  - **`Archivados`** (`ArchivedItemsScreen`): **solo aparece en Ajustes cuando hay al menos 1 cuenta o apartado archivado**; restauración en 1 toque.
- **Respaldo local:**
  - **`Exportar respaldo (.json)`** y **`Importar respaldo (.json)`**: archivo legible (`Vie Finanzas YYYY-MM-DD.json`) compartido/seleccionado con hojas nativas, validación estricta y vista previa antes de restaurar.
