-- Each row names a violated contract. Successful validation returns zero rows.
SELECT 'mart grain is unique' AS check_name
FROM weekly_attention_mart
GROUP BY product_id, week_start, gender, channel
HAVING COUNT(*) > 1

UNION ALL

SELECT 'eligible outcomes are retained exactly once'
WHERE (SELECT COUNT(*) FROM weekly_attention_mart) <> (
    SELECT COUNT(*)
    FROM attention_observations AS o
    JOIN outcome_quality AS q
        ON q.product_id = o.product_id AND q.channel = o.channel AND q.passes_audit = 1
)

UNION ALL

SELECT 'ad matching respects product brand'
FROM matched_product_ads AS m
JOIN ads AS a ON a.ad_id = m.ad_id
JOIN products AS p ON p.product_id = m.product_id
WHERE a.brand <> p.brand

UNION ALL

SELECT 'ad frame weights sum to zero or one'
FROM ads
WHERE ABS(functionality + beauty + convenience + masculinity) > 0.000001
  AND ABS(functionality + beauty + convenience + masculinity - 1.0) > 0.000001;
