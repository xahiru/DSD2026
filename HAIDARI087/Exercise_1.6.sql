DROP TABLE IF EXISTS Product;

CREATE TABLE Product (
    ProductID   INTEGER PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    Price       DECIMAL(10,2) DEFAULT 0.00,
    Stock       INTEGER DEFAULT 0,
    Category    VARCHAR(50) DEFAULT 'General',
    CreatedDate DATE DEFAULT CURRENT_DATE
);

INSERT INTO Product (ProductID, ProductName, Price, Stock, Category)
VALUES (1, 'Laptop', 1200.00, 15, 'Electronics');

INSERT INTO Product (ProductID, ProductName)
VALUES (2, 'Notebook');

INSERT INTO Product (ProductID, ProductName, Price)
VALUES (3, 'Pen', 1.50);

SELECT * FROM Product;
