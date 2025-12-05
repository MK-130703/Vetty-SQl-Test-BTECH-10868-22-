I have used postgre SQL for all the question and approach are written just before the queries


Q1. What is the count of purchases per month (excluding refunded purchases)?


approach ->
first in  the question I have to only include where transaction is not refunded
then I have to truncate the date from the timestamp and finally with help of aggregate function (count)
I count how many such purchases happened in each month.


SELECT
    DATE_TRUNC('month', purchase_time)::date AS month_start_date, -- extraction of month from the 
    COUNT(*) AS purchase_count
FROM transactions
WHERE refund_item IS NULL        -- "not refunded" filter
GROUP BY DATE_TRUNC('month', purchase_time)
ORDER BY month_start_date;

Q2. How many stores receive at least 5 orders/transactions in October 2020?


approach ->
I solved this question with the help of common table expression I have to find the purchase number in the month of October
so I have used the where and and function to full fill the requirement of the month.
I have used the group by function for the aggregation and then having clause for the 
at least condition in the question.
Finally, count how many such stores

WITH store_order_counts AS (
    SELECT
        store_id,
        COUNT(*) AS order_count
    FROM transactions
    WHERE purchase_time >= TIMESTAMP '2020-10-01 00:00:00'
      AND purchase_time <  TIMESTAMP '2020-11-01 00:00:00'
    GROUP BY store_id
    HAVING COUNT(*) >= 5        -- “at least 5 orders” condition
)
SELECT
    COUNT(*) AS num_stores_with_5_plus_orders_in_oct_2020
FROM store_order_counts;

Q3. For each store, what is the shortest interval (in minutes) from purchase
    to refund time?


approach ->

Here i only have to consider for the refunded row so I ignore rest of them .For each transaction, I compute "refund_time - purchase_time" in minutes.
Then, I take the minimum of that value within each store_id.


SELECT
    store_id,
    MIN(EXTRACT(EPOCH FROM (refund_time - purchase_time)) / 60.0)
        AS shortest_refund_time_minutes
FROM transactions
WHERE refund_time IS NOT NULL
GROUP BY store_id
ORDER BY store_id;


 Q4. What is the gross_transaction_value of every store’s first order?

approach -> For each store, I want to identify the very first order they ever received.
 To do this, I use the ROW_NUMBER() window function and partition the data by store_id, ordering the transactions within each store by purchase_time.
 This ranks all orders for every store, starting from the earliest. After applying the ranking, I simply filter the results to keep only the rows where the rank equals 1—meaning the first order for each store—and return those values.



SELECT store_id, buyer_id, purchase_time AS first_order_time, gross_transaction_value AS first_order_gross_value
FROM (
    SELECT t.*, ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY purchase_time) AS r
    FROM transactions t
) s
WHERE r = 1
ORDER BY store_id;

Q5. What is the most popular item name that buyers order on their first purchase?

approach ->

For each buyer, I first determine their very first purchase by using the ROW_NUMBER() function, which ranks all transactions for each buyer based on the purchase time. Once I identify the first transaction for every buyer, I join this data with the items table so that I can retrieve the corresponding item names. After that, I count how many times each item appears as a first-purchase choice. Finally, I sort the results from the most frequent to the least frequent and return the item that is ordered first most often.




SELECT i.item_name, COUNT(*) AS times_ordered_as_first_purchase
FROM (
    SELECT buyer_id, store_id, item_id
    FROM (
        SELECT t.*, ROW_NUMBER() OVER (PARTITION BY buyer_id ORDER BY purchase_time) AS r
        FROM transactions t
    ) x
    WHERE r = 1
) fp
JOIN items i
  ON i.store_id = fp.store_id AND i.item_id = fp.item_id
GROUP BY i.item_name
ORDER BY times_ordered_as_first_purchase DESC, i.item_name
LIMIT 1;



Q6. Create a flag in the transactions table indicating whether the refund
    can be processed or not. Condition: refund must happen within 72 hours
    of purchase time.


approach ->
If a transaction doesn’t have a refund_time, then it’s automatically considered not processable. But if a refund_time does exist, I compare it to the purchase time plus 72 hours. If the refund occurred within that 72-hour window, I mark it as valid (TRUE or 1); otherwise, it’s marked as FALSE. This query is only selecting the data, not updating anything — it’s just demonstrating the logic.




SELECT
    t.*,
    CASE
        WHEN refund_item IS NOT NULL
             AND refund_item <= purchase_time + INTERVAL '72 hours'
            THEN TRUE       -- refund can be processed
        ELSE FALSE          -- refund either missing or too late
    END AS refund_processable
FROM transactions t;



Q7. Create a rank by buyer_id column in the transactions table and filter
    for only the second purchase per buyer. (Ignore refunds here.)

approach ->
Here, I focus only on the order in which each buyer makes their purchases and ignore any refund information. I use ROW_NUMBER() to rank all purchases for every buyer based on time, and once the ranking is assigned, I simply filter for the rows where the rank equals 2. That gives me the second purchase made by each buyer.



SELECT *
FROM (
    SELECT t.*, ROW_NUMBER() OVER (PARTITION BY buyer_id ORDER BY purchase_time) AS r
    FROM transactions t
) x
WHERE r = 2
ORDER BY buyer_id, purchase_time;







Q8. How will you find the second transaction time per buyer
    (don't use min/max; assume there were more transactions per buyer)?

approach ->
This query works the same way as the earlier one, but here I’m only returning the timestamp instead of the full transaction details. I use ROW_NUMBER() to order each buyer’s purchases by time, and once the rankings are assigned, I simply filter for the row where the rank equals 2. That lets me retrieve each buyer’s second purchase time along with their buyer_id.

SELECT buyer_id, purchase_time AS second_purchase_time
FROM (
    SELECT buyer_id, purchase_time,
           ROW_NUMBER() OVER (PARTITION BY buyer_id ORDER BY purchase_time) AS r
    FROM transactions
) x
WHERE r = 2
ORDER BY buyer_id;


















