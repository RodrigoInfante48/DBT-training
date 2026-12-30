with

customers as (

    select * from {{ ref('stg_jaffle_shop__customers') }}

),

paid_orders as (

    select * from {{ ref('int_orders') }}

),

-- mismas columnas y mismas reglas que customer_orders_legacy
final as (

    select
        paid_orders.order_id,
        paid_orders.customer_id,
        paid_orders.order_placed_at,
        paid_orders.order_status,
        paid_orders.total_amount_paid,
        paid_orders.payment_finalized_date,
        customers.first_name as customer_first_name,
        customers.last_name as customer_last_name,

        -- consecutivo entre todas las ordenes
        row_number() over (order by paid_orders.order_id) as transaction_seq,

        -- consecutivo dentro del cliente
        row_number() over (
            partition by paid_orders.customer_id
            order by paid_orders.order_id
        ) as customer_sales_seq,

        -- nuevo o recurrente: 'new' en todas las ordenes de su primera fecha de compra
        case
            when paid_orders.order_placed_at = min(paid_orders.order_placed_at) over (
                partition by paid_orders.customer_id
            ) then 'new'
            else 'return'
        end as nvsr,

        -- total pagado por el cliente hasta esta orden
        sum(paid_orders.total_amount_paid) over (
            partition by paid_orders.customer_id
            order by paid_orders.order_id
        ) as customer_lifetime_value,

        -- fecha de la primera orden
        min(paid_orders.order_placed_at) over (
            partition by paid_orders.customer_id
        ) as fdos

    from paid_orders
    left join customers on paid_orders.customer_id = customers.customer_id

)

select * from final
