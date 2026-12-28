with

-- 1. IMPORT CTEs: los datos crudos, declarados en src_*.yml

customers as (

    select * from {{ source('jaffle_shop', 'customers') }}

),

orders as (

    select * from {{ source('jaffle_shop', 'orders') }}

),

payments as (

    select * from {{ source('stripe', 'payment') }}

),

-- 2. LOGICAL CTEs: cada subquery del legacy, con nombre propio

-- antes: subquery "p" dentro de paid_orders
completed_payments as (

    select
        orderid as order_id,
        max(created) as payment_finalized_date,
        sum(amount) / 100.0 as total_amount_paid

    from payments
    where status <> 'fail'
    group by 1

),

paid_orders as (

    select
        orders.id as order_id,
        orders.user_id as customer_id,
        orders.order_date as order_placed_at,
        orders.status as order_status,
        completed_payments.total_amount_paid,
        completed_payments.payment_finalized_date,
        customers.first_name as customer_first_name,
        customers.last_name as customer_last_name

    from orders
    left join completed_payments on orders.id = completed_payments.order_id
    left join customers on orders.user_id = customers.id

),

-- el legacy tambien calculaba most_recent_order_date y number_of_orders, pero nadie los usaba
customer_orders as (

    select
        customers.id as customer_id,
        min(orders.order_date) as first_order_date

    from customers
    left join orders on customers.id = orders.user_id
    group by 1

),

-- antes: subquery "x" (clv_bad). Total acumulado del cliente hasta cada orden
customer_running_total as (

    select
        paid_orders.order_id,
        sum(previous_orders.total_amount_paid) as customer_lifetime_value

    from paid_orders
    left join paid_orders as previous_orders
        on paid_orders.customer_id = previous_orders.customer_id
        and paid_orders.order_id >= previous_orders.order_id
    group by 1

),

-- 3. FINAL CTE: mismas columnas y mismo orden que el legacy

final as (

    select
        paid_orders.order_id,
        paid_orders.customer_id,
        paid_orders.order_placed_at,
        paid_orders.order_status,
        paid_orders.total_amount_paid,
        paid_orders.payment_finalized_date,
        paid_orders.customer_first_name,
        paid_orders.customer_last_name,

        row_number() over (order by paid_orders.order_id) as transaction_seq,

        row_number() over (
            partition by paid_orders.customer_id
            order by paid_orders.order_id
        ) as customer_sales_seq,

        case
            when customer_orders.first_order_date = paid_orders.order_placed_at then 'new'
            else 'return'
        end as nvsr,

        customer_running_total.customer_lifetime_value,
        customer_orders.first_order_date as fdos

    from paid_orders
    left join customer_orders on paid_orders.customer_id = customer_orders.customer_id
    left join customer_running_total on paid_orders.order_id = customer_running_total.order_id

)

select * from final
order by order_id
