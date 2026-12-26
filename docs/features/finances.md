# Módulo 4: Finanzas Personales (`finances`)

> Estado actual: **`v0.1.0` funcional offline-first** (esquema Drift `v6`).  
> Diseño visual: [DESIGN_SYSTEM.md](../design/DESIGN_SYSTEM.md) y [FINANCES_UI.md](../design/FINANCES_UI.md).

---

## 1. Modelo de Datos (Drift / SQLite `v6`)

| Tabla | Rol | Campos clave |
| :--- | :--- | :--- |
| `FinanceAccounts` | Efectivo único (`cash`), bancos/apps contenedores (`institution`), tarjetas (`debit`, `credit`) y `prepaid`. | `balanceCents`, `parentAccountId`, `creditLimitCents`, `statementDay`, `paymentDueDay`, `isArchived` |
| `FinancePockets` | Apartados/cajitas ligados a `Efectivo` o a una tarjeta `debit`. | `accountId`, `balanceCents`, `goalCents`, `isCreditBacking`, `iconKey`, `isArchived` |
| `FinanceCategories` | 13 categorías base de gasto + 4 de ingreso + personalizadas. | `type`, `iconKey`, `colorHex`, `isSystem` |
| `FinanceTransactions` | Historial inmutable con snapshots por movimiento. | `type`, `amountCents`, `source*`, `destination*`, `categoryId`, `occurredAt` |
| `FinanceQuickTemplates` | Accesos rápidos de 1 toque en `Inicio`. | `type`, `amountCents`, `source*`, `destination*`, `categoryId` |
| `FinanceRecurringRules` | Reglas de gastos e ingresos fijos (suscripciones, renta, sueldo). | `frequency`, `anchorDay`, `nextDueDate`, `endDate`, `autoRegister`, `isActive`, `lastExecutedAt` |

Todas las tablas incluyen `created_at`, `updated_at` y `sync_status` para futura sincronización.

---

## 2. Reglas Contables e Integridad

- **Centavos enteros (`int`):** cero errores de redondeo.
- **Contenedor `institution`:** siempre mantiene `balanceCents = 0`; sus totales se calculan sumando sus tarjetas hijas y apartados.
- **Cuentas no crédito (`cash`, `debit`, `prepaid`):** `balanceCents` es el saldo **libre** (sin apartados).
- **Tarjetas de crédito (`credit`):** `balanceCents` es la **deuda usada**; disponible = `creditLimitCents - balanceCents`.
- **Apartados (`FinancePockets`):** si `isCreditBacking = true`, se suman como **Respaldo de crédito** frente a la deuda TDC.
- **Totales derivados:**
  - `Disponible libre` = suma de cuentas `cash`, `debit`, `prepaid`.
  - `Total apartados` = suma de apartados activos.
  - `Deuda en crédito` = suma de cuentas `credit`.
  - `Patrimonio neto` = `Disponible libre + Total apartados - Deuda en crédito`.
- **Atomicidad:**
  - Alta/edición/borrado de movimientos actualiza saldos dentro de `db.transaction`.
  - `archiveAccount` archiva en cascada tarjetas hijas y sus apartados.
  - `restoreAccount` y `restorePocket` recuperan la jerarquía padre/hijos para evitar huérfanos.
  - `deleteCategory` limpia referencias en movimientos, accesos rápidos y reglas (ignora categorías `isSystem`).
  - `executeQuickTemplate` y `executeRecurringRule` validan con `ArchivedEndpointException`.

### Efecto por tipo de movimiento (`amountCents > 0`)

| Tipo | Origen | Destino | ¿Cuenta en resumen mensual? |
| :--- | :--- | :--- | :--- |
| `expense` | Resta saldo / suma deuda TDC | — | Sí (Gasto) |
| `income` | — | Suma saldo / resta deuda TDC | Sí (Ingreso) |
| `refund` | — | Suma saldo / resta deuda TDC | Descuenta gasto neto |
| `transfer` | Resta saldo / suma deuda TDC | Suma saldo / resta deuda TDC | No |
| `creditPayment` | Resta cuenta/apartado origen | Resta deuda TDC destino | No |
| `adjustment` | Si tiene origen, resta | Si tiene destino, suma | No |

---

## 3. Reglas Recurrentes (Fijos y Sueldo)

- **No retroactivas:** editar monto, frecuencia o fecha límite **nunca** altera movimientos ya registrados; cada ejecución crea un snapshot independiente.
- **Frecuencias:** `weekly` (+7 días), `biweekly` (+14 días), `semimonthly` (15 y último día), `monthly` (preservando `anchorDay` con clamping en fin de mes) y `yearly` (clamping en bisiestos).
- **Planes con fin:** si se define `endDate` (se valida `endDate >= nextDueDate`), la regla se auto-desactiva al superar esa fecha.
- **Pago adelantado / anticipado:** registra el movimiento con fecha `DateTime.now()` y avanza `nextDueDate` al siguiente ciclo normal sin desfasar el calendario.
- **Auto-registro:** al abrir la app, `financesInitProvider` ejecuta `processDueAutoRecurring()` (guardia de 24 ciclos e ignora cuentas archivadas). Las reglas manuales aparecen en `PendingRecurringCard` en `Inicio`.

---

## 4. Respaldo Local (`.json`)

- **Exportación:** archivo `Vie Finanzas YYYY-MM-DD.json` con formato versionado (`app: "vie"`, `module: "finances"`, `backupVersion: 1`, `schemaVersion`), fechas ISO-8601 y datos completos del módulo (incluyendo archivados y pausadas). No toca el módulo `exercise`.
- **Importación:** lectura vía `file_picker` (`readAsBytes()`), validación de JSON, metadatos y **referencias internas** (llaves foráneas entre tablas), vista previa con conteos y restauración atómica en `db.transaction` (si algo falla, hace rollback completo).

---

## 5. Estado de Versiones

- **`0.1.0` (Completado):** Cuentas/bancos/tarjetas/prepago/efectivo, apartados con pantalla dedicada, movimientos con advertencia de saldo y desglose mensual por dona, accesos rápidos, orden inteligente, **Ajustes** (`Gastos fijos`, `Ingresos fijos`, `Categorías`, `Archivados`, `Respaldo local .json`), migraciones `v1 -> v6` y `76` pruebas automatizadas.
- **Próximas versiones:** ver [BACKLOG.md](../BACKLOG.md) (inversiones, MSI/intereses, notificaciones de corte/pago TDC, rendimiento anual %, icono propio de flor de hielo y micro-interacciones).
