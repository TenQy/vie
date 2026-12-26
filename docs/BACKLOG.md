# Vie — Product & Design Backlog

> Registro formal de ideas, mejoras futuras y pendientes de identidad de marca para implementar en su momento.

---

## Identidad de Marca y Diseño

- [ ] **Logo e icono propio de Vie (Flor de hielo):**
  - Diseñar un icono/logo vectorial original inspirado en una **flor de hielo** (cristalino, minimalista y coherente con la paleta azul hielo pastel).
  - Usarlo como identidad de marca (launcher icon de Android, splash y en la navegación en lugar del `LucideIcons.snowflake` temporal del tab *Inicio*).
- [ ] **Efectos secundarios / micro-interacciones de hielo:**
  - Ir diseñando y añadiendo uno por uno (ej. animación breve de escarcha al abrir la app, pulso frío al tocar, transiciones cristalinas entre pantallas).

---

## Módulo de Finanzas (`finances`)

- [ ] **Inversiones y acciones (futura versión):**
  - Soporte para instrumentos como **CETES**, **GBM** y acciones (rendimiento, aportaciones, valor actual separado del gasto).
- [ ] **Compras a meses (MSI / con intereses) en Tarjeta de Crédito:**
  - Permitir registrar compras con monto total, número de meses, modalidad MSI o con intereses y proyección mensual de cargos.
- [ ] **Notificaciones de corte y pago de TDC:**
  - Recordatorios locales antes de la **fecha de corte** y de la **fecha de pago** configuradas en cada tarjeta de crédito.
- [ ] **Rendimiento anual (%) en cuentas y apartados:**
  - Permitir configurar un porcentaje de incremento anual (ej. tasa de rendimiento), contemplando tanto tasa general por cuenta bancaria (como en Mercado Pago) como tasas distintas por apartado (como en Nu, donde unas cajitas dan más y otras menos).
- [ ] **Centro de análisis y metas financieras mayores (futura versión):**
  - Pantalla separada para cuando exista más historial: salario, gastos promedio, tasa de ahorro mensual, comparativa mensual/anual, presupuesto para *"malgastar"* o compras inteligentes, sugerencias y metas grandes con fecha estimada de cumplimiento (sin necesidad de crear un apartado por cada meta).
- [ ] **Sincronización en la nube con Supabase (futura versión `v0.2+`):**
  - Implementar `SyncEngine` offline-first sobre las columnas existentes (`created_at`, `updated_at`, `sync_status`) con RLS y resolución LWW, reutilizando una variante compacta de `IceLoadingView` para el estado de sincronización.


