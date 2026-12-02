PRAGMA foreign_keys = ON;

CREATE TABLE products (
    product_id TEXT PRIMARY KEY NOT NULL,
    brand TEXT NOT NULL,
    product_name TEXT NOT NULL
);

CREATE TABLE product_aliases (
    product_id TEXT NOT NULL REFERENCES products (product_id),
    alias TEXT NOT NULL CHECK (length(alias) > 0),
    PRIMARY KEY (product_id, alias)
);

CREATE TABLE ads (
    ad_id TEXT PRIMARY KEY NOT NULL,
    brand TEXT NOT NULL,
    week_start TEXT NOT NULL,
    ad_text TEXT NOT NULL,
    functionality REAL NOT NULL CHECK (functionality BETWEEN 0 AND 1),
    beauty REAL NOT NULL CHECK (beauty BETWEEN 0 AND 1),
    convenience REAL NOT NULL CHECK (convenience BETWEEN 0 AND 1),
    masculinity REAL NOT NULL CHECK (masculinity BETWEEN 0 AND 1)
);

CREATE TABLE attention_observations (
    product_id TEXT NOT NULL REFERENCES products (product_id),
    week_start TEXT NOT NULL,
    gender TEXT NOT NULL CHECK (gender IN ('male', 'female')),
    channel TEXT NOT NULL CHECK (channel IN ('search', 'shopping')),
    attention_index REAL CHECK (attention_index BETWEEN 0 AND 100),
    PRIMARY KEY (product_id, week_start, gender, channel)
);
