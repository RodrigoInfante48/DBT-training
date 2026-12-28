# DBT-training

Proyecto de práctica de los cursos de dbt Learn, sobre BigQuery y los datos públicos `dbt-tutorial`.
Curso actual: **Refactoring SQL for Modularity (VS Code)**.

## Modelos

| Carpeta | Qué hay |
| --- | --- |
| `models/staging/` | Primera capa: 1 modelo por tabla cruda, solo renombra y limpia. Aquí se declaran los `sources` (`src_*.yml`) |
| `models/legacy/` | `customer_orders_legacy`: el query original. **No se toca**, es la referencia para auditar |
| `models/marts/` | Última capa, la que consume el negocio. `fct_customer_orders` es el refactor del legacy |

`fct_customer_orders` se lee de arriba hacia abajo:

1. **Import CTEs:** `customers`, `orders`, `payments`, con `source()`.
2. **Logical CTEs:** cada subquery del legacy con nombre: `completed_payments`, `paid_orders`, `customer_orders`, `customer_running_total`.
3. **Final CTE** y `select * from final`.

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
dbt run -s customer_orders_legacy fct_customer_orders
dbt test -s fct_customer_orders
```

## Comprobar que el refactor da lo mismo

En la consola de BigQuery. Debe devolver **0 filas**:

```sql
(select * from `<dataset>.customer_orders_legacy` except distinct select * from `<dataset>.fct_customer_orders`)
union all
(select * from `<dataset>.fct_customer_orders` except distinct select * from `<dataset>.customer_orders_legacy`)
```
