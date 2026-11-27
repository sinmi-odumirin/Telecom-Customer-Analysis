-- Checking if the datasets were completely imported
select count(*)
from telecom_customer_churn1;

select * 
from telecom_customer_churn1;

-- Staging the original dataset 
create table telecom_customer_cleaned
select * 
from telecom_customer_churn1;

select * 
from telecom_customer_cleaned;

#Understanding my dataset
describe telecom_customer_cleaned;


-- checking for missing values in each row
USE telecom_churn;

SET SESSION group_concat_max_len = 100000;

SELECT GROUP_CONCAT(
    CONCAT(
        'SUM(`', COLUMN_NAME,
        '` IS NULL OR TRIM(`', COLUMN_NAME,
        '`) = '''') AS `', COLUMN_NAME, '`'
    )
    SEPARATOR ', '
)
INTO @checks
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
AND TABLE_NAME = 'telecom_customer_cleaned';

SET @sql = CONCAT(
    'SELECT COUNT(*) AS Total_Rows, ',
    @checks,
    ' FROM telecom_customer_cleaned'
);

PREPARE stmt FROM @sql;

EXECUTE stmt;

DEALLOCATE PREPARE stmt;


# Standardizing the data : Finding issues and fixing it

SET SESSION group_concat_max_len = 100000;

USE telecom_churn;

SET SESSION group_concat_max_len = 100000;

SELECT GROUP_CONCAT(
    CONCAT(
        '`', COLUMN_NAME, '` = TRIM(`', COLUMN_NAME, '`)'
    )
    SEPARATOR ', '
)
INTO @trim_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
AND TABLE_NAME = 'telecom_customer_cleaned'
AND DATA_TYPE IN (
    'char',
    'varchar',
    'tinytext',
    'text',
    'mediumtext',
    'longtext'
);

SET @sql = CONCAT(
    'UPDATE telecom_customer_cleaned SET ',
    @trim_columns
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;


select * 
from telecom_customer_cleaned;

-- Checking for errors in between columns
select distinct `Customer ID`
from telecom_customer_cleaned;

select `City`, `Gender` 
from telecom_customer_cleaned
where `City` like '% Park' 
order by 2;

# Exploring the datset

-- Number of customers grouped by Gender
select `Gender`, count(`Gender`)
from telecom_customer_cleaned
group by `Gender`
;
select max(`Number of Referrals`) max_referrals, min(`Number of Referrals`) min_referrals, max(`Tenure in Months`)max_Tenure_in_months, min(`Tenure in Months`) min_Tenure_in_months
from telecom_customer_cleaned;

-- Payment methods that were used by over 1000 customers

select `Payment Method`, count(`Customer ID`) as No_of_credit_card_payment_method
from telecom_customer_cleaned
group by `Payment Method`
having count(`Payment Method`) >1000;

--  Total number of customers(male and female) that use the different payment methods

select `Payment Method`, count(`Customer ID`) as No_of_credit_card_payment_method,
	                     sum(`Gender` = 'Male') as count_of_males,
						 sum(`Gender` = 'Female') as count_of_females
from telecom_customer_cleaned
group by `Payment Method`;


-- Number of customers(male and female) that use the credit card payment method

select `Payment Method`, count(`Customer ID`) as No_of_credit_card_payment_method,
	                     sum(`Gender` = 'Male') as Total_Males,
						 sum(`Gender` = 'Female') as Total_Females
from telecom_customer_cleaned
where `Payment Method` like 'Credit Card' 
group by `Payment Method`;

-- Number of customers that use internet service
select `Internet Service`, count(`Internet Service`) as customers_using_internet_service,
						   sum(`Gender` like 'Male') as Total_Males,
                           sum(`Gender` like 'Female') as Total_Females
from telecom_customer_cleaned 
group by `Internet Service`;
-- I used the like operator in this case to group all possible datsets that are similar to eiher male or female


# Analysis on Customer status

-- The count of customer status and percentage of each
select `Customer Status`, count(`Customer Status`)  as Total_Customers,
						  count(`Customer Status`) * 100/(select count(`Customer ID`)
														  from telecom_customer_cleaned) as Percentage
from telecom_customer_cleaned
group by `Customer Status`;

-- No of customers that were churned in relation to Internt service
select `Internet Service`, `Customer Status`, count(`Customer Status`) Total_Customers
from telecom_customer_cleaned
where `Customer Status` = 'Churned'
group by `Customer Status`, `Internet Service`
order by `Internet Service`;


-- No of customers that were churned in relation to Payment Method
select `Payment Method`, `Customer Status`, 
		count(`Customer Status`) Total_Churned_Customers,
        count(`Customer Status`) * 100/
									(select count(`Customer Status`)
                                    from telecom_customer_cleaned
                                    where `Customer Status` = 'Churned') as Churned_Percentage
from telecom_customer_cleaned
where `Customer Status` = 'Churned'
group by `Customer Status`, `Payment Method`
order by  `Payment Method`;

with cte2 as (
select `Payment Method`, `Customer Status`, 
		count(`Customer Status`) Total_Churned_Customers,
        count(`Customer Status`) * 100/
									(select count(`Customer Status`)
                                    from telecom_customer_cleaned
                                    where `Customer Status` = 'Churned') as Churned_Percentage
from telecom_customer_cleaned
where `Customer Status` = 'Churned'
group by `Customer Status`, `Payment Method`
order by  `Payment Method`
)
select sum(Churned_Percentage)
from cte2;






--

--  Analysing customer status patterns across different payment methods.
select  `Payment Method`, 
`Customer Status`,
 count(`Customer Status`) Total_Customers,
 count(`Customer Status`) *100/
						   (select count(`Customer Status`)
							from telecom_customer_cleaned
						    where `Customer Status` = 'Churned') as Percentage_churned
from telecom_customer_cleaned
group by `Customer Status`, `Payment Method`
order by  `Payment Method`;

-- Analysing customer churn and retention patterns across different payment methods.
with payment_analysis as (
	  select `Payment Method`,
			 `Customer Status`,
             count(`Customer Status`) as Total_Customers
	  from telecom_customer_cleaned
      where `Customer Status` in ('Churned', 'Stayed')
      group by `Payment Method`, `Customer Status`
)
select `Payment Method`, `Customer Status`,  Total_Customers * 100/
					sum(Total_Customers) over (
                    partition by `Customer Status`) as Percentage
from payment_analysis
group by `Payment Method`, `Customer Status`;

-- Sum of Total Revenue
select sum(`Total Revenue`)
from telecom_customer_cleaned;

-- Total and Average Revenue Generated by each Customer Status
select `Customer Status`,
round(sum(`Total Revenue`),0) as Total_Revenue,
round(avg(`Total Revenue`),2) as avg_revenue
from telecom_customer_cleaned
group by `Customer Status`;



-- Comparing the total and average tenure in months by customer status 
select sum(`Tenure in Months`) as `Total Tenure in Months`, avg(`Tenure in Months`) `Average Tenure in months`, `Customer Status`
from telecom_customer_cleaned
group by `Customer Status`;

-- 
select `Avg Monthly GB Download`,`Avg Monthly Long Distance Charges`
from telecom_customer_cleaned;

# Checking for null or empty values
SELECT GROUP_CONCAT(
    CONCAT(
        'SUM(`', COLUMN_NAME, '` IS NULL',
        CASE
            WHEN DATA_TYPE IN ('varchar', 'char', 'text',
                               'tinytext', 'mediumtext', 'longtext')
            THEN CONCAT(' OR TRIM(`', COLUMN_NAME, '`) = ''''')
            ELSE ''
        END,
        ') AS `', COLUMN_NAME, '`'
    )
    ORDER BY ORDINAL_POSITION
    SEPARATOR ', '
) INTO @sql
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
AND TABLE_NAME = 'telecom_customer_cleaned';

SET @sql = CONCAT(
    'SELECT ', @sql,
    ' FROM `telecom_customer_cleaned`'
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

 -- Checking out the ones with missing or null values 
Select distinct `Avg Monthly GB Download`, `Avg Monthly Long Distance Charges` 
from telecom_customer_cleaned
where `Avg Monthly GB Download` is null 
or `Avg Monthly GB Download` = ''
or `Avg Monthly Long Distance Charges`is null 
or `Avg Monthly Long Distance Charges` = '';

-- Changing all empty datasets to null in order to be able to change to numerical datasets
 update telecom_customer_cleaned
 set
	 `Avg Monthly GB Download` = nullif(trim(`Avg Monthly GB Download`),''),
    `Avg Monthly Long Distance Charges` = nullif(trim(`Avg Monthly Long Distance Charges`), '');
    
--   Changing Avg Monthly GB Download and Avg Monthly Long Distance Charges to integer and decimal respecitively
alter table telecom_customer_cleaned
modify `Avg Monthly GB Download` int null,
modify `Avg Monthly Long Distance Charges` decimal null;


describe telecom_customer_cleaned;


# Analysis involving zip codes

-- Analysing the relationship between customer location (ZIP Code)
-- and customer churn status to identify geographical churn patterns.

select `Zip Code`, count(`Customer ID`) Total_Customers, `Customer Status`
from telecom_customer_cleaned
group by `Zip Code`, `Customer Status`
order by Total_Customers desc;

-- Getting the Percentage of Churned customers populated in each zip codes
select `Zip Code`, count(`Customer ID`) Total_Customers, `Customer Status`,
																			count(`Customer ID`) /((select count(`Customer Status`)
                                                                            from telecom_customer_cleaned
                                                                            where `Customer Status` = 'Churned')) * 100 as Percentage
																	
from telecom_customer_cleaned
where `Customer Status` = 'Churned'
group by `Zip Code`, `Customer Status`
order by Total_Customers desc;


select * 
from telecom_zipcode_population;
select count(`Zip Code`) as total_rows,
	   count(distinct `Zip Code`) as Unique_zip_codes
from telecom_zipcode_population;






































