CREATE DATABASE new_wheels;
USE new_wheels;
DESCRIBE customer_t;
DESCRIBE order_t;
DESCRIBE product_t;
DESCRIBE shipper_t;

/*-- [Q1] What is the distribution of customers across states?*/
SELECT 
    state, COUNT(customer_id) AS no_of_customers
FROM
    customer_t
GROUP BY state ORDER BY no_of_customers DESC;

/* Observation:
- Overall Reach: New Wheels has 994 customers spread across 49 states (averaging ~20.3 customers per state, median 14). 
- High Geographic Concentration: Demand is heavily concentrated in four major states:
 California (97), 
 Texas (97), 
 Florida (86) and 
 New York (69), 
 which together account for 35.1% (349 customers) of the entire customer base. 
 Including District of Columbia (35) which is in the 5th place, these top 5 states drive 38.6% (384 out of 994) of total customers. 
- The top 10 drive 53.6% (533 out of 994). 
- The bottom 10 states contribute just 3.0% (30 customers) combined, with Maine, Wyoming and Vermont recording only 1 customer each.*/

/*-- [Q2] What is the average rating in each quarter?*/
SELECT 
    quarter_number,
    AVG(CASE customer_feedback
        WHEN 'very bad' THEN 1
        WHEN 'bad' THEN 2
        WHEN 'okay' THEN 3
        WHEN 'good' THEN 4
        WHEN 'very good' THEN 5
    END) AS average_rating
FROM
    order_t
GROUP BY quarter_number
ORDER BY quarter_number;

/* Observation:
- Average customer ratings fell every single quarter, dropping from 3.55 in Q1 to 2.40 in Q4—a total decline of 1.16 points across the year.
- The pace of decline worsened each quarter as it was falling by -0.20 points in Q2, -0.40 points in Q3, and -0.56 points in Q4.
- Rating stayed above the feed back category "okay" (3.0) in Q1 (3.55) and Q2 (3.36). 
- Ratings dipped just under 3.0 in Q3 (2.96) and slid toward the "bad" (2.0) mark in Q4 (2.40).*/ 

/*-- [Q3] Are customers getting more dissatisfied over time?*/
WITH 
feedback_count AS
(SELECT 
customer_feedback, 
COUNT(customer_id) AS types_of_feedback, 
quarter_number, 
SUM(COUNT(customer_id)) OVER (PARTITION BY quarter_number) AS fb_per_quarter
FROM 
order_t 
GROUP BY customer_feedback , quarter_number 
ORDER BY quarter_number)
SELECT 
    customer_feedback,
    types_of_feedback,
    quarter_number,
    (types_of_feedback * 100) / fb_per_quarter AS feedback_percentage_per_quarter
FROM
    feedback_count
GROUP BY quarter_number , customer_feedback
ORDER BY quarter_number , feedback_percentage_per_quarter DESC;

/*--- Answer: YES ----*/
/* Observation:
- The combination of "Bad" and "Very Bad" share climbed every quarter:
from 22.26% (69 of 310 orders) in Q1 to 29.01% (76 of 262) in Q2, 40.61% (93 of 229) in Q3, and 59.80% (119 of 199) in Q4 (+37.54 percentage points overall). 
"Very Bad" alone nearly tripled from 10.97% (34) in Q1 to 30.65% (61) in Q4.

- The Positive combination of "Good" and "Very Good" share fell from 58.71% (182) in Q1 to 50.76% (133) in Q2, 
37.55% (86) in Q3 and just 20.10% (40) in Q4 (-38.61 percentage points overall).*/

/*--[Q4] Which are the top 5 vehicle makers preferred by the customer*/
SELECT 
    p.vehicle_maker, COUNT(o.customer_id) AS customer_count
FROM
    product_t p
        JOIN
    order_t o ON p.product_id = o.product_id
GROUP BY p.vehicle_maker
ORDER BY customer_count DESC
LIMIT 5;

/* Observation:
- Chevrolet leads all brands with 83 orders (8.3% of total orders), followed by Ford (63; 6.3%), Toyota (52; 5.2%), and a tie between Pontiac (50; 5.0%) and Dodge (50; 5.0%).
- Together, these top 5 makers account for 298 orders nearly 30% (29.8%) of New Wheels' 1,000 total orders.
- Four of the top five preferred: Chevrolet, Ford, Pontiac, and Dodge are American brands, accounting for 246 of the top 298 orders (82.6%), with Toyota serving as the sole international brand in the top tier.*/ 

/*-- [Q5] What is the most preferred vehicle make in each state?*/
WITH 
vehicle_sales AS (
    SELECT 
    c.state,
    p.vehicle_maker,
    COUNT(c.customer_id) AS sales_count
FROM
    order_t o
        JOIN
    customer_t c ON o.customer_id = c.customer_id
        JOIN
    product_t p ON o.product_id = p.product_id
GROUP BY c.state , p.vehicle_maker)
SELECT 
    state, vehicle_maker, sales_count
FROM 
(
SELECT 
    state, vehicle_maker, sales_count, 
    RANK() OVER (PARTITION BY state ORDER BY sales_count DESC) AS vehicle_rank 
FROM 
    vehicle_sales) ranked
WHERE 
    vehicle_rank = 1;
    
/* Observation:
- Across all 49 states, `vehicle_rank = 1` returns 143 rows because many states have ties (such as Arkansas and Hawaii with 6 makers tied at 1 order each, Kansas with 13 makers tied at 1 and many more states).
- Higher volume states show stronger standalone leaders:
  led by Texas with Chevrolet (9 orders), 
  Florida with Toyota (7), 
  Ohio with Chevrolet (6), 
  followed by Colorado (Chevrolet, 5), Alabama (Dodge, 5), Maryland (Ford, 5), Virginia (Ford, 5), and Washington (Chevrolet, 5).
- Counting all rank 1 appearances (including ties), Chevrolet leads across 17 states, followed by Dodge (12), Pontiac (11), Ford (10) and Toyota (9).*/

/*-- [Q6] What is the trend of number of orders by quarters?*/
SELECT 
    quarter_number, COUNT(order_id) AS order_count
FROM
    order_t
GROUP BY quarter_number
ORDER BY quarter_number;

/*--- Answer: Order count decreases as the quarter number increases ----*/
/* Observation:
- Order volume fell every single quarter:
  dropping from 310 orders in Q1 to 262 in Q2, 229 in Q3 and 199 in Q4. 
  A cumulative decline of 111 orders from Q1 to Q4. */
  
  /*-- [Q7] What is the quarter over quarter % change in revenue?*/
WITH revenue_by_quarter AS 
(SELECT 
    quarter_number, SUM(vehicle_price) AS revenue
FROM
    order_t
GROUP BY quarter_number), 
revenue_comparison AS 
(SELECT 
    quarter_number, 
    revenue, 
    LAG(revenue) OVER(ORDER BY quarter_number) AS previous_revenue 
FROM revenue_by_quarter)
SELECT 
    quarter_number,
    revenue,
    previous_revenue,
    CASE
        WHEN previous_revenue IS NULL THEN NULL
        ELSE ((revenue - previous_revenue) / previous_revenue) * 100
    END AS qoq_change_percentage
FROM
    revenue_comparison;
    
    /* Observation:
- Quarterly revenue fell every quarter from 26,519,199.19 in Q1 to 15,280,009.98 in Q4.*/

/*--[Q8] What is the trend of revenue and orders by quarters?*/
SELECT 
    quarter_number,
    SUM(vehicle_price) AS revenue,
    COUNT(order_id) AS order_count
FROM
    order_t
GROUP BY quarter_number
ORDER BY quarter_number;

/* Observation:
- Both revenue and order count declined in every quarter from Q1 to Q4.
- Revenue fell from 26,519,199.19 to 15,280,009.98, a drop of 11,239,189.21
- While orders dropped from 310 to 199 , a drop of 111 orders.*/

/*--[Q9] What is the average discount offered for different types of credit cards?*/
SELECT 
    c.credit_card_type, AVG(o.discount) AS avg_discount
FROM
    customer_t c
        JOIN
    order_t o ON c.customer_id = o.customer_id
GROUP BY c.credit_card_type;

/* Observation:
- Across all 16 credit card types, average discounts sit in a relatively narrow band between 0.584000 and 0.643846
- "laser" records the highest average discount at 0.643846, followed by "mastercard" (0.629500) and "maestro" (0.624219), 
  while "diners-club-international" (0.584000), "solo" (0.585000) and "diners-club-enroute" (0.599792) sit at the lower end.*/

/*--[Q10] What is the average time taken to ship the placed orders for each quarters?*/
SELECT 
    quarter_number,
    AVG(DATEDIFF(ship_date, order_date)) AS avg_shipping_time
FROM
    order_t
GROUP BY quarter_number
ORDER BY quarter_number;

/* Observation:
- Average order-to-ship duration climbed every single quarter from 57.17 days in Q1 to 174.10 days in Q4, this is an increase of +116.93 days.
- Quarter 2 rose moderately by +13.94 days to 71.11 days, then jumped dramatically by +46.64 days in Q3 to 117.76 days and by another +56.34 days in Q4 to 174.10 days.
- The shipping delays in Q3 and Q4 align directly with falling average ratings, increasing dissatisfaction, and shrinking order counts.*/ 
------------------------------------------------------------------------------------------------------------------------------------    
    