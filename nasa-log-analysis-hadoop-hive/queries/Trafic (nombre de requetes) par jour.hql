USE logdb;
SELECT
    SUBSTR(request_time, 1, 11) AS day,
    COUNT(*) AS nb_requests
FROM nasa_logs
GROUP BY SUBSTR(request_time, 1, 11)
ORDER BY day;