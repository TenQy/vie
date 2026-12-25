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
- [ ] **Configuración avanzada de Tarjeta de Crédito (post-creación):**
  - Ajustar deuda/usado actual, **fecha de corte** y **fecha de pago** (calcular una a partir de la otra y permitir editarla manualmente).
- [ ] **Pantalla dedicada por cuenta (`AccountDetailScreen` — siguiente paso):**
  - Reemplazar el menú `⋮` con sheets de ajustes por una pantalla completa para cada cuenta (saldo, editar, archivar, agregar/gestionar tarjetas de crédito y apartados, y fechas de corte/pago en crédito).
- [x] **UI agrupada por Banco / Institución en `Cuentas`:**
  - Mostrar dentro de cada cuenta bancaria (`Nu`, `Mercado Pago`) su saldo libre, tarjetas de crédito ligadas (`parentAccountId`) y apartados.
