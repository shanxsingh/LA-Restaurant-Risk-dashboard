# Connected all files
install.packages(c("DBI", "RSQLite", "readr"), dependencies = TRUE)

library(DBI)
library(RSQLite)
library(readr)

getwd()
list.files()

con <- dbConnect(SQLite(), "la_restaurants.db")
dbGetQuery(con, "SELECT 'connected' AS status;")

#----------------------------------------------------------------------

inspections <- read_csv("restaurant_inspections.csv")
violations <- read_csv("restaurant_violations.csv")


dbWriteTable(con, "inspections_raw", inspections, overwrite = TRUE)
dbWriteTable(con, "violations_raw",  violations,  overwrite = TRUE)


dbGetQuery(con, "SELECT COUNT(DISTINCT serial_number) AS n_serials FROM inspections_raw;")
dbGetQuery(con, "SELECT COUNT(DISTINCT serial_number) AS n_serials FROM violations_raw;")



# Correlates the violation codes with its proper locations #
dbGetQuery(con, "
SELECT i.serial_number, i.facility_name, i.activity_date, v.violation_code
FROM inspections_raw i
JOIN violations_raw v
  ON i.serial_number = v.serial_number
LIMIT 10;
")


# Highest risk score descending #
risk_by_area <- dbGetQuery(con, "SELECT
  facility_zip AS zip_code,
  COUNT(*)     AS inspections,
  AVG(score)   AS avg_score
FROM inspections_raw
WHERE facility_zip IS NOT NULL
  AND score IS NOT NULL
GROUP BY facility_zip
HAVING COUNT(*) >= 10
ORDER BY avg_score DESC;
")


# Most common type of violation #
common_violations <- dbGetQuery(con, "SELECT violation_code, violation_description, COUNT(*) AS occurrences
FROM violations_raw
WHERE violation_code IS NOT NULL
GROUP BY violation_code, violation_description
ORDER BY occurrences DESC
LIMIT 15;
")


# Places that get the most inspections #
most_inspections <- dbGetQuery(con, "SELECT facility_name, facility_zip, COUNT(*) AS inspections
FROM inspections_raw
WHERE facility_name IS NOT NULL
GROUP BY facility_name, facility_zip
ORDER BY inspections DESC
LIMIT 20;
")


# Grade distribution by ZIP code # 
grade_dist <- dbGetQuery(con, "SELECT facility_zip AS zip_code, grade, COUNT(*) AS n
FROM inspections_raw
WHERE facility_zip IS NOT NULL AND grade IS NOT NULL
GROUP BY facility_zip, grade
ORDER BY zip_code, n DESC;
")


# Worst 1% inspections #
worst_inspections <- dbGetQuery(con, "SELECT facility_name, facility_zip, activity_date, score, grade
FROM inspections_raw
WHERE score IS NOT NULL
ORDER BY score ASC
LIMIT 100;
")



