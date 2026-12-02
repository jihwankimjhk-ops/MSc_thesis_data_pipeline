-- An ad can match multiple products. Multiple aliases for one product count once.
CREATE VIEW matched_product_ads AS
SELECT DISTINCT p.product_id, a.ad_id, a.week_start
FROM ads AS a
JOIN products AS p ON a.brand = p.brand
JOIN product_aliases AS k ON k.product_id = p.product_id
WHERE instr(a.ad_text, k.alias) > 0;

CREATE VIEW product_week_exposure AS
SELECT
    m.product_id,
    m.week_start,
    COUNT(*) AS ad_count,
    SUM(a.functionality) AS functionality,
    SUM(a.beauty) AS beauty,
    SUM(a.convenience) AS convenience,
    SUM(a.masculinity) AS masculinity
FROM matched_product_ads AS m
JOIN ads AS a ON a.ad_id = m.ad_id
GROUP BY m.product_id, m.week_start;

-- Use the sample variance (squared SD) so the gate needs no SQLite extension.
CREATE VIEW outcome_quality AS
WITH genders(gender) AS (VALUES ('male'), ('female')),
channels(channel) AS (VALUES ('search'), ('shopping')),
gender_statistics AS (
    SELECT
        p.product_id,
        c.channel,
        g.gender,
        COUNT(o.attention_index) AS n_observed,
        (SUM(o.attention_index * o.attention_index)
            - SUM(o.attention_index) * AVG(o.attention_index))
            / NULLIF(COUNT(o.attention_index) - 1, 0) AS sample_variance,
        MAX(o.attention_index) AS max_index
    FROM products AS p
    CROSS JOIN channels AS c
    CROSS JOIN genders AS g
    LEFT JOIN attention_observations AS o
        ON o.product_id = p.product_id AND o.channel = c.channel AND o.gender = g.gender
    GROUP BY p.product_id, c.channel, g.gender
)
SELECT
    product_id,
    channel,
    MIN(n_observed) AS min_observed_weeks,
    MIN(CASE
        WHEN n_observed >= 100 AND sample_variance >= 1.0 AND max_index >= 5.0
        THEN 1 ELSE 0
    END) AS passes_audit
FROM gender_statistics
GROUP BY product_id, channel;

CREATE VIEW weekly_attention_mart AS
SELECT
    o.product_id,
    p.brand,
    p.product_name,
    o.week_start,
    o.gender,
    o.channel,
    o.attention_index,
    COALESCE(current_week.ad_count, 0) AS ad_count,
    COALESCE(previous_week.ad_count, 0) AS ad_count_lag_1w,
    COALESCE(previous_week.functionality, 0.0) AS functionality_lag_1w,
    COALESCE(previous_week.beauty, 0.0) AS beauty_lag_1w,
    COALESCE(previous_week.convenience, 0.0) AS convenience_lag_1w,
    COALESCE(previous_week.masculinity, 0.0) AS masculinity_lag_1w
FROM attention_observations AS o
JOIN products AS p ON p.product_id = o.product_id
JOIN outcome_quality AS q
    ON q.product_id = o.product_id AND q.channel = o.channel AND q.passes_audit = 1
LEFT JOIN product_week_exposure AS current_week
    ON current_week.product_id = o.product_id AND current_week.week_start = o.week_start
LEFT JOIN product_week_exposure AS previous_week
    ON previous_week.product_id = o.product_id
    AND previous_week.week_start = date(o.week_start, '-7 days');
