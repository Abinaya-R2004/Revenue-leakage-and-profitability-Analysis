select * from olist_revenue_profit 

--1. Top 10 most profitable product categories
SELECT product_category_name_english,
       SUM(profit) AS total_profit
FROM olist_revenue_profit
GROUP BY product_category_name_english
ORDER BY total_profit DESC
LIMIT 10;

--2. Monthly revenue & profit trend
SELECT order_month,
       SUM(actual_revenue) AS total_revenue,
       SUM(profit) AS total_profit
FROM olist_revenue_profit
GROUP BY order_month
ORDER BY order_month;

--3. Products with highest revenue loss
SELECT product_category_name_english,
       SUM(revenue_loss) AS total_loss
FROM olist_revenue_profit
GROUP BY product_category_name_english
ORDER BY total_loss DESC;

--4. Seller performance ranking
SELECT seller_id,
       SUM(profit) AS total_profit,
       RANK() OVER (ORDER BY SUM(profit) DESC) AS profit_rank
FROM olist_revenue_profit
GROUP BY seller_id;

--5. Average delivery time by delivery status
SELECT delivery_status,
       AVG(delivery_time) AS avg_delivery_days
FROM olist_revenue_profit
GROUP BY delivery_status;

--6. Customers generating highest lifetime value (LTV)
SELECT customer_unique_id,
       SUM(actual_revenue) AS lifetime_value
FROM olist_revenue_profit
GROUP BY customer_unique_id
ORDER BY lifetime_value DESC
LIMIT 10;

--7. Impact of delivery delay on review score
SELECT delivery_status,
       AVG(review_score) AS avg_review_score
FROM olist_revenue_profit
GROUP BY delivery_status;

--8. Payment type contribution to revenue
SELECT payment_type,
       SUM(payment_value) AS total_payment
FROM olist_revenue_profit
GROUP BY payment_type
ORDER BY total_payment DESC;

--9. Profit margin by product category
SELECT product_category_name_english,
       SUM(profit) / NULLIF(SUM(actual_revenue),0) * 100 AS profit_margin_pct
FROM olist_revenue_profit
GROUP BY product_category_name_english
ORDER BY profit_margin_pct DESC;

--10. Orders delivered late vs on time
SELECT delivery_status,
       COUNT(DISTINCT order_id) AS total_orders
FROM olist_revenue_profit
GROUP BY delivery_status;

--11. Top cities by total revenue
SELECT customer_city,
       SUM(actual_revenue) AS city_revenue
FROM olist_revenue_profit
GROUP BY customer_city
ORDER BY city_revenue DESC
LIMIT 10;

--12. High freight cost impact on profit
SELECT
    CASE
        WHEN freight_value > 50 THEN 'High Freight'
        ELSE 'Low Freight'
    END AS freight_category,
    SUM(profit) AS total_profit
FROM olist_revenue_profit
GROUP BY freight_category;

--13. Repeat vs single-time customers
SELECT
    CASE
        WHEN COUNT(DISTINCT order_id) > 1 THEN 'Repeat Customer'
        ELSE 'Single Order Customer'
    END AS customer_type,
    COUNT(*) AS customer_count
FROM olist_revenue_profit
GROUP BY customer_unique_id;

--14. Average order value (AOV)
SELECT
    SUM(actual_revenue) / COUNT(DISTINCT order_id) AS avg_order_value
FROM olist_revenue_profit;

--15. Best seller per state (Advanced Window Function)
SELECT seller_state,
       seller_id,
       total_profit
FROM (
    SELECT seller_state,
           seller_id,
           SUM(profit) AS total_profit,
           ROW_NUMBER() OVER (PARTITION BY seller_state ORDER BY SUM(profit) DESC) AS rn
    FROM olist_revenue_profit
    GROUP BY seller_state, seller_id
) t
WHERE rn = 1;

--16.Month-over-Month (MoM) Revenue Growth %
WITH monthly_revenue AS (
    SELECT
        order_month,
        SUM(CAST(actual_revenue AS NUMERIC)) AS revenue
    FROM olist_revenue_profit
    GROUP BY order_month
)
SELECT
    order_month,
    revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY order_month))
        / LAG(revenue) OVER (ORDER BY order_month) * 100, 2
    ) AS mom_growth_pct
FROM monthly_revenue;

--17.Category-wise Profit Contribution %
SELECT
    product_category_name_english,
    SUM(CAST(profit AS NUMERIC)) AS category_profit,
    ROUND(
        SUM(CAST(profit AS NUMERIC))
        / SUM(SUM(CAST(profit AS NUMERIC))) OVER () * 100, 2
    ) AS contribution_pct
FROM olist_revenue_profit
GROUP BY product_category_name_english
ORDER BY contribution_pct DESC;

--18.Top 3 Categories per Month by Revenue
WITH monthly_category AS (
    SELECT
        order_month,
        product_category_name_english,
        SUM(CAST(actual_revenue AS NUMERIC)) AS revenue
    FROM olist_revenue_profit
    GROUP BY order_month, product_category_name_english
)
SELECT *
FROM (
    SELECT *,
           RANK() OVER (PARTITION BY order_month ORDER BY revenue DESC) AS rnk
    FROM monthly_category
) t
WHERE rnk <= 3;

--19.Customer Cohort Analysis (First Purchase Month)
WITH first_purchase AS (
    SELECT
        customer_unique_id,
        MIN(order_month) AS cohort_month
    FROM olist_revenue_profit
    GROUP BY customer_unique_id
)
SELECT
    cohort_month,
    COUNT(DISTINCT customer_unique_id) AS customers
FROM first_purchase
GROUP BY cohort_month
ORDER BY cohort_month;

--20.Repeat Customer Revenue Share
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS order_count,
        SUM(CAST(actual_revenue AS NUMERIC)) AS revenue
    FROM olist_revenue_profit
    GROUP BY customer_unique_id
)
SELECT
    CASE
        WHEN order_count > 1 THEN 'Repeat Customer'
        ELSE 'Single Order Customer'
    END AS customer_type,
    SUM(revenue) AS total_revenue
FROM customer_orders
GROUP BY customer_type;

--21.Profit Impact of Delivery Delay
SELECT
    CASE
        WHEN CAST(delivery_time AS INT) > 10 THEN 'Delayed'
        ELSE 'On Time'
    END AS delivery_bucket,
    ROUND(AVG(CAST(profit AS NUMERIC)), 2) AS avg_profit
FROM olist_revenue_profit
GROUP BY delivery_bucket;

--22.Seller Performance Quartiles
SELECT
    seller_id,
    SUM(CAST(profit AS NUMERIC)) AS total_profit,
    NTILE(4) OVER (ORDER BY SUM(CAST(profit AS NUMERIC)) DESC) AS profit_quartile
FROM olist_revenue_profit
GROUP BY seller_id;

--23.High Freight vs Low Freight Profit Comparison(Business thresholding)
SELECT
    CASE
        WHEN CAST(freight_value AS NUMERIC) > 50 THEN 'High Freight'
        ELSE 'Low Freight'
    END AS freight_category,
    SUM(CAST(profit AS NUMERIC)) AS total_profit
FROM olist_revenue_profit
GROUP BY freight_category;

--24.Review Score vs Revenue Relationship(Behavioral Analytics)
SELECT
    CAST(review_score AS INT) AS review_score,
    ROUND(AVG(CAST(actual_revenue AS NUMERIC)), 2) AS avg_revenue
FROM olist_revenue_profit
GROUP BY review_score
ORDER BY review_score;

--25.Best Seller per State
WITH seller_profit AS (
    SELECT
        seller_state,
        seller_id,
        SUM(CAST(profit AS NUMERIC)) AS total_profit
    FROM olist_revenue_profit
    GROUP BY seller_state, seller_id
)
SELECT seller_state, seller_id, total_profit
FROM (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY seller_state ORDER BY total_profit DESC) AS rn
    FROM seller_profit
) t
WHERE rn = 1;












































