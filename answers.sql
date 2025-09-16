-- Original table structure (violates 1NF)
CREATE TABLE ProductDetail (
    OrderID INT,
    CustomerName VARCHAR(50),
    Products VARCHAR(255)
);

-- Insert sample data
INSERT INTO ProductDetail VALUES
(101, 'John Doe', 'Laptop, Mouse'),
(102, 'Jane Smith', 'Tablet, Keyboard, Mouse'),
(103, 'Emily Clark', 'Phone');

-- Solution: Transform to 1NF by splitting multi-valued Products column
SELECT 
    OrderID,
    CustomerName,
    TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(Products, ',', numbers.n), ',', -1)) AS Product
FROM ProductDetail
CROSS JOIN (
    SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
) numbers
WHERE numbers.n <= 1 + (LENGTH(Products) - LENGTH(REPLACE(Products, ',', '')))
ORDER BY OrderID, Product;

-- Alternative solution using a recursive CTE (for MySQL 8.0+ or PostgreSQL)
WITH RECURSIVE split_products AS (
    SELECT 
        OrderID,
        CustomerName,
        Products,
        TRIM(SUBSTRING_INDEX(Products, ',', 1)) AS Product,
        TRIM(SUBSTRING(Products, LENGTH(SUBSTRING_INDEX(Products, ',', 1)) + 2)) AS remaining_products,
        1 AS product_number
    FROM ProductDetail
    
    UNION ALL
    
    SELECT 
        OrderID,
        CustomerName,
        Products,
        CASE 
            WHEN LOCATE(',', remaining_products) > 0 
            THEN TRIM(SUBSTRING_INDEX(remaining_products, ',', 1))
            ELSE TRIM(remaining_products)
        END AS Product,
        CASE 
            WHEN LOCATE(',', remaining_products) > 0 
            THEN TRIM(SUBSTRING(remaining_products, LENGTH(SUBSTRING_INDEX(remaining_products, ',', 1)) + 2))
            ELSE ''
        END AS remaining_products,
        product_number + 1
    FROM split_products
    WHERE remaining_products != ''
)
SELECT 
    OrderID,
    CustomerName,
    Product
FROM split_products
WHERE Product != ''
ORDER BY OrderID, product_number;

-- Create a new 1NF table structure
CREATE TABLE ProductDetail_1NF (
    OrderID INT,
    CustomerName VARCHAR(50),
    Product VARCHAR(50)
);

-- Insert the normalized data
INSERT INTO ProductDetail_1NF (OrderID, CustomerName, Product)
SELECT 
    OrderID,
    CustomerName,
    TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(Products, ',', numbers.n), ',', -1)) AS Product
FROM ProductDetail
CROSS JOIN (
    SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
) numbers
WHERE numbers.n <= 1 + (LENGTH(Products) - LENGTH(REPLACE(Products, ',', '')))
ORDER BY OrderID, Product;

-- Verify the 1NF table
SELECT * FROM ProductDetail_1NF ORDER BY OrderID, Product;

-- Original table structure (violates 2NF due to partial dependency)
CREATE TABLE OrderDetails (
    OrderID INT,
    CustomerName VARCHAR(50),
    Product VARCHAR(50),
    Quantity INT,
    PRIMARY KEY (OrderID, Product)
);

-- Insert sample data
INSERT INTO OrderDetails VALUES
(101, 'John Doe', 'Laptop', 2),
(101, 'John Doe', 'Mouse', 1),
(102, 'Jane Smith', 'Tablet', 3),
(102, 'Jane Smith', 'Keyboard', 1),
(102, 'Jane Smith', 'Mouse', 2),
(103, 'Emily Clark', 'Phone', 1);

-- Solution: Transform to 2NF by removing partial dependencies
-- Step 1: Create Orders table (removes CustomerName dependency on OrderID)
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY,
    CustomerName VARCHAR(50)
);

-- Step 2: Create OrderProducts table (maintains relationship between OrderID and Product)
CREATE TABLE OrderProducts (
    OrderID INT,
    Product VARCHAR(50),
    Quantity INT,
    PRIMARY KEY (OrderID, Product),
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID)
);

-- Step 3: Insert data into normalized tables
-- First insert into Orders table (distinct OrderID-CustomerName pairs)
INSERT INTO Orders (OrderID, CustomerName)
SELECT DISTINCT OrderID, CustomerName
FROM OrderDetails;

-- Then insert into OrderProducts table
INSERT INTO OrderProducts (OrderID, Product, Quantity)
SELECT OrderID, Product, Quantity
FROM OrderDetails;

-- Verify the 2NF structure
SELECT 'Orders Table:' AS Table_Name;
SELECT * FROM Orders ORDER BY OrderID;

SELECT 'OrderProducts Table:' AS Table_Name;
SELECT * FROM OrderProducts ORDER BY OrderID, Product;

-- Alternative: Single query showing the normalized structure
SELECT 
    o.OrderID,
    o.CustomerName,
    op.Product,
    op.Quantity
FROM Orders o
JOIN OrderProducts op ON o.OrderID = op.OrderID
ORDER BY o.OrderID, op.Product;

