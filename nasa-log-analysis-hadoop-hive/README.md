# NASA HTTP Access Log Analysis — Hadoop & Hive sur AWS EMR

Analyse des logs d'accès HTTP du Kennedy Space Center (NASA), juillet 1995, à l'aide d'un cluster **AWS EMR** (Hadoop + Hive) : parsing des logs bruts, modélisation en table Hive externe, et requêtes analytiques (trafic, erreurs, URLs les plus consultées).

## Contexte

Le dataset provient des traces HTTP historiques du serveur web du Kennedy Space Center (NASA), couvrant juillet-août 1995. Chaque ligne représente une requête HTTP au format **Common Log Format (CLF)** :

```
129.188.154.200 - - [01/Jul/1995:00:03:14 -0400] "GET /images/launchpalms-small.gif HTTP/1.0" 200 11473
```

Source du dataset : [NASA HTTP Access Logs — Kaggle](https://www.kaggle.com/datasets/adchatakora/nasa-http-access-logs/data)

## Architecture

```
NASA_access_log_Jul95 (fichier brut, disque local du noeud maitre EMR)
        │
        │  LOAD DATA LOCAL INPATH (Hive)
        ▼
Table Hive externe "nasa_logs"  (parsee via RegexSerDe)
        │
        │  requetes HiveQL (GROUP BY, agregations)
        ▼
Resultats analytiques (trafic par jour, top URLs, taux d'erreur...)
```

## Prérequis

- Un cluster **AWS EMR** avec Hadoop + Hive installés
- Connexion SSH au nœud maître du cluster
- Le fichier de logs `NASA_access_log_Jul95` présent sur le disque local du nœud maître

## Structure du projet

```
nasa-log-analysis-hadoop-hive/
├── README.md
├── log.sh                      # script principal : creation table + chargement + verification
└── hive/
    └── queries/
        ├── top_10_urls.hql
        ├── status_distribution.hql
        ├── top_404_errors.hql
        ├── traffic_by_day.hql
        ├── traffic_by_hour.hql
        ├── top_hosts.hql
        ├── bandwidth_by_day.hql
        └── error_rate_by_day.hql
```

## Mise en place

### 1. Se connecter au nœud maître EMR

```bash
ssh -i votre-cle.pem hadoop@<ip-noeud-maitre>
```

### 2. Vérifier la présence du fichier de log

```bash
ls -la /home/hadoop/ | grep NASA
```

### 3. Lancer le script de création et chargement

```bash
chmod +x log.sh
./log.sh
```

Ce script :
1. Charge le JAR `hive-contrib` (nécessaire pour `RegexSerDe`)
2. Crée la base `logdb` et la table externe `nasa_logs`
3. Charge les données du fichier local dans la table
4. Vérifie le chargement avec un `COUNT(*)`

### 4. Exécuter les requêtes d'analyse

```bash
hive -f hive/queries/top_10_urls.hql
```

## Détails techniques importants

### Le SerDe utilisé

```sql
ROW FORMAT SERDE 'org.apache.hadoop.hive.contrib.serde2.RegexSerDe'
WITH SERDEPROPERTIES (
    "input.regex" = '^(\\S+) \\S+ \\S+ \\[([^\\]]+)\\] "(\\S+) (\\S+) (\\S+)" (\\d{3}) (\\S+)$'
);
```

Ce SerDe (Serializer/Deserializer) parse chaque ligne de log brut selon une expression régulière, et l'associe aux colonnes de la table.

**Point d'attention** : `RegexSerDe` (version `hive.contrib`) n'accepte que des colonnes de type `STRING` — même les champs numériques (comme `status`) doivent être déclarés en `STRING`, puis convertis à la volée dans les requêtes avec `CAST(status AS INT)` si besoin.

### Le JAR `hive-contrib`

Sur certains clusters EMR, la classe `RegexSerDe` n'est pas chargée par défaut. Il faut la charger explicitement en début de session :

```sql
ADD JAR /usr/lib/hive/contrib/hive-contrib-3.1.3-amzn-22.jar;
```

(Le numéro de version peut varier selon la version d'EMR — vérifiez avec `find / -name "hive-contrib*.jar" 2>/dev/null`.)

## Schéma de la table

| Colonne | Type | Description |
|---|---|---|
| `host` | STRING | Adresse IP ou nom d'hôte du client |
| `request_time` | STRING | Horodatage de la requête |
| `method` | STRING | Méthode HTTP (GET, POST...) |
| `url` | STRING | Chemin de la ressource demandée |
| `protocol` | STRING | Version du protocole HTTP |
| `status` | STRING | Code de statut HTTP (200, 404, 500...) |
| `bytes` | STRING | Taille de la réponse en octets |

## Exemples de requêtes analytiques

**Top 10 des URLs les plus demandées**
```sql
SELECT url, COUNT(*) AS nb_requests
FROM nasa_logs
GROUP BY url
ORDER BY nb_requests DESC
LIMIT 10;
```

**Taux d'erreur par jour**
```sql
SELECT
    SUBSTR(request_time, 1, 11) AS day,
    COUNT(*) AS total_requests,
    SUM(CASE WHEN CAST(status AS INT) >= 400 THEN 1 ELSE 0 END) AS nb_errors,
    ROUND(SUM(CASE WHEN CAST(status AS INT) >= 400 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS taux_erreur_pct
FROM nasa_logs
GROUP BY SUBSTR(request_time, 1, 11)
ORDER BY day;
```

L'ensemble des requêtes est disponible dans `hive/queries/`.

## Approche alternative : MapReduce natif

Avant d'adopter HiveQL, ce projet a d'abord été prototypé avec des scripts **Hadoop Streaming** (`mapper.py` / `reducer.py` en Python), pour comprendre le mécanisme sous-jacent de MapReduce (regroupement clé/valeur, tri, agrégation par reducer). HiveQL a ensuite été privilégié pour sa simplicité et sa lisibilité sur ce type d'agrégations.

## Compétences démontrées

- Ingénierie de données sur cluster distribué (AWS EMR)
- Parsing de logs semi-structurés via expressions régulières (SerDe)
- Modélisation de tables externes Hive
- Écriture de requêtes analytiques HiveQL (agrégations, fenêtrage, conversions de type)
- Diagnostic et résolution d'erreurs systèmes (SerDe, JAR manquants, chemins HDFS vs local)
- Compréhension du modèle MapReduce sous-jacent (clé/valeur, shuffle, reduce)

## Auteur

Projet réalisé dans le cadre d'un apprentissage pratique du Big Data / Data Engineering.
