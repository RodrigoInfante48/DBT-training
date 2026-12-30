# DBT-training

Proyecto de práctica de los cursos de dbt Learn, sobre BigQuery y los datos públicos `dbt-tutorial`.
Cursos cubiertos: **Refactoring SQL for Modularity (VS Code)** y **Analyses and Seeds**.

## Carpetas

| Carpeta | Qué hay | Se corre con |
| --- | --- | --- |
| `models/staging/` | Primera capa: 1 modelo por tabla cruda, solo renombra y limpia. Aquí se declaran los `sources` (`src_*.yml`) | `dbt run` |
| `models/marts/intermediate/` | `int_orders`: órdenes con sus pagos válidos, reutilizable | `dbt run` |
| `models/marts/` | Última capa, la que consume el negocio. `fct_customer_orders` es el refactor del legacy | `dbt run` |
| `models/legacy/` | `customer_orders_legacy`: el query original. **No se toca**, es la referencia para auditar | `dbt run` |
| `analyses/` | Queries que no crean nada en el warehouse: `total_revenue` y la auditoría | `dbt compile` |
| `seeds/` | CSV pequeños y estables: `employees` | `dbt seed` |

```
sources → staging → int_orders → fct_customer_orders
```

## Correrlo en VS Code

**1. Credenciales, una sola vez.** Guarda la llave JSON y el `profiles.yml` en `C:/Users/<usuario>/.dbt/`, **nunca en este repo**:

```yaml
default:            # igual que "profile:" en dbt_project.yml
  target: dev
  outputs:
    dev:
      type: bigquery
      method: service-account
      keyfile: C:/Users/<usuario>/.dbt/<llave>.json
      project: <id-del-proyecto-gcp>
      dataset: <dataset-de-desarrollo>
      location: US
      threads: 4
```

**2. En la terminal, dentro del repo:**

```bash
dbt debug
dbt build
```

## Comprobar que el refactor da lo mismo

```bash
dbt compile -s audit_fct_customer_orders
```

El SQL listo queda en `target/compiled/my_new_project/analyses/`. Pégalo en la consola de BigQuery: debe devolver **0 filas**.
