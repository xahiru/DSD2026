-- =====================================================================
-- Exercise 1.6: Insert with DEFAULT Values
-- 1. Create a Product table with default values
-- 2. Insert products with AND without the optional columns
-- =====================================================================
USE DreamHome;

CREATE TABLE Product (
    productID    INT           NOT NULL AUTO_INCREMENT,
    productName  VARCHAR(50)   NOT NULL,
    category     VARCHAR(30)   NOT NULL DEFAULT 'General',
    price        DECIMAL(8,2)  NOT NULL DEFAULT 0.00,
    stockQty     INT           NOT NULL DEFAULT 0,
    isAvailable  BOOLEAN       NOT NULL DEFAULT TRUE,
    createdAt    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Product PRIMARY KEY (productID)
);

-- a) All columns given (no defaults used except productID and createdAt)
INSERT INTO Product (productName, category, price, stockQty, isAvailable)
VALUES ('Office Desk', 'Furniture', 250.00, 10, TRUE);

-- b) Only the required column -> category, price, stockQty, isAvailable,
--    createdAt and productID all take their DEFAULT values
INSERT INTO Product (productName)
VALUES ('Desk Lamp');

-- c) Some columns given, the rest use defaults
INSERT INTO Product (productName, price)
VALUES ('Whiteboard', 75.50);

-- d) Using the DEFAULT keyword on purpose
INSERT INTO Product (productName, category, price, stockQty)
VALUES ('Filing Cabinet', DEFAULT, 120.00, DEFAULT);

SELECT * FROM Product;
