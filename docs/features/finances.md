# Módulo 4: Finanzas Personales (`finances`)

## 1. Objetivo

Reemplazar el registro manual de gastos e ingresos en notas de texto por un sistema **offline-first** (Drift / SQLite) que refleje fielmente cómo se mueve el dinero real entre:

- **Efectivo** (`cash`)
- **Tarjetas de transporte / prepago** (`prepaid`, ej. Urbani)
- **Cuentas de débito / billeteras** (`debit`, ej. Mercado Pago, Nu)
- **Tarjetas de crédito** (`credit`, ej. Mercado Pago C, Nu C) con **límite** y **deuda usada**
- **Apartados / bolsillos** (`FinancePockets`) asociados a una cuenta padre (ej. `Mercado Pago` → `Crédito`, `Ahorro`, `Navidad`)

---

## 2. Reglas Contables (Cero Doble Conteo)

- Todos los montos se almacenan en **centavos enteros (`int`)** para evitar errores de redondeo.
- Para cuentas **no crédito** (`cash`, `debit`, `prepaid`):
  - `balanceCents` representa el **saldo libre / disponible** (no incluye lo guardado en sus apartados).
- Para cuentas **crédito** (`credit`):
  - `balanceCents` representa la **deuda actual / saldo usado**.
  - `creditLimitCents` representa el **límite total** de la línea de crédito.
  - Crédito disponible = `creditLimitCents - balanceCents`.
- **Apartados (`FinancePockets`)**:
  - Cada apartado pertenece a una cuenta (`accountId`) y mantiene su propio `balanceCents`.
  - Si `isCreditBacking = true`, su saldo se suma como **Respaldo de Crédito** para compararlo contra la deuda total de tarjetas.
- **Totales derivados**:
  - **Disponible libre** = suma de `balanceCents` en cuentas `cash`, `debit`, `prepaid`.
  - **Total apartados** = suma de `balanceCents` en todos los apartados activos.
  - **Deuda en crédito** = suma de `balanceCents` en cuentas `credit`.
  - **Patrimonio neto** = `Disponible libre + Total apartados - Deuda en crédito`.

### Efecto de cada tipo de movimiento (`amountCents > 0`)

| Tipo | Efecto en origen | Efecto en destino | ¿Cuenta como gasto/ingreso del mes? |
| :--- | :--- | :--- | :--- |
| `expense` | Resta saldo (o suma deuda si es crédito) | — | Sí (Gasto) |
| `income` | — | Suma saldo (o resta deuda si es crédito) | Sí (Ingreso) |
| `refund` | — | Suma saldo (o resta deuda si es crédito) | Descuenta gasto del mes (no infla ingresos) |
| `transfer` | Resta saldo (o suma deuda si se recarga con crédito) | Suma saldo (o resta deuda si destino es crédito) | No |
| `creditPayment` | Resta saldo de cuenta/apartado origen | Resta deuda de tarjeta crédito destino | No |
| `adjustment` | Si tiene origen, resta; si tiene destino, suma | Ajuste manual para cuadrar saldo real | No |

Todas las inserciones, ediciones y eliminaciones de movimientos se ejecutan dentro de transacciones atómicas en SQLite (`db.transaction`).

---

## 3. Fases

### Fase 1 (MVP Activo)
- Cuentas (`cash`, `debit`, `prepaid`, `credit`), apartados asociados a cuenta, categorías base y accesos rápidos (1 toque).
- Pantallas: **Inicio** (resumen + accesos rápidos + apartados + recientes), **Cuentas** (tarjetas, crédito, apartados, ajuste de saldo) y **Movimientos** (historial por día, filtros, resumen mensual).
- Arranque limpio listo para capturar saldos iniciales y límites de tarjeta.
- `exercise` permanece en el repositorio pero oculto temporalmente en la navegación principal.

### Fase 2 (Próxima)
- Gráficas y desglose mensual por categoría.
- Búsqueda de movimientos y vinculación explícita de reembolsos a un gasto previo.

### Fase 3 (Automatizaciones)
- Movimientos recurrentes (sueldo semanal, Spotify, Google One).
- Fechas de corte y pago de tarjetas de crédito con recordatorios.
- Asistente Gemini para importar notas de texto libre a movimientos estructurados.
