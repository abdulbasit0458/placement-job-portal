SELECT
    c.name AS company_name,
    COUNT(DISTINCT o.id) AS active_jobs,
    COUNT(DISTINCT a.id) AS total_applications,
    COUNT(DISTINCT CASE WHEN a.status = 'hired' THEN a.id END) AS hired_count
FROM companies AS c
LEFT JOIN opportunities AS o
    ON o.company_id = c.id
    AND o.status = 'active'
LEFT JOIN applications AS a
    ON a.opportunity_id = o.id
WHERE c.is_verified = 1
GROUP BY c.id, c.name
ORDER BY total_applications DESC, company_name ASC;