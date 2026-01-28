# 📊 SQL Data Analysis Project – Sales & Customer Analytics

## 📌 Project Overview
This project demonstrates a **real-world data analysis workflow using SQL**, focusing on **sales performance, product analysis, customer segmentation, and business insights**.  
The goal of this project is to simulate how data analysts work with transactional data to support **business decision-making**.

The analysis is performed using a structured **star-schema dataset** consisting of fact and dimension tables.

---

## 🗂️ Dataset Description
The project uses the following tables:

- **fact_sales** – Transaction-level sales data  
- **dim_products** – Product details (category, cost, name)  
- **dim_customers** – Customer demographic information  

---

## 🛠️ Tools & Technologies
- **SQL Server**
- **Window Functions**
- **CTEs (Common Table Expressions)**
- **Views**
- **Date Functions**

---

## 📈 Business Problems Solved

### 1️⃣ Monthly Sales Performance Analysis
**Objective:**  
Analyze monthly sales trends and customer activity.

**Metrics Calculated:**
- Total Sales
- Total Quantity Sold
- Unique Customers

```sql
SELECT
    DATETRUNC(MONTH, order_date) AS order_month,
    SUM(sales_amount) AS total_sales,
    SUM(quantity) AS total_quantity,
    COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH, order_date)
ORDER BY order_month;
```
### 2️⃣ Cumulative Sales & Moving Average Analysis

**Objective:**  
Analyze long-term sales growth by calculating cumulative (running) sales and moving averages at a monthly level.  
This helps in identifying overall growth trends and smoothing short-term fluctuations.

**Metrics Calculated:**
- Monthly Sales
- Running Total Sales
- Running Average Price

```sql
SELECT
    order_date,
    sales,
    avg_price,
    SUM(sales) OVER (ORDER BY order_date) AS running_total_sales,
    AVG(avg_price) OVER (ORDER BY order_date) AS running_avg_price
FROM (
    SELECT 
        DATETRUNC(MONTH, order_date) AS order_date,
        SUM(sales_amount) AS sales,
        AVG(price) AS avg_price
    FROM fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY DATETRUNC(MONTH, order_date)
) t;
```
```sql
3️⃣ Product Performance Analysis (Yearly Comparison)

Objective:
Evaluate yearly product performance by comparing each product’s sales against its historical average and previous-year performance.

Metrics Calculated:

Yearly Product Sales

Average Sales per Product

Year-over-Year Sales Change

Performance Classification

WITH Yearly_product_sales AS (
    SELECT 
        YEAR(f.order_date) AS order_year,
        p.product_name,
        SUM(f.sales_amount) AS total_sales
    FROM fact_sales AS f
    LEFT JOIN dim_products AS p
        ON f.product_key = p.product_key
    WHERE f.order_date IS NOT NULL
    GROUP BY YEAR(f.order_date), p.product_name
)
SELECT
    order_year,
    product_name,
    total_sales,
    AVG(total_sales) OVER (PARTITION BY product_name) AS avg_sales,
    total_sales - AVG(total_sales) OVER (PARTITION BY product_name) AS diff,
    CASE 
        WHEN total_sales > AVG(total_sales) OVER (PARTITION BY product_name) THEN 'Above Avg'
        WHEN total_sales < AVG(total_sales) OVER (PARTITION BY product_name) THEN 'Below Avg'
        ELSE 'Avg'
    END AS avg_change,
    LAG(total_sales) OVER (PARTITION BY product_name ORDER BY order_year) AS previous_year_sales
FROM Yearly_product_sales
ORDER BY product_name, order_year;

```
```sql

4️⃣ Category Contribution (Part-to-Whole Analysis)

Objective:
Identify which product categories contribute the most to overall sales.

Metrics Calculated:

Category-wise Sales

Overall Sales

Percentage Contribution

WITH total_sales_by_category AS (
    SELECT
        p.category,
        SUM(f.sales_amount) AS total_sales
    FROM fact_sales f
    LEFT JOIN dim_products p
        ON f.product_key = p.product_key
    GROUP BY p.category
)
SELECT 
    category,
    total_sales,
    SUM(total_sales) OVER () AS overall_sales,
    ROUND((total_sales * 100.0) / SUM(total_sales) OVER (), 2) AS percentage_sales
FROM total_sales_by_category
ORDER BY total_sales DESC;
```
```sql
5️⃣ Product Cost Segmentation

Objective:
Segment products into cost ranges to understand pricing distribution.

Segments Defined:

0–100

100–500

500–1000

More than 1000

WITH product_ranges AS (
    SELECT 
        product_key,
        product_name,
        cost,
        CASE 
            WHEN cost <= 100 THEN '0-100'
            WHEN cost BETWEEN 100 AND 500 THEN '100-500'
            WHEN cost BETWEEN 500 AND 1000 THEN '500-1000'
            ELSE 'More than 1000'
        END AS category
    FROM dim_products
)
SELECT 
    category,
    COUNT(product_key) AS total_products
FROM product_ranges
GROUP BY category;

```
```sql

6️⃣ Customer Segmentation Based on Spend & Lifespan

Objective:
Classify customers based on spending behavior and relationship duration.

Customer Segments:

VIP – Long-term, high-spending customers

Regular – Long-term, moderate-spending customers

New – Recently acquired customers

WITH spendings_lifespan AS (
    SELECT 
        c.customer_key,
        SUM(f.sales_amount) AS total_spendings,
        DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan
    FROM fact_sales f
    LEFT JOIN dim_customers c
        ON f.customer_key = c.customer_key
    GROUP BY c.customer_key
)
SELECT
    CASE 
        WHEN lifespan > 12 AND total_spendings > 5000 THEN 'VIP'
        WHEN lifespan > 12 AND total_spendings <= 5000 THEN 'Regular'
        ELSE 'New'
    END AS customer_segment,
    COUNT(customer_key) AS total_customers
FROM spendings_lifespan
GROUP BY
    CASE 
        WHEN lifespan > 12 AND total_spendings > 5000 THEN 'VIP'
        WHEN lifespan > 12 AND total_spendings <= 5000 THEN 'Regular'
        ELSE 'New'
    END;
```
```sql
7️⃣ Advanced Customer Analytics View

Objective:
Create an aggregated customer-level view to support analytics, KPI reporting, and dashboards.

Metrics Included:

Total Orders

Total Sales

Average Sale per Order

Average Monthly Sales

Customer Age Group

Customer Segment

CREATE VIEW Data_segmentation_agg AS
WITH base_query AS (
    SELECT 
        f.order_number,
        f.product_key,
        f.order_date,
        f.sales_amount,
        f.quantity,
        c.customer_number,
        c.customer_key,
        CONCAT(c.first_name, ' ', c.last_name) AS full_name,
        DATEDIFF(YEAR, c.birthdate, GETDATE()) AS age
    FROM fact_sales f
    LEFT JOIN dim_customers c
        ON f.customer_key = c.customer_key
    WHERE f.order_date IS NOT NULL
),
customer_aggregation AS (
    SELECT
        customer_key,
        full_name,
        customer_number,
        age,
        COUNT(DISTINCT order_number) AS total_orders,
        SUM(sales_amount) AS total_sales,
        SUM(quantity) AS total_quantity,
        COUNT(DISTINCT product_key) AS total_products,
        DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan
    FROM base_query
    GROUP BY customer_key, full_name, customer_number, age
)
SELECT
    *,
    CASE 
        WHEN lifespan > 12 AND total_sales > 5000 THEN 'VIP'
        WHEN lifespan > 12 AND total_sales <= 5000 THEN 'Regular'
        ELSE 'New'
    END AS customer_segment,
    CASE 
        WHEN total_orders = 0 THEN 0
        ELSE total_sales / total_orders
    END AS avg_sale_per_order,
    CASE 
        WHEN lifespan = 0 THEN total_sales
        ELSE total_sales / lifespan
    END AS avg_sales_per_month
FROM customer_aggregation;
```
📌 Key Learnings

Real-world SQL analytics using business-focused problems

Strong use of window functions and CTEs

Data segmentation and KPI generation

Query optimization and analytical thinking

🚀 Future Enhancements

Power BI dashboard integration

Python-based exploratory analysis

Automation using stored procedures
