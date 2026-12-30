-- Auditoria del refactor: debe devolver 0 filas.
-- Redondea los montos para no marcar como diferencia los decimales de FLOAT64.
with

legacy as (

    select * replace (
        round(total_amount_paid, 2) as total_amount_paid,
        round(customer_lifetime_value, 2) as customer_lifetime_value
    )
    from {{ ref('customer_orders_legacy') }}

),

refactored as (

    select * replace (
        round(total_amount_paid, 2) as total_amount_paid,
        round(customer_lifetime_value, 2) as customer_lifetime_value
    )
    from {{ ref('fct_customer_orders') }}

),

only_legacy as (

    select * from legacy
    except distinct
    select * from refactored

),

only_refactored as (

    select * from refactored
    except distinct
    select * from legacy

)

select 'solo en legacy' as donde, * from only_legacy
union all
select 'solo en refactor' as donde, * from only_refactored
