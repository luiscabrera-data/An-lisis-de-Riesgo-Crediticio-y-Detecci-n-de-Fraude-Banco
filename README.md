# Análisis de Riesgo Crediticio y Detección de Fraude — Banco

Análisis integral de riesgo crediticio y comportamiento transaccional para un banco digital, con foco en detectar patrones de fraude, morosidad y comportamiento inusual en la cartera de clientes.

## Contexto del Problema

El banco reportó un incremento en transacciones inusuales sin visibilidad clara sobre qué las causaba: clientes con movimientos de montos elevados en horarios atípicos, tarjetas activas sin uso reciente, y necesidad de entender la relación entre morosidad de créditos y comportamiento transaccional de riesgo.

## Stack Técnico

- **Python (Pandas)** — Profiling y limpieza de datos
- **SQL Server** — Análisis avanzado con window functions (PARTITION BY, CTEs)
- **Power BI** — Dashboard ejecutivo de riesgo y fraude

## Estructura del Repositorio

```
├── Data/
│   ├── Raw/            # 5 tablas originales: clientes, cuentas, tarjetas, transacciones, préstamos
│   └── Clean/           # Datos limpios y validados con flags de calidad
├── Notebooks/            # Profiling y limpieza en Python
├── SQL/                   # Consultas de negocio (8 preguntas clave)
├── PowerBI/               # Dashboard (.pbix)
└── Docs/                   # Documentación completa del proyecto
```

## Proceso

1. **Profiling (Python)** — Auditoría de calidad en 5 tablas relacionales: duplicados, valores nulos, formatos de fecha inconsistentes, relaciones rotas entre tablas
2. **Limpieza (Python)** — Normalización de datos y creación de flags de calidad (`flag_cliente_valido`, `flag_cuenta_valida`, `flag_posible_duplicado`) para conservar trazabilidad sin perder información
3. **Análisis (SQL Server)** — 8 consultas de negocio usando window functions (`AVG() OVER PARTITION BY`) para detectar transacciones que superan el comportamiento histórico individual de cada cliente
4. **Visualización (Power BI)** — Dashboard con KPIs de morosidad, tasa de transacciones nocturnas, tarjetas inactivas y segmentación de riesgo

## Hallazgos Principales

- **Tasa de morosidad general: 37.1%**, con Crédito Efectivo en segmento Banca Privada alcanzando el 50%
- **57.8% de tarjetas activas** no registran transacciones en 90+ días
- **234 transacciones** superaron 3 veces el monto promedio histórico del cliente, involucrando 158 clientes distintos (36 de ellos con más de un caso)
- **48% de los clientes morosos** también presentan transacciones de riesgo, aunque el riesgo transaccional por sí solo no predice bien la morosidad (solo 8.7%)

## Nota

Este proyecto utiliza un dataset simulado con problemas de calidad de datos intencionales (fechas en múltiples formatos, valores nulos, duplicados, relaciones rotas entre tablas) para replicar condiciones reales de trabajo con datos de producción bancaria.
