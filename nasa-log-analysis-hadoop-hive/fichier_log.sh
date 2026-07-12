#!/bin/bash
set -e

beeline -u jdbc:hive2://localhost:10000 -n hadoop -p hadoop <<'EOF'
CREATE DATABASE IF NOT EXISTS logdb;
USE logdb;

DROP TABLE IF EXISTS nasa_logs;

CREATE EXTERNAL TABLE IF NOT EXISTS nasa_logs (
    host STRING,
    request_time STRING,
    method STRING,
    url STRING,
    protocol STRING,
    status STRING,
    bytes STRING
)
ROW FORMAT SERDE 'org.apache.hadoop.hive.serde2.RegexSerDe'
WITH SERDEPROPERTIES (
    "input.regex" = '^(\\S+) \\S+ \\S+ \\[([^\\]]+)\\] "(\\S+) (\\S+) (\\S+)" (\\d{3}) (\\S+)$'
);

LOAD DATA LOCAL INPATH '/home/hadoop/NASA_access_log_Jul95' OVERWRITE INTO TABLE nasa_logs;

SELECT COUNT(*) AS total_requests FROM nasa_logs;

-- 1. Top 10 des URLs les plus demandees
SELECT url, COUNT(*) AS nb_requests
FROM nasa_logs
GROUP BY url
ORDER BY nb_requests DESC
LIMIT 10;

-- 2. Repartition des codes de statut HTTP
SELECT status, COUNT(*) AS nb_requests
FROM nasa_logs
GROUP BY status
ORDER BY nb_requests DESC;

-- 3. Top 10 des pages en erreur 404
SELECT url, COUNT(*) AS nb_404
FROM nasa_logs
WHERE status = '404'
GROUP BY url
ORDER BY nb_404 DESC
LIMIT 10;

-- 4. Trafic (nombre de requetes) par jour
SELECT
    SUBSTR(request_time, 1, 11) AS day,
    COUNT(*) AS nb_requests
FROM nasa_logs
GROUP BY SUBSTR(request_time, 1, 11)
ORDER BY day;
EOF