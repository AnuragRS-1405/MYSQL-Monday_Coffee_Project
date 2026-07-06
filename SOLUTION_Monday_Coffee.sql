SELECT * FROM city;
SELECT * FROM customers;
SELECT * FROM products;
SELECT * FROM sales;

-- 1. Coffee Consumers count: 
-- Number of people in each city are estimated to consume coffee, given that 25% of the population does.
SELECT 
	city_name,
    ROUND(population/1000000,2) AS population_in_millions,
    ROUND((population*0.25)/1000000,2) AS coffee_consumer_in_millions,
    city_rank
FROM city;

-- 2. Total Revenue from coffee sales: 
-- Total revenue generated from coffee sales across all cities in as of 2023.
SELECT
	SUM(total)
FROM sales
WHERE EXTRACT(YEAR FROM sale_date)=2023;

SELECT
	ci.city_name,
	SUM(sa.total) as total_revenue_2023
FROM sales sa
JOIN customers cu
ON sa.customer_id=cu.customer_id
JOIN city ci
ON ci.city_id=cu.city_id
WHERE EXTRACT(YEAR FROM sale_date)=2023
GROUP BY ci.city_name
ORDER BY total_revenue_2023 DESC;

-- 3. Sales count for each product:
-- Units of each coffee product have been sold.
SELECT 
    pr.product_name,
    COUNT(sa.product_id) AS total_units
FROM sales sa
JOIN products pr
ON pr.product_id=sa.product_id
GROUP BY product_name
ORDER BY total_units DESC;

-- 4. Average Sales amount per city:
-- Average sales amount per customers in each city.
SELECT 
	SUM(total) 
FROM sales;

SELECT 
	COUNT(customer_id) 
FROM customers;

SELECT 
	ci.city_name,
	SUM(sa.total) AS total_sales,
    COUNT(DISTINCT cu.customer_id) AS total_customers,
    ROUND(SUM(sa.total)/COUNT(DISTINCT cu.customer_id),2) AS avg_sales
FROM sales sa
JOIN customers cu
ON sa.customer_id=cu.customer_id
JOIN city ci
ON cu.city_id=ci.city_id
GROUP BY city_name
ORDER BY avg_sales DESC ,total_sales DESC;

-- 5. City population and coffee customers:
-- List of cities along with their population and estimated coffee customers.
SELECT
	ci.city_id,
	ci.city_name,
    ROUND((ci.population*0.25)/1000000,2) AS coffee_consumer_in_millions,
    COUNT(DISTINCT cu.customer_id) AS customer_count
FROM city ci
JOIN customers cu
ON ci.city_id=cu.city_id
GROUP BY ci.city_id
ORDER BY coffee_consumer_in_millions DESC;

-- 6. Top selling products of each city:
-- Top 3 selling products of each city based on the sales volume.
SELECT * FROM(
	SELECT 
		ci.city_name,
		pr.product_name,
		COUNT(sa.sale_id) AS sales_volume,
		DENSE_RANK() OVER(PARTITION BY ci.city_name ORDER BY COUNT(sa.sale_id) DESC) AS `rank`
	FROM sales sa
	JOIN customers cu
	ON cu.customer_id=sa.customer_id
	JOIN products pr
	ON pr.product_id=sa.product_id
	JOIN city ci
	ON ci.city_id=cu.city_id
	GROUP BY ci.city_name,pr.product_name
) AS rank_top_selling
WHERE `rank`<=3;

-- 7. Customer segmentation by city:
-- Unique customers in each city who have purchased coffee products
SELECT 
	ci.city_name,
	COUNT(DISTINCT cu.customer_id) AS total_customers
FROM sales sa
JOIN customers cu
ON sa.customer_id=cu.customer_id
JOIN city ci
ON cu.city_id=ci.city_id
JOIN products pr
ON pr.product_id=sa.product_id
WHERE sa.product_id<=14
GROUP BY ci.city_name
ORDER BY total_customers DESC;

-- 8. Average Sale vs Rent:
-- Find each city and their average sale per customer and avg rent per customer.
WITH avg_sales_cte AS(
	SELECT 
		ci.city_name,
		SUM(sa.total) AS total_sales,
		COUNT(DISTINCT cu.customer_id) AS total_customers,
		ROUND(SUM(sa.total)/COUNT(DISTINCT cu.customer_id),2) AS avg_sales
	FROM sales sa
	JOIN customers cu
	ON sa.customer_id=cu.customer_id
	JOIN city ci
	ON cu.city_id=ci.city_id
	GROUP BY city_name
	ORDER BY avg_sales DESC ,total_sales DESC
),
avg_rent_cte AS(
	SELECT
		city_name,
        estimated_rent
	FROM city
)
SELECT 
	asa.city_name,
    are.estimated_rent,
    asa.total_customers,
    asa.avg_sales,
    ROUND(are.estimated_rent/asa.total_customers,2) AS avg_rent
FROM avg_sales_cte asa
JOIN avg_rent_cte are
ON asa.city_name=are.city_name
ORDER BY asa.avg_sales DESC, avg_rent ASC;

-- 9. Monthly Sales Growth:
-- Sales growth rate: Calculate the percentage growth (or decline) in sales over different time periods (monthly) by each city.
WITH montly_sales_cte AS(	
    SELECT 
		ci.city_name,
		EXTRACT(YEAR FROM sa.sale_date) AS year_sale,
		EXTRACT(MONTH FROM sa.sale_date) AS month_sale,
		SUM(sa.total) AS total_month_sales
	FROM sales sa
	JOIN customers cu
	ON sa.customer_id=cu.customer_id
	JOIN city ci
	ON ci.city_id=cu.city_id
	GROUP BY ci.city_name,month_sale,year_sale
	ORDER BY ci.city_name,year_sale,month_sale
),
growth_sales_cte AS(
	SELECT 
		* ,
        LAG(total_month_sales,1) OVER(PARTITION BY city_name ORDER BY year_sale,month_sale) AS last_month_sales
    FROM montly_sales_cte
)
SELECT 
	*,
    ROUND(((total_month_sales-last_month_sales)/last_month_sales)*100,2) AS percentage_growth
FROM growth_sales_cte
WHERE last_month_sales IS NOT NULL;

-- 10. Market Potential Analysis:
-- Identify top 3 city based on highest sales, return city name, total sale, total rent, total customers, estimated coffee consumer.
WITH total_sales_cte AS(
	SELECT 
		ci.city_name,
		SUM(sa.total) AS total_sales,
		COUNT(DISTINCT cu.customer_id) AS total_customer,
		ROUND(SUM(sa.total)/COUNT(DISTINCT cu.customer_id),2) AS avg_sales
	FROM sales sa
	JOIN customers cu
	ON cu.customer_id=sa.customer_id
	JOIN city ci
	ON ci.city_id=cu.city_id
	GROUP BY ci.city_name
	ORDER BY total_sales DESC
),
avg_sales_cte AS(
	SELECT 
		city_name,
		estimated_rent,
		ROUND((population/1000000)*0.25,2) AS coffee_customer_millions
	FROM city
)
SELECT 
	tsct.city_name,
    tsct.total_sales,
    asct.coffee_customer_millions,
    tsct.total_customer,
    asct.estimated_rent,
    tsct.avg_sales,
    ROUND(estimated_rent/total_customer,2) AS avg_rent,
    ROUND(tsct.total_sales/asct.estimated_rent,2) AS sales_to_rent_ratio
FROM total_sales_cte tsct
JOIN avg_sales_cte asct
ON tsct.city_name=asct.city_name
ORDER BY total_sales DESC,coffee_customer_millions DESC;

-- TOP 3 RECOMMENDATIONS:
/*
1.	PUNE:
	a) Highest overall sales among all cities, indicating the strongest revenue-generating market.
	b) Highest sales-to-rent ratio, meaning every rupee spent on rent generates the maximum sales, resulting in the best rental efficiency and profit potential.
	c) Highest average sales per store while maintaining one of the lowest average rents, showing excellent store performance with controlled operating costs.

2.	JAIPUR:
	a) Among the top-performing cities in total sales and has the second-highest sales-to-rent ratio, making it one of the most cost-efficient markets.
	b) Lowest average rent per customer, indicating lower operational costs for acquiring and serving customers.
	c) Highest customer count, demonstrating strong market demand and significant opportunities for future expansion.
    
3.	CHENNAI:
	a) One of the highest total sales among all cities, reflecting a strong and stable revenue base.
	b) Second-highest average sales per store after Pune, indicating consistently high-performing outlets.
	c) Ranks among the top three in sales-to-rent ratio, showing a healthy balance between revenue generation and rental costs, making it a profitable expansion market.
*/

