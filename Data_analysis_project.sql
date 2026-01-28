use Data_Analsyis_project

select * from fact_sales

SELECT
    DATETRUNC(MONTH,order_date) AS order_year,
    SUM(sales_amount) AS total_sales,
    SUM(quantity) AS total_quantity,
    COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH,order_date)
ORDER BY order_year;


--Cumilative analysis(moving average and sum of sales for every month)
select
order_date,
sales,
avg_price,
sum(sales) over(order by order_date) as running_total_sales,
avg(avg_price) over(order by order_date) as running_avg
from(select 
 DATETRUNC(Month,order_date) AS order_date,
sum(sales_amount) as sales,
avg(price) as avg_price
from fact_sales
where order_date is not null
group by DATETRUNC(Month,order_date)
) t

--performace analysis /* analyse yearly performance of products by compareing there sales to average sales 
--performance of the product and the previous year sales 
select * from dim_products
select* from fact_sales

WITH Yearly_product_sales AS (
    SELECT 
        YEAR(f.order_date) AS order_year,
        p.product_name,
        SUM(f.sales_amount) AS total_sales
    FROM fact_sales AS f
    LEFT JOIN dim_products AS p
        ON f.product_key = p.product_key
    WHERE f.order_date IS NOT NULL
    GROUP BY 
        YEAR(f.order_date),
        p.product_name
)

SELECT
    order_year,
    product_name,
    total_sales,
	avg(total_sales) over(partition by product_name ) as avg_sales,
	(total_sales-(avg(total_sales) over(partition by product_name )))  as diff,

	case when (total_sales-(avg(total_sales) over(partition by product_name )))>0 then 'Above Avg'
	     when (total_sales-(avg(total_sales) over(partition by product_name )))<0 then 'Below Avg'
		 else 'Avg'
		 end as avg_cahnge,
   lag(total_sales) over(partition by product_name order by order_year ) as py_sales,
   (total_sales-lag(total_sales) over(partition by product_name order by order_year )) as diff_sales,

   case when (total_sales-(lag(total_sales) over(partition by product_name order by order_year )))>0 then 'Increase'
	     when (total_sales-(lag(total_sales) over(partition by product_name order by order_year )))<0 then 'Decrease'
		 else 'No Change'
		 end as Sales_change

FROM Yearly_product_sales
ORDER BY product_name, order_year;


---Part To Whole 
---Which Ctegory Contributes more to overal sales
with total_sales_by_category as(
select
p.category,
sum(f.sales_amount) as total_sales
from fact_sales f left join dim_products p
on f.product_key =p.product_key
group by p.category
)

select 
category,
total_sales,
sum(total_sales) over() as overall_sales,
concat((round((cast(total_sales as float)/(sum(total_sales) over()))*100,2)),'%') as percentage_sales
from total_sales_by_category
order by total_sales desc

--Data Segmentation
--segment products into cost ranges and count number of products in each category
use Data_Analsyis_project
select * from dim_products

with product_ranges as(
select 
product_key,
product_name,
cost,
case when cost<=100 then '0-100'
     WHEN cost between 100 and 500 then '100-500'
	 when cost between 500 and 1000 then '500-1000'
	 else 'More than 1000'
end as category
from dim_products)

select 
category,
count(product_key) as Total_number_of_products
from product_ranges
Group by category



--Group Customers into 3 segments
--1->Customers with atleast 12 months of history and spend more than 5000 as 'VIP'
--2> atleast 12 months and less than 5000 as 'REGULAR'
--3-> Less than 12 months history as 'NEW'
with SPENDINGS_LIFESPAN AS(
select 
c.customer_key,
sum(f.sales_amount) as total_spendings,
datediff(month,min(order_date),max(order_date)) as Lifespan
from fact_sales as f  left join  dim_customers as c
on f.customer_key=c.customer_key
group by c.customer_key)


SELECT 
Customer,
count(customer_key) as TOTAL_CUSTOMERS
FROM(
SELECT
customer_key,total_spendings,
CASE WHEN Lifespan>12 and total_spendings >5000 then 'VIP'
      WHEN Lifespan>12 and total_spendings<=5000 then 'Regular'
	  ELSE 'New'
	  END AS Customer
FROM SPENDINGS_LIFESPAN)t
GROUP BY Customer
order by Customer


--DATA Segmentation

create view Data_segmentation_agg as
with BASE_QUERY AS(
select 
f.order_number,
f.product_key,
f.order_date,
f.sales_amount,
f.quantity,
c.customer_number,
c.customer_key,
concat(c.first_name,' ',c.last_name)as full_name,
DateDIFF(YEAR, c.birthdate,getdate()) as age
from fact_sales f left join dim_customers c
on f.customer_key=c.customer_key
where order_date is not null)

,customer_aggrigation as (
SELECT
customer_key,
full_name,
customer_number,age,
COUNT(distinct order_number) as total_order,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
count(distinct product_key) as total_products,
datediff(month ,min(order_date), max(order_date)) as lifespan
FROM BASE_QUERY
group by customer_key,
full_name,customer_number,age)

select 
customer_key,
full_name,
customer_number,
age,
case when age <20 then 'less than 20'
     when age between 20 and 29 then '20-29'
	 when age between 30 and 39 then '30-39'
	 when age between 40 and 49 then '40-49'
	 else 'old'
	 end as age_group,
total_order,
total_sales,
total_quantity,
total_products,
lifespan,
CASE WHEN Lifespan>12 and total_sales >5000 then 'VIP'
      WHEN Lifespan>12 and total_sales<=5000 then 'Regular'
	  ELSE 'New'
	  END AS Customer_segment,
case when total_order=0 then 0
     else total_sales/total_order
	 end as avg_sale_per_order,
case when lifespan=0 then total_sales
     else total_sales/lifespan
	 end as avg_sales_per_month
from customer_aggrigation

use Data_Analsyis_project