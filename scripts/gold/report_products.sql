/*
=====================================================================================================
 Product report 
=====================================================================================================
 Pupose - 
      - This report consolidates key product metrics and behaviours.

 Highlights:
      1. Gathers essential fields such as product name, category, subcategory, and cost.
      2. Segments products by revenue to identify High-performers, Mid_Range, or Low-Performers.
      3. Aggregates product-level metrics:
         - total orders
         - total sales
         - total quantity sold
         - total customers (unique)
         - life span (in months)
      4. Calculates valuable KPIs:
         - recency (months since last sale)
         - average order revenue (AOR)
         - average monthly revenue
=====================================================================================================
*/

create view gold.report_products as 
with base_query as 
/* ---------------------------------------------------------------------------------------------------
   1. Base query - Retrives core columns from tables.
   ---------------------------------------------------------------------------------------------------
*/
(
        select 
                p.product_key,
                f.customer_key,
                p.product_name,
                p.category,
                p.subcategory,
                p.cost,
                f.order_number,
                f.order_date,
                f.sales_amount,
                f.quantity
        from gold.fact_sales as f
        left join gold.dim_products as p
        on f.product_key = p.product_key
        where f.order_date is not null  -- Only consider valid sales date
),

product_aggregations as 
/* ---------------------------------------------------------------------------------------------------
   2. Product aggregations - Summarizes key metrics at the product level.
   ---------------------------------------------------------------------------------------------------
*/
(
        select 
                product_key,
                product_name,
                category,
                subcategory,
                cost,
                datediff(month,min(order_date),max(order_date)) as lifespan,
                max(order_date) as last_sale_date,
                count(distinct order_number) as total_orders,
                count(distinct customer_key) as total_customers,
                sum(sales_amount) as total_sales,
                sum(quantity) as quantity_sold,
                round(avg(cast(sales_amount as float)/nullif(quantity,0)),1) as avg_selling_price
        from base_query
        group by product_key,
                 product_name,
                 category,
                 subcategory,
                 cost
  )
select 
        Product_key,
        product_name,
        category,
        subcategory,
        cost,
        last_sale_date,
        datediff(month,last_sale_date,getdate()) as recency,
        case 
             when total_sales > 50000 then 'High performers'
             when total_sales >= 10000 then 'Mid Range'
             else 'Low performers'
        end as product_segment,
        lifespan,
        total_sales,
        total_orders,
        quantity_sold,
        total_customers,
        avg_selling_price,
-- Average Order Revenue (AOR) 
        case 
            when total_orders = 0 then 0 
            else total_sales / total_orders
        end as avg_order_revenue,

-- Average Monthly Revenue (AMR)
        case 
            when lifespan = 0 then total_sales
            else total_sales / lifespan
        end as avg_monthly_revenue
from product_aggregations;
