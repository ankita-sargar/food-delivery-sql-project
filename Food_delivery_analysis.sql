-- FOOD DELIVERY SQL PROJECT

-- Database & Table Creation

create database food_delivery_project;
use food_delivery_project;

DROP TABLE IF EXISTS orders;

-- create table

CREATE TABLE orders (
    restaurant_id INT,
    restaurant_name TEXT,
    subzone TEXT,
    city TEXT,
    order_id BIGINT,
    order_placed_at TEXT,
    order_status TEXT,
    delivery TEXT,
    distance TEXT,
    items_in_order TEXT,
    instructions TEXT,
    discount_construct TEXT,
    bill_subtotal TEXT,
    packaging_charges TEXT,
    restaurant_discount_promo INT,
    restaurant_discount_flat TEXT,
    gold_discount TEXT,
    brand_pack_discount TEXT,
    total DECIMAL(10,2),
    rating INT,
    review TEXT,
    cancellation_reason TEXT,
    restaurant_compensation TEXT,
    restaurant_penalty TEXT,
    kpt_duration INT,
    rider_wait_time INT,
    order_ready_marked TEXT,
    customer_complaint_tag TEXT,
    customer_id TEXT
);



-- To load file

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/clean_data_food_delivery.csv'
INTO TABLE orders
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

select * from orders;

select count(*) from orders;

-- Initial Data Exploration

-- 1) Order Status check
select distinct order_status from orders;

-- 2) Total Orders
select count(*) as Total_Orders from orders;

-- 3) Cities count
select count(distinct city) as Total_Cities from orders;

-- 4) Restaurants count
select count(distinct restaurant_name) as Restaurant_names from orders;

-- 5) Top Restaurants by Orders
select restaurant_name , count(*) as total_orders from orders
group by restaurant_name
order by  total_orders desc
limit 2;

-- 6) Ratings available vs missing
SELECT 
COUNT(*) AS total_rows,
COUNT(rating) AS rating_available,
COUNT(*) - COUNT(rating) AS rating_missing
FROM orders;

UPDATE orders
SET rating = NULL
WHERE rating = '';

-- Without update, we can also use this approach
SELECT 
COUNT(*) AS total_rows,
SUM(CASE WHEN rating IS NULL OR rating = '' THEN 1 ELSE 0 END) AS actual_missing
FROM orders;


-- Data Cleaning

-- 1) Text to numeric conversion
SELECT DISTINCT distance FROM orders;

-- To convert this distance to numeric i am creating one new column
ALTER TABLE orders
ADD COLUMN distance_km DECIMAL(5,2);

-- Update values
update orders
set distance_km =
CASE
	WHEN distance = '<1km' THEN 0.5
    ELSE REPLACE(distance, 'km', '')
    END;

SELECT distance, distance_km 
FROM orders 
LIMIT 20;

-- 2) Time Column Cleaning (order_places_at)

select order_placed_at from orders
limit 10;

-- This column contains mix of text like time and date so we have to separate them

-- 1) order_time column
alter table orders add column order_time time;
update orders 
set order_time = time(str_to_date(order_placed_at,'%h:%i %p, %M %d %Y')); -- hr,min,am/pm,mon,day,yr

-- 2) order_date column
alter table orders add column order_date date;
update orders
set order_date = date(str_to_date(order_placed_at, '%h:%i %p, %M %d %Y'));

-- 3) order_hour column
alter table orders add column order_hour int;
update orders 
set order_hour = hour(str_to_date(order_placed_at, '%h:%i %p, %M %d %Y'));

select order_placed_at, order_time, order_date, order_hour from orders
limit 10;


-- Basic Analysis

-- 1) Peak Order Time Analysis
-- Top 3 Peak Hours (Orders by Hour)
    
select order_hour, count(*) as Total_orders
from orders
group by order_hour
order by total_orders desc
limit 3;

	-- The highest number of orders are placed between 7 PM and 9 PM, indicating peak dinner hours.
	-- Order volume peaks during evening hours (7 PM–9 PM), suggesting high demand during dinner time.
	-- Businesses should allocate more delivery resources during these hours.


-- 2) Top Restaurants Analysis
select restaurant_name, count(*) as Total_orders from orders
group by restaurant_name
order by Total_orders desc;

	-- The order distribution is highly skewed, with Aura Pizzas capturing the majority of demand.
	-- This suggests strong brand preference or better service/offerings compared to competitors.


-- 3) Delivery Performance Analysis
select 
AVG(distance_km) as avg_distance,
AVG(kpt_duration) as avg_kpt,
AVG(rider_wait_time) as avg_wait_time
from orders;

	-- The average delivery distance is around 4 km, with an average preparation time of 17 minutes and rider wait time of approximately 5 minutes.
	-- This indicates moderate delivery distances but highlights potential inefficiencies in order readiness, leading to rider waiting time.
    
    
-- 4) Cancellation Analysis
select order_status, count(*) as Total_orders from orders
group by order_status;

	-- The majority of orders (~99%) are successfully delivered, indicating strong operational efficiency.
    -- However, a small percentage of orders are rejected or returned, with rejections being the most common issue.
    
    -- with a very low failure rate. However, rejected orders represent the primary area of concern and could be further analyzed to improve customer experience.”
    
    
-- 5) Rating Analysis
select rating, count(*) as total_orders from orders
group by rating
order by total_orders desc;

	-- A large majority of customers (~88%) do not provide ratings. 
    -- However, among those who do, most ratings are positive (4–5 stars), indicating overall customer satisfaction.
    
    
-- 6) Do delivery distance and rider wait time have any impact on customer ratings?
SELECT 
rating,
AVG(distance_km) AS avg_distance,
AVG(rider_wait_time) AS avg_wait
FROM orders
WHERE rating IS NOT NULL
GROUP BY rating
ORDER BY rating DESC;

	-- There is no strong correlation between delivery distance or rider wait time and customer ratings.
    -- This suggests that other factors such as food quality, packaging, or service experience play a more significant role in customer satisfaction.
    
    
-- Advanced Analysis

-- 1) Above Average Restaurants
SELECT restaurant_name, COUNT(*) AS total_orders
FROM orders
GROUP BY restaurant_name
HAVING COUNT(*) > (
    SELECT AVG(order_count) 
    FROM (
        SELECT COUNT(*) AS order_count 
        FROM orders 
        GROUP BY restaurant_name
    ) t
);

	-- Aura Pizzas and Swaad are the only restaurants performing above the average order volume,
    -- indicating that customer demand is highly concentrated among these top performers.


-- 2) Ranking of Restaurants Based on Total Orders
SELECT 
restaurant_name,
COUNT(*) AS total_orders,
RANK() OVER (ORDER BY COUNT(*) DESC) AS rank_position
FROM orders
GROUP BY restaurant_name;

	-- Aura Pizzas ranks first with the highest order volume, followed by Swaad.
    -- The remaining restaurants have significantly lower ranks, highlighting an uneven distribution of demand.
    
    
-- 3) Cumulative Growth of Orders Over Time (Trend Analysis)
SELECT 
order_date,
COUNT(*) AS daily_orders,
SUM(COUNT(*)) OVER (ORDER BY order_date) AS running_total
FROM orders
GROUP BY order_date;

	-- The running total shows a steady increase in orders over time, indicating consistent demand growth and stable business performance.


-- 4) Analysis of Average Order Value and Discount Impact
SELECT 
AVG(total) AS avg_order_value,
AVG(restaurant_discount_promo) AS avg_discount
FROM orders;

	-- The average order value is around 682, while the average discount is approximately 65,
    -- suggesting that discounts play a noticeable role in influencing customer purchases.


-- 5) Customer Satisfaction Distribution Based on Ratings
SELECT 
CASE 
    WHEN rating >= 4 THEN 'Good'
    WHEN rating = 3 THEN 'Average'
    ELSE 'Bad'
END AS rating_category,
COUNT(*) 
FROM orders
WHERE rating IS NOT NULL
GROUP BY rating_category;

	-- Most ratings fall under the ‘Good’ category, indicating a generally positive customer experience,
    -- while only a small portion of customers report negative or average experiences.
    
    
-- 6) Order Distribution by Day of Week 

SELECT 
DAYNAME(order_date) AS day_name,
COUNT(*) AS total_orders
FROM orders
GROUP BY day_name
ORDER BY total_orders DESC;

	-- The analysis shows that Saturday has the highest number of orders, followed by Friday and Wednesday, indicating increased demand during weekends and late weekdays.
	-- Monday has the lowest order volume, suggesting relatively lower demand at the beginning of the week.
    
/*
Final Conclusion

Performed end-to-end analysis on a food delivery dataset using SQL, including data cleaning, transformation,
and advanced querying to derive insights on peak order times, restaurant performance, delivery efficiency, and customer behavior.

This project helped me understand how to clean real-world data, apply SQL techniques, and convert data into actionable business insights.

*/

