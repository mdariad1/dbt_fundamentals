select
    id as payment_id,
    orderid as order_id,
    paymentmethod,
    status,
    -- cents converted to dollars; decimal keeps amounts exact (float sums can drift)
    cast(amount / 100.0 as decimal(18, 2)) as amount,
    created as created_at,
    _batched_at

from {{ source("stripe", "payments") }}
