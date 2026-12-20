select 
    id as payment_id,
    orderid as order_id,
    paymentmethod,
    status,
    amount / 100 as amount, -- cents converted to dollars
    created as created_at

from {{ source('stripe', 'payments') }}