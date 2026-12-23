with
    customers as (select * from {{ ref("stg_customers") }}),

    orders as (select * from {{ ref("stg_orders") }}),

    customer_orders as (

        select
            customer_id,

            min(order_date) as first_order_date,
            max(order_date) as most_recent_order_date,
            count(order_id) as number_of_orders

        from orders

        group by 1

    ),

    fact_orders as (select * from {{ ref("fct_orders") }}),

    total_spent as (
        select customer_id, coalesce(sum(amount), 0) as total_amount_spent
        from fact_orders
        group by 1
    ),

    final as (

        select
            customers.customer_id,
            customers.first_name,
            customers.last_name,
            customer_orders.first_order_date,
            customer_orders.most_recent_order_date,
            coalesce(customer_orders.number_of_orders, 0) as number_of_orders,
            coalesce(total_spent.total_amount_spent, 0) as lifetime_value

        from customers

        left join customer_orders using (customer_id)
        left join total_spent using (customer_id)

    )

select *
from final
