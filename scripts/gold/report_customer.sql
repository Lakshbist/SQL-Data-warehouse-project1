/* 
 =====================================================================================================
 Customer report 
 =====================================================================================================
 Pupose - 
         - This report consolidates key customer metrics and behaviour.

 Highlights :
         1. Gathers essential fields such as names, ages, and transaction details.
         2. Segments customers into categories (VIP, Regular, New) and age groups.
         3. Aggregates customer-level metrics:
            - total orders
            - total sales
            - total quantity purchased
            - lifespan (in months)
         4. Calculates valuable KPIs:
            - recency (months since last order)
            - average order value
            - average monthly spend
 =====================================================================================================
*/

create view gold.report_customer as 

with Base_Query as 
/* ---------------------------------------------------------------------------------------------------
   1. Base query - Retrives core columns from tables.
   ---------------------------------------------------------------------------------------------------
*/
(
    select 
            f.order_number,
            f.product_key,
            f.order_date,
            f.sales_amount,
            f.quantity,
            c.customer_key,
            c.customer_number,
            concat(c.first_name,' ',c.last_name) as customer_name,
            datediff(year,c.birthdate, getdate()) as age
    from    gold.fact_sales as f
    left join gold.dim_customers as c
    on        f.customer_key = c.customer_key 
    where     f.order_date is not null
),

customer_aggregation as 
/* ---------------------------------------------------------------------------------------------------
   2. Customer aggregations - Summarizes key metrics at the customer level.
   ---------------------------------------------------------------------------------------------------
*/
(
   select 
            customer_key,
            customer_number,
            customer_name,
            age,
            count(distinct order_number) as total_orders,
            sum(sales_amount) as total_sales,
            sum(quantity) as total_quantity_purchase,
            count(distinct product_key) as total_products,
            max(order_date) as last_order,
            datediff(month,min(order_date),max(order_date)) as lifespan
    from    Base_Query
    group by customer_key,
             customer_number,
             customer_name,
             age
) 
select 
        customer_key,
        customer_number,
        customer_name,
        age,
        case 
             when age < 20 then 'Under 20'
             when age between 20 and 29 then '20-29'
             when age between 30 and 39 then '30-39'
             when age between 40 and 49 then '40-49'
             when age between 50 and 59 then '50-59'
             else '60 and above'
        end as age_groups,
        case 
		        when lifespan >= 12 and total_sales> 5000 then 'VIP'
			      when lifespan >= 12 and total_sales <= 5000 then 'Regular'
			      else 'New'
	    end as customer_segment,
        datediff(month,last_order,getdate()) as recency,
        total_orders,
        total_sales,
        total_quantity_purchase,
        total_products,
        last_order,
        lifespan,
-- Compute average order value (AVO)
        case 
             When total_orders = 0 then 0
             else total_sales / total_orders 
        end as avg_order_value,
-- Compute average monthly spend (AMS)
        case 
             when lifespan = 0 then total_sales
             else total_sales / lifespan
        end as Avg_monthly_spend
from customer_aggregation;


-- To execute the above view use the below query
select * from gold.report_customer;
