with
    -- Import CTEs
    customers as (select * from {{ ref("stg_jaffle_shop__customers") }}),
    orders as (select * from {{ ref("stg_jaffle_shop__orders") }}),
    payments as (select * from {{ ref("stg_stripe__payments") }}),

    -- Logical CTEs
    grouped_payments as (
        select
            order_id,
            max(created_at) as payment_finalized_date,
            sum(amount) as total_amount_paid
        from payments
        where status = 'success'
        group by 1
    ),

    paid_orders as (
        select
            orders.order_id,
            orders.customer_id,
            orders.order_date as order_placed_at,
            orders.status as order_status,
            grouped_payments.total_amount_paid,
            grouped_payments.payment_finalized_date,
            customers.first_name as customer_first_name,
            customers.last_name as customer_last_name
        from orders
        left join grouped_payments on orders.order_id = grouped_payments.order_id
        left join customers on orders.customer_id = customers.customer_id
    ),

    customer_first_orders as (
        select
            *,
            -- customer's first order date, repeated on each of their orders
            min(order_placed_at) over (partition by customer_id) as first_order_date
        from paid_orders
    ),

    -- Final CTEs
    final as (
        select
            customer_id,
            order_id,
            order_placed_at,
            order_status,
            total_amount_paid,
            payment_finalized_date,
            customer_first_name,
            customer_last_name,
            row_number() over (order by order_id) as transaction_seq,
            row_number() over (
                partition by customer_id order by order_id
            ) as customer_sales_seq,
            case
                when first_order_date = order_placed_at then 'new' else 'return'
            end as new_vs_returning,
            -- running total of everything the customer has paid up to this order
            sum(total_amount_paid) over (
                partition by customer_id
                order by order_id
                rows between unbounded preceding and current row
            ) as customer_lifetime_value,
            first_order_date
        from customer_first_orders
    )

select *
from final
