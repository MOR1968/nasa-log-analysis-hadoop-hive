USE logdb;

SELECT url, COUNT(*) AS nb_404
FROM nasa_logs
WHERE status = '404'
GROUP BY url
ORDER BY nb_404 DESC
LIMIT 10;
