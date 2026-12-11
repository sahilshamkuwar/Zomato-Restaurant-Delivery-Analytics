CREATE DATABASE zomato_analytics;
USE zomato_analytics;

-- Querry to count total orders per food category
select `Food Category`,count(*) as Total_Orders from
 zomato_analytics.zomato_data_set group by `Food Category`;
 
 
 -- Querry to find top 3 food category
 select `Food Category`,count(*) as Total_Orders from
 zomato_analytics.zomato_data_set group by `Food Category` order by Total_Orders desc limit 3;
 
 
 -- Querry to find orders by Payment Mode
 select `Payment Mode`, count(*) as Total_Orders from order_data group by `Payment Mode`;
 


-- Which cities and food categories generate the highest total net revenue and average bill size from delivered orders?
SELECT 
    z.`City`,
    z.`Food Category`,
    COUNT(o.`Order ID`) AS Total_Delivered_Orders,
    SUM(o.`Final Bill Amount (INR)`) AS Total_Revenue_INR,
    ROUND(AVG(o.`Final Bill Amount (INR)`), 2) AS Avg_Bill_INR
FROM zomato_data_set z
JOIN order_data o 
    ON z.`Restaurant ID` = o.`Restaurant ID`
WHERE o.`Order Status` = 'Delivered'
GROUP BY z.`City`, z.`Food Category`
ORDER BY Total_Revenue_INR DESC;

-- How does order volume and total revenue vary by Payment Mode, and what is the average discount granted per payment method?
SELECT 
    `Payment Mode`,
    COUNT(`Order ID`) AS Total_Orders,
    SUM(`Final Bill Amount (INR)`) AS Gross_Revenue_INR,
    ROUND(AVG(`Discount (INR)`), 2) AS Avg_Discount_INR
FROM order_data
GROUP BY `Payment Mode`
ORDER BY Total_Orders DESC;

-- Which vehicle types have the highest on-time delivery rate, lowest average pickup wait time, and most efficient payout per kilometer?
SELECT 
    `Vehicle Type`,
    COUNT(`Trip ID`) AS Total_Trips,
    ROUND(SUM(CASE WHEN `On-Time Status` = 'On-Time' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS On_Time_Percentage,
    ROUND(AVG(`Pickup Wait Time (mins)`), 2) AS Avg_Pickup_Wait_Mins,
    ROUND(AVG(`Transit Time (mins)`), 2) AS Avg_Transit_Mins,
    ROUND(SUM(`Rider Payout (INR)`) / NULLIF(SUM(`Delivery Distance (km)`), 0), 2) AS Payout_Per_Km_INR
FROM rider_section
GROUP BY `Vehicle Type`
ORDER BY On_Time_Percentage DESC;

-- Does delayed delivery directly impact customer delivery ratings and order cancellation rates?
SELECT 
    r.`On-Time Status`,
    COUNT(o.`Order ID`) AS Total_Orders,
    ROUND(AVG(o.`Delivery Rating`), 2) AS Avg_Delivery_Rating,
    ROUND(AVG(o.`Delivery Time Taken (mins)`), 2) AS Avg_Total_Delivery_Mins,
    SUM(CASE WHEN o.`Order Status` = 'Cancelled' THEN 1 ELSE 0 END) AS Cancelled_Orders
FROM order_data o
JOIN rider_section r 
    ON o.`Order ID` = r.`Order ID`
GROUP BY r.`On-Time Status`;

-- Which restaurants suffer from high kitchen pickup wait times and receive negative customer reviews related to delivery speed or food quality?
SELECT 
    z.`Restaurant ID`,
    z.`Restaurant Name`,
    z.`City`,
    ROUND(AVG(r.`Pickup Wait Time (mins)`), 2) AS Avg_Kitchen_Wait_Mins,
    COUNT(cr.`Review ID`) AS Negative_Review_Count
FROM zomato_data_set z
JOIN order_data o 
    ON z.`Restaurant ID` = o.`Restaurant ID`
JOIN rider_section r 
    ON o.`Order ID` = r.`Order ID`
JOIN customer_reviews cr 
    ON o.`Order ID` = cr.`Order ID`
WHERE cr.`Sentiment` = 'Negative'
GROUP BY z.`Restaurant ID`, z.`Restaurant Name`, z.`City`
HAVING Avg_Kitchen_Wait_Mins > 10
ORDER BY Negative_Review_Count DESC, Avg_Kitchen_Wait_Mins DESC;

-- What are the primary complaint aspects driving negative sentiment across dishes, and how often do merchants reply to them?
SELECT 
    `Primary Aspect`,
    COUNT(`Review ID`) AS Total_Negative_Reviews,
    ROUND(AVG(`Rating Given`), 2) AS Avg_Rating,
    SUM(CASE WHEN `Merchant Replied` = 'Yes' THEN 1 ELSE 0 END) AS Replies_Sent,
    ROUND(SUM(CASE WHEN `Merchant Replied` = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Reply_Rate_Pct
FROM customer_reviews
WHERE `Sentiment` = 'Negative'
GROUP BY `Primary Aspect`
ORDER BY Total_Negative_Reviews DESC;

-- Which promotional campaign types generate the highest return on promo spend (order revenue vs. total promo burn)?
SELECT 
    p.`Campaign Type`,
    COUNT(DISTINCT p.`Campaign ID`) AS Campaign_Count,
    SUM(p.`Total Times Claimed`) AS Total_Claims,
    SUM(p.`Total Promo Burn (INR)`) AS Total_Promo_Burn_INR,
    COALESCE(SUM(o.`Final Bill Amount (INR)`), 0) AS Associated_Restaurant_Revenue_INR,
    ROUND(COALESCE(SUM(o.`Final Bill Amount (INR)`), 0) / NULLIF(SUM(p.`Total Promo Burn (INR)`), 0), 2) AS Revenue_To_Burn_Ratio
FROM promotions_discounts p
LEFT JOIN order_data o 
    ON p.`Restaurant ID` = o.`Restaurant ID` 
    AND o.`Order Status` = 'Delivered'
GROUP BY p.`Campaign Type`
ORDER BY Revenue_To_Burn_Ratio DESC;

-- Are active promotions driving higher average order values than each restaurant's baseline average order value?
SELECT 
    z.`Restaurant ID`,
    z.`Restaurant Name`,
    p.`Promo Code`,
    p.`Campaign Type`,
    z.`Avg Order Value (INR)` AS Baseline_AOV_INR,
    ROUND(AVG(o.`Final Bill Amount (INR)`), 2) AS Actual_Order_AOV_INR,
    ROUND(AVG(o.`Final Bill Amount (INR)`) - z.`Avg Order Value (INR)`, 2) AS AOV_Lift_INR
FROM zomato_data_set z
JOIN promotions_discounts p 
    ON z.`Restaurant ID` = p.`Restaurant ID`
JOIN order_data o 
    ON z.`Restaurant ID` = o.`Restaurant ID`
WHERE p.`Campaign Status` = 'Active'
  AND o.`Order Status` = 'Delivered'
GROUP BY z.`Restaurant ID`, z.`Restaurant Name`, p.`Promo Code`, p.`Campaign Type`, z.`Avg Order Value (INR)`
ORDER BY AOV_Lift_INR DESC;

-- Which top-rated restaurants (Rating >= 4.3) still have "Online Order" disabled, representing high-value onboarding opportunities?
SELECT 
    z.`Restaurant ID`,
    z.`Restaurant Name`,
    z.`City`,
    z.`Locality`,
    z.`Food Category`,
    z.`Rating`,
    z.`Votes`,
    z.`Avg Order Value (INR)`
FROM zomato_data_set z
WHERE z.`Online Order` = 'No'
  AND z.`Rating` >= 4.3
ORDER BY z.`Votes` DESC, z.`Rating` DESC;

-- End-to-end restaurant performance scorecard: combining order volume, net revenue, rider on-time rate, review sentiment, and active promo burn.
SELECT 
    z.`Restaurant ID`,
    z.`Restaurant Name`,
    z.`City`,
    COUNT(DISTINCT o.`Order ID`) AS Total_Orders,
    ROUND(SUM(o.`Final Bill Amount (INR)`), 2) AS Net_Revenue_INR,
    ROUND(AVG(r.`Delivery Distance (km)`), 2) AS Avg_Delivery_Distance_Km,
    ROUND(AVG(cr.`Rating Given`), 2) AS Avg_Review_Score,
    COALESCE(MAX(p.`Total Promo Burn (INR)`), 0) AS Max_Campaign_Burn_INR
FROM zomato_data_set z
LEFT JOIN order_data o 
    ON z.`Restaurant ID` = o.`Restaurant ID`
LEFT JOIN rider_section r 
    ON o.`Order ID` = r.`Order ID`
LEFT JOIN customer_reviews cr 
    ON o.`Order ID` = cr.`Order ID`
LEFT JOIN promotion_discount p 
    ON z.`Restaurant ID` = p.`Restaurant ID`
GROUP BY z.`Restaurant ID`, z.`Restaurant Name`, z.`City`
ORDER BY Net_Revenue_INR DESC
LIMIT 20;
 
 
 