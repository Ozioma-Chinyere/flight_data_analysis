-- =======================================================================================
-- 1. TABLE CREATION, DATA UPLOAD, INDEX CREATION, NULL VALUE ASSESSMENT AND INTERPRETATION.
-- =======================================================================================
-- create table
DROP TABLE IF EXISTS flight_data;

CREATE TABLE IF NOT EXISTS flight_data (
    Year SMALLINT,
    Month SMALLINT,
    DayOfMonth SMALLINT,
    DayOfWeek SMALLINT,
	DepTime NUMERIC(5,1),
    CRSDepTime SMALLINT,
	ArrTime NUMERIC(5,1),
    CRSArrTime SMALLINT,    
    ActualElapsedTime NUMERIC(5,1),
    CRSElapsedTime NUMERIC(5,1),
    AirTime NUMERIC(5,1),
    ArrDelay NUMERIC(5,1),
    DepDelay NUMERIC(5,1),
	Origin CHAR(3),
    Dest CHAR(3),
    Distance NUMERIC(5,1),
    TaxiIn NUMERIC(5,1),
    TaxiOut NUMERIC(5,1),
	Cancelled NUMERIC(2,1),
	CancellationCode CHAR(1),
    Diverted NUMERIC(2,1),
    CarrierDelay NUMERIC(5,1),
	WeatherDelay NUMERIC(5,1),
    NASDelay NUMERIC(5,1),
    SecurityDelay NUMERIC(5,1),
    LateAircraftDelay NUMERIC(5,1)    
);

-- Load data into the table using the COPY command 
COPY flight_data
FROM 'C:\ProgramData\MySQL\MySQL Server 8.0\Uploads\input_files\combine_files.csv'
WITH (FORMAT csv, HEADER);

--preview the data 
SELECT *
FROM flight_data
LIMIT 10 OFFSET 100000;

-- count no of rows in the table
SELECT COUNT(*)
FROM flight_data;
-- 18,505,725 rows of data.

-- Create indexes for better querry performance
-- Create an Index on Origin airport
CREATE INDEX idx_origin ON flight_data(Origin);

-- Index on Destination airport
CREATE INDEX idx_dest ON flight_data(Dest);

-- Index on Year
CREATE INDEX idx_year ON flight_data(Year);

-- Index on Arrival Delay
CREATE INDEX idx_arrdelay ON flight_data(ArrDelay);

-- Index on Departure Delay
CREATE INDEX idx_depdelay ON flight_data(DepDelay);

-- check for null values in the table 
SELECT
  COUNT(*) FILTER (WHERE Year IS NULL) AS null_year,
  COUNT(*) FILTER (WHERE Month IS NULL) AS null_month,
  COUNT(*) FILTER (WHERE DayOfMonth IS NULL) AS null_day,
  COUNT(*) FILTER (WHERE DayOfWeek IS NULL) AS null_weekday,
  COUNT(*) FILTER (WHERE DepTime IS NULL) AS null_deptime,
  COUNT(*) FILTER (WHERE CRSDepTime IS NULL) AS null_crsdeptime,
  COUNT(*) FILTER (WHERE ArrTime IS NULL) AS null_arrtime,
  COUNT(*) FILTER (WHERE CRSArrTime IS NULL) AS null_crsarrtime,
  COUNT(*) FILTER (WHERE ActualElapsedTime IS NULL) AS null_actualelapsedtime,
  COUNT(*) FILTER (WHERE CRSElapsedTime IS NULL) AS null_crselapsedtime,
  COUNT(*) FILTER (WHERE AirTime IS NULL) AS null_airtime,
  COUNT(*) FILTER (WHERE ArrDelay IS NULL) AS null_arrdelay,
  COUNT(*) FILTER (WHERE DepDelay IS NULL) AS null_depdelay,
  COUNT(*) FILTER (WHERE Origin IS NULL) AS null_origin,
  COUNT(*) FILTER (WHERE Dest IS NULL) AS null_dest,
  COUNT(*) FILTER (WHERE Distance IS NULL) AS null_distance,
  COUNT(*) FILTER (WHERE TaxiIn IS NULL) AS null_taxiin,
  COUNT(*) FILTER (WHERE TaxiOut IS NULL) AS null_taxiout,
  COUNT(*) FILTER (WHERE Cancelled IS NULL) AS null_cancelled,
  COUNT(*) FILTER (WHERE CancellationCode IS NULL) AS null_cancellationcode,
  COUNT(*) FILTER (WHERE Diverted IS NULL) AS null_diverted,
  COUNT(*) FILTER (WHERE CarrierDelay IS NULL) AS null_carrierdelay,
  COUNT(*) FILTER (WHERE WeatherDelay IS NULL) AS null_weatherdelay,
  COUNT(*) FILTER (WHERE NASDelay IS NULL) AS null_nasdelay,
  COUNT(*) FILTER (WHERE SecurityDelay IS NULL) AS null_securitydelay,
  COUNT(*) FILTER (WHERE LateAircraftDelay IS NULL) AS null_lateaircraftdelay
FROM flight_data;

/* INTERPRETATION OF THE NULL VALUES IN COLUMNS.
A. There are 11 columns with no missing data and they fall into 3 categories namely:
1) fixed/scheduled data: Year, Month, Dayofmonth, Dayofweek, CRSDeptime and CRSArrTime.
2) route data: Origin, Dest, Dist
3) status flags: Cancelled or Diverted.

B. Columns with very high number of missing values
1) Cancellationcode - 18,240,587 - This represents the flights that were not cancelled. (Values are recorded in this column only when a flight is cancelled.)
2) Delay Reason: CarrierDelay, WeatherDelay, NASDelay, SecurityDelay and LateAircraftDelay.
	All these columns have 15159303 values each. Null values for these columns represent the number of flights that were not delayed.
	(Values are recorded in these columns only when there a significant delay with a defined cause).

C. Columns with Moderate Null Counts
1) ArrDelay - 311764				)These represent flights that did not reach their destination.
2) ActualElapsedTime - 309166		)These flights with nmissing values in these columns were either
3) AirTime - 309166					)cancelled or diverted.

4) ArrTime - 271763	)These flights did not complete the arrival process
5) TaxiIn - 271764	)

6) DepTime - 256081		)These correspond to cancelled flights  because
7) DepDelay - 261033	)diverted flights will still have a DepTime and 
8) TaxiOut - 263393 	)TaxiOut time.

D. Column with negligible null values
1) CRSElapsedTime 23 - posssibly due to data entry erro?
*/


-- =======================================================================================
-- 2. TIME SERIES ANALYSIS( yearly, monthly, dayofweek, dayofmonth)
-- =======================================================================================
-- Consolidate the base flight count (volume) analysis across all four time dimensions (Year, Month, Weekday, DayOfMonth)

WITH weekday_map AS (
    SELECT 1 AS dow, 'Monday' AS weekday UNION ALL
    SELECT 2, 'Tuesday' UNION ALL
    SELECT 3, 'Wednesday' UNION ALL
    SELECT 4, 'Thursday' UNION ALL
    SELECT 5, 'Friday' UNION ALL
    SELECT 6, 'Saturday' UNION ALL
    SELECT 7, 'Sunday'
),
grand_total AS (
    SELECT COUNT(*) AS total_flights 
    FROM flight_data
),
-- Combine all four temporal dimensions into one table
flight_temporal_volume AS (
    -- 1. By Year
    SELECT 1 AS sort_order, CAST(Year AS INTEGER) AS sort_key, 'Year' AS dimension, CAST(Year AS TEXT) AS period,
        COUNT(*) AS total_flights
    FROM flight_data
    GROUP BY Year
    UNION ALL
    -- 2. By Month
    SELECT 2, CAST(Month AS INTEGER), 'Month', CAST(Month AS TEXT), COUNT(*)
    FROM flight_data
    GROUP BY Month
    UNION ALL
    -- 3. By Weekday
    SELECT 3, w.dow, 'Weekday', w.weekday, COUNT(*)
    FROM flight_data f
    JOIN weekday_map w ON f.DayOfWeek = w.dow
    GROUP BY w.weekday, w.dow
    UNION ALL
    -- 4. By Day of Month
    SELECT 4, CAST(DayOfMonth AS INTEGER), 'DayOfMonth', CAST(DayOfMonth AS TEXT), COUNT(*)
    FROM flight_data
    GROUP BY DayOfMonth
)
SELECT
    f.dimension,
    f.period,
    f.total_flights,
    ROUND(f.total_flights * 100.0 / gt.total_flights, 4) AS share_of_total_flights_pct
FROM flight_temporal_volume f
CROSS JOIN grand_total gt
ORDER BY f.sort_order, f.sort_key;
-- Export output as 'temporal_flight_volume.csv'


-- ======================================================================================
-- 3. CANCELLATIONS ANALYSIS
-- =======================================================================================

-- Summary Metrics (total flights, cancellations, diversions, anomalies, unique airports)
SELECT
  COUNT(*) AS total_flights,
  COUNT(*) FILTER (WHERE Cancelled = 1) AS cancelled_flights,
  COUNT(*) FILTER (WHERE Diverted = 1) AS diverted_flights,
  COUNT(*) FILTER (WHERE DepTime IS NOT NULL AND ArrTime IS NULL) AS departed_no_arrival,
  COUNT(*) FILTER (WHERE Cancelled = 1 OR Diverted = 1 OR (DepTime IS NOT NULL AND ArrTime IS NULL)) AS total_non_arrivals,
  COUNT(DISTINCT Origin) AS Origins,
  COUNT(DISTINCT Dest) AS Destinations
FROM flight_data;  
-- export output as 'summary_cancellations.csv'

-- Anomaly Records (flights that departed but have no arrival, cancellation, or diversion)
SELECT Year, Month, DayOfMonth, Origin, Dest
FROM flight_data
WHERE TaxiOut > 0
  AND DepTime IS NOT NULL
  AND Cancelled = 0
  AND Diverted = 0
  AND ArrTime IS NULL
  AND TaxiIn IS NULL;
 -- export output as 'anomaly_flights.csv'

-- Cancellation Codes(distribution of cancellation codes with the reasons)
SELECT CASE CancellationCode
  WHEN 'A' THEN 'carrier'
  WHEN 'B' THEN 'weather'
  WHEN 'C' THEN 'NAS (National Airspace System)'
  WHEN 'D' THEN 'security'
  END AS CancellationReason,
  COUNT(*) AS cancelled_flights
FROM flight_data
WHERE Cancelled = 1.0
GROUP BY CancellationCode
ORDER BY cancelled_flights DESC;
-- export output as 'cancellation_codes.csv'

-- Temporal Cancellation Rates (Year, Month, Weekday, DayOfMonth)
WITH cancel_weekday_map AS (
    SELECT dow,
        CASE dow
            WHEN 1 THEN 'Monday'
            WHEN 2 THEN 'Tuesday'
            WHEN 3 THEN 'Wednesday'
            WHEN 4 THEN 'Thursday'
            WHEN 5 THEN 'Friday'
            WHEN 6 THEN 'Saturday'
            WHEN 7 THEN 'Sunday'
        END AS weekday
    FROM generate_series(1, 7) AS dow
),
cancel_temporal AS (
    SELECT 1 AS sort_order, CAST(Year AS INTEGER) AS sort_key, 'Year' AS dimension, CAST(Year AS TEXT) AS period,
        COUNT(*) FILTER (WHERE Cancelled = 1) AS cancelled, COUNT(*) AS total
    FROM flight_data
    GROUP BY Year
    UNION ALL
    SELECT 2, CAST(Month AS INTEGER), 'Month', CAST(Month AS TEXT), COUNT(*) FILTER (WHERE Cancelled = 1), COUNT(*)
    FROM flight_data
    GROUP BY Month
    UNION ALL
    SELECT 3, w.dow, 'Weekday', w.weekday, COUNT(*) FILTER (WHERE Cancelled = 1), COUNT(*)
    FROM flight_data f
    JOIN cancel_weekday_map w ON f.DayOfWeek = w.dow
    GROUP BY w.weekday, w.dow
    UNION ALL
    SELECT 4, CAST(DayOfMonth AS INTEGER), 'DayOfMonth', CAST(DayOfMonth AS TEXT), COUNT(*) FILTER (WHERE Cancelled = 1), COUNT(*)
    FROM flight_data
    GROUP BY DayOfMonth
)
SELECT dimension, period, cancelled, total,
    ROUND(cancelled * 100.0 / total, 2) AS cancellation_percentage
FROM cancel_temporal
ORDER BY sort_order, sort_key;
-- export output as temporal_cancellation_percentage.csv'

-- Cancellation Reasons by Time Dimension
WITH cancel_reason_map AS (
    SELECT 'A' AS code, 'Carrier' AS reason
    UNION ALL SELECT 'B', 'Weather'
    UNION ALL SELECT 'C', 'NAS (National Airspace System)'
    UNION ALL SELECT 'D', 'Security'
),
cancel_weekday_map AS (
    SELECT dow,
        CASE dow
            WHEN 1 THEN 'Monday'
            WHEN 2 THEN 'Tuesday'
            WHEN 3 THEN 'Wednesday'
            WHEN 4 THEN 'Thursday'
            WHEN 5 THEN 'Friday'
            WHEN 6 THEN 'Saturday'
            WHEN 7 THEN 'Sunday'
        END AS weekday
    FROM generate_series(1, 7) AS dow
),
cancel_reasons AS (
    SELECT 1 AS sort_order, CAST(Year AS INTEGER) AS sort_key, 'Year' AS dimension, CAST(Year AS TEXT) AS period,
           COALESCE(r.reason, 'Unknown') AS cancellation_reason, COUNT(*) AS cancelled
    FROM flight_data f
    LEFT JOIN cancel_reason_map r ON f.CancellationCode = r.code
    WHERE Cancelled = 1
    GROUP BY Year, r.reason
    UNION ALL
    SELECT 2, CAST(Month AS INTEGER), 'Month', CAST(Month AS TEXT), COALESCE(r.reason, 'Unknown'), COUNT(*)
    FROM flight_data f
    LEFT JOIN cancel_reason_map r ON f.CancellationCode = r.code
    WHERE Cancelled = 1
    GROUP BY Month, r.reason
    UNION ALL
    SELECT 3, w.dow, 'Weekday', w.weekday, COALESCE(r.reason, 'Unknown'), COUNT(*)
    FROM flight_data f
    JOIN cancel_weekday_map w ON f.DayOfWeek = w.dow
    LEFT JOIN cancel_reason_map r ON f.CancellationCode = r.code
    WHERE Cancelled = 1
    GROUP BY w.weekday, w.dow, r.reason
    UNION ALL
    SELECT 4, CAST(DayOfMonth AS INTEGER), 'DayOfMonth', CAST(DayOfMonth AS TEXT), COALESCE(r.reason, 'Unknown'), COUNT(*)
    FROM flight_data f
    LEFT JOIN cancel_reason_map r ON f.CancellationCode = r.code
    WHERE Cancelled = 1
    GROUP BY DayOfMonth, r.reason
)
SELECT dimension, period, cancellation_reason, cancelled
FROM cancel_reasons
ORDER BY sort_order, sort_key, cancelled DESC;
  -- export output as 'cancellation_reason_breakdown.csv' 


-- =======================================================================================
-- 4. DIVERSIONS ANALYSIS
-- =======================================================================================
-- DIVERSION SUMMARY AND AIRPORT IMPACT
-- Key summary metrics and ranking the top 10 most impacted airports
-- by counting the total number of flights diverted from them (Origin) or diverted to them (Dest).
WITH diversion_summary AS (
    SELECT
        COUNT(*) AS total_flights,
        COUNT(*) FILTER (WHERE Diverted = 1) AS total_diverted_flights,
        ROUND(COUNT(*) FILTER (WHERE Diverted = 1) * 100.0 / COUNT(*), 4) AS overall_diversion_rate_pct,
        COUNT(DISTINCT Origin) AS total_origin_airports,
        COUNT(DISTINCT Dest) AS total_destination_airports
    FROM flight_data
),
top_diverted_origins AS (
    SELECT
        Origin AS airport,
        'Origin' AS role,
        COUNT(*) AS total_diverted,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rn
    FROM flight_data
    WHERE Diverted = 1
    GROUP BY Origin
),
top_diverted_destinations AS (
    SELECT
        Dest AS airport,
        'Destination' AS role,
        COUNT(*) AS total_diverted,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rn
    FROM flight_data
    WHERE Diverted = 1
    GROUP BY Dest
)
-- Combine summary and the top 10 diverted airports for a single-pass export
SELECT
    'SUMMARY' AS category,
    CAST(ds.total_flights AS TEXT) AS description,
    NULL AS airport,
    NULL AS total
FROM diversion_summary ds
UNION ALL
SELECT
    'SUMMARY' AS category,
    'Total Diverted Flights' AS description,
    NULL AS airport,
    ds.total_diverted_flights
FROM diversion_summary ds
UNION ALL
SELECT
    'TOP_ORIGIN_AIRPORT' AS category,
    'Airport with Most Diverted Departures' AS description,
    airport,
    total_diverted
FROM top_diverted_origins
WHERE rn <= 10
UNION ALL
SELECT
    'TOP_DEST_AIRPORT' AS category,
    'Airport with Most Diverted Arrivals' AS description,
    airport,
    total_diverted
FROM top_diverted_destinations
WHERE rn <= 10
ORDER BY category, total DESC;
-- Export output as 'diversion_summary.csv'

-- TEMPORAL DIVERSION RATES (Year, Month, Weekday, DayOfMonth)
-- Calculates diversion rates across all four time dimensions.
WITH
cancel_weekday_map AS (
    SELECT 1 AS dow, 'Monday' AS weekday UNION ALL
    SELECT 2, 'Tuesday' UNION ALL
    SELECT 3, 'Wednesday' UNION ALL
    SELECT 4, 'Thursday' UNION ALL
    SELECT 5, 'Friday' UNION ALL
    SELECT 6, 'Saturday' UNION ALL
    SELECT 7, 'Sunday'
),
diversion_temporal AS (
    -- By Year
    SELECT 1 AS sort_order, CAST(Year AS INTEGER) AS sort_key, 'Year' AS dimension, CAST(Year AS TEXT) AS period,
        COUNT(*) FILTER (WHERE Diverted = 1) AS diverted, COUNT(*) AS total
    FROM flight_data
    GROUP BY Year
    UNION ALL
    -- By Month
    SELECT 2, CAST(Month AS INTEGER), 'Month', CAST(Month AS TEXT), COUNT(*) FILTER (WHERE Diverted = 1), COUNT(*)
    FROM flight_data
    GROUP BY Month
    UNION ALL
    -- By Weekday (NEW DIMENSION ADDED)
    SELECT 3, w.dow, 'Weekday', w.weekday, COUNT(*) FILTER (WHERE Diverted = 1), COUNT(*)
    FROM flight_data f
    JOIN cancel_weekday_map w ON f.DayOfWeek = w.dow
    GROUP BY w.weekday, w.dow
    UNION ALL
    -- By Day of Month (NEW DIMENSION ADDED)
    SELECT 4, CAST(DayOfMonth AS INTEGER), 'DayOfMonth', CAST(DayOfMonth AS TEXT), COUNT(*) FILTER (WHERE Diverted = 1), COUNT(*)
    FROM flight_data
    GROUP BY DayOfMonth
)
SELECT
    dimension,
    period,
    diverted,
    total,
    ROUND(diverted * 100.0 / total, 4) AS diversion_percentage
FROM diversion_temporal
ORDER BY sort_order, sort_key;
-- Export output as 'temporal_diversion_percentage.csv'


-- =======================================================================================
-- 5. DELAY ANALYSIS
-- =======================================================================================
-- DELAY CAUSE DISTRIBUTION (Counts and Total Minutes)
-- Provides the overall magnitude of each of the five delay causes (Carrier, Weather, etc.)
-- in terms of total flight count and total time in minutes.
WITH all_delays AS (
    SELECT
        'CarrierDelay' AS delay_type, SUM(CarrierDelay) AS total_minutes, COUNT(*) FILTER (WHERE CarrierDelay > 0) AS delayed_flights_count
    FROM flight_data
    UNION ALL
    SELECT
        'WeatherDelay', SUM(WeatherDelay), COUNT(*) FILTER (WHERE WeatherDelay > 0)
    FROM flight_data
    UNION ALL
    SELECT
        'NASDelay', SUM(NASDelay), COUNT(*) FILTER (WHERE NASDelay > 0)
    FROM flight_data
    UNION ALL
    SELECT
        'SecurityDelay', SUM(SecurityDelay), COUNT(*) FILTER (WHERE SecurityDelay > 0)
    FROM flight_data
    UNION ALL
    SELECT
        'LateAircraftDelay', SUM(LateAircraftDelay), COUNT(*) FILTER (WHERE LateAircraftDelay > 0)
    FROM flight_data
)
SELECT delay_type, COALESCE(total_minutes, 0) AS total_minutes, COALESCE(delayed_flights_count, 0) AS delayed_flights_count
FROM all_delays
ORDER BY total_minutes DESC;
-- Export output as 'delay_cause_distribution.csv'

-- TEMPORAL DELAY CAUSE COUNTS (Year, Month, Weekday, DayOfMonth)
-- Breaks down the count of each of the five delay causes across all time dimensions.
WITH weekday_map AS (
    SELECT 1 AS dow, 'Monday' AS weekday UNION ALL
    SELECT 2, 'Tuesday' UNION ALL
    SELECT 3, 'Wednesday' UNION ALL
    SELECT 4, 'Thursday' UNION ALL
    SELECT 5, 'Friday' UNION ALL
    SELECT 6, 'Saturday' UNION ALL
    SELECT 7, 'Sunday'
),
temporal_delay_causes AS (
    -- By Year
    SELECT 1 AS sort_order, CAST(Year AS INTEGER) AS sort_key, 'Year' AS dimension, CAST(Year AS TEXT) AS period,
        COUNT(*) FILTER (WHERE CarrierDelay > 0) AS carrier,
        COUNT(*) FILTER (WHERE WeatherDelay > 0) AS weather,
        COUNT(*) FILTER (WHERE NASDelay > 0) AS nas,
        COUNT(*) FILTER (WHERE SecurityDelay > 0) AS security,
        COUNT(*) FILTER (WHERE LateAircraftDelay > 0) AS late_aircraft
    FROM flight_data
    GROUP BY Year
    UNION ALL
    -- By Month
    SELECT 2, CAST(Month AS INTEGER), 'Month', CAST(Month AS TEXT),
        COUNT(*) FILTER (WHERE CarrierDelay > 0),
        COUNT(*) FILTER (WHERE WeatherDelay > 0),
        COUNT(*) FILTER (WHERE NASDelay > 0),
        COUNT(*) FILTER (WHERE SecurityDelay > 0),
        COUNT(*) FILTER (WHERE LateAircraftDelay > 0)
    FROM flight_data
    GROUP BY Month
    UNION ALL
    -- By Weekday
    SELECT 3, w.dow, 'Weekday', w.weekday,
        COUNT(*) FILTER (WHERE CarrierDelay > 0),
        COUNT(*) FILTER (WHERE WeatherDelay > 0),
        COUNT(*) FILTER (WHERE NASDelay > 0),
        COUNT(*) FILTER (WHERE SecurityDelay > 0),
        COUNT(*) FILTER (WHERE LateAircraftDelay > 0)
    FROM flight_data f
    JOIN weekday_map w ON f.DayOfWeek = w.dow
    GROUP BY w.weekday, w.dow
    UNION ALL
    -- By Day of Month
    SELECT 4, CAST(DayOfMonth AS INTEGER), 'DayOfMonth', CAST(DayOfMonth AS TEXT),
        COUNT(*) FILTER (WHERE CarrierDelay > 0),
        COUNT(*) FILTER (WHERE WeatherDelay > 0),
        COUNT(*) FILTER (WHERE NASDelay > 0),
        COUNT(*) FILTER (WHERE SecurityDelay > 0),
        COUNT(*) FILTER (WHERE LateAircraftDelay > 0)
    FROM flight_data
    GROUP BY DayOfMonth
)
SELECT *
FROM temporal_delay_causes
ORDER BY sort_order, sort_key;
-- Export output as 'temporal_delay_causes.csv'

-- TEMPORAL PERFORMANCE RATES (Avg Delay and Cancellation Rate)
-- Combines average positive arrival delay and cancellation rate across all time dimensions.
WITH weekday_map AS (
    SELECT 1 AS dow, 'Monday' AS weekday UNION ALL
    SELECT 2, 'Tuesday' UNION ALL
    SELECT 3, 'Wednesday' UNION ALL
    SELECT 4, 'Thursday' UNION ALL
    SELECT 5, 'Friday' UNION ALL
    SELECT 6, 'Saturday' UNION ALL
    SELECT 7, 'Sunday'),
temporal_performance AS (
    -- By Year
    SELECT 1 AS sort_order, CAST(Year AS INTEGER) AS sort_key, 'Year' AS dimension, CAST(Year AS TEXT) AS period,
        AVG(ArrDelay) AS AvgArrDelay_AllFlights,
        CAST(SUM(ArrDelay) FILTER (WHERE ArrDelay > 0) AS NUMERIC) / COUNT(*) FILTER (WHERE ArrDelay IS NOT NULL) AS AvgArrDelay_PositiveOnly,
        SUM(Cancelled) * 100.0 / COUNT(*) AS CancellationRate
    FROM flight_data
    GROUP BY Year
    UNION ALL
    -- By Month
    SELECT 2, CAST(Month AS INTEGER), 'Month', CAST(Month AS TEXT),
        AVG(ArrDelay),
        CAST(SUM(ArrDelay) FILTER (WHERE ArrDelay > 0) AS NUMERIC) / COUNT(*) FILTER (WHERE ArrDelay IS NOT NULL),
        SUM(Cancelled) * 100.0 / COUNT(*)
    FROM flight_data
    GROUP BY Month
    UNION ALL
    -- By Weekday
    SELECT 3, w.dow, 'Weekday', w.weekday,
        AVG(ArrDelay),
        CAST(SUM(ArrDelay) FILTER (WHERE ArrDelay > 0) AS NUMERIC) / COUNT(*) FILTER (WHERE ArrDelay IS NOT NULL),
        SUM(Cancelled) * 100.0 / COUNT(*)
    FROM flight_data f
    JOIN weekday_map w ON f.DayOfWeek = w.dow
    GROUP BY w.weekday, w.dow
    UNION ALL
    -- By Day of Month
    SELECT 4, CAST(DayOfMonth AS INTEGER), 'DayOfMonth', CAST(DayOfMonth AS TEXT),
        AVG(ArrDelay),
        CAST(SUM(ArrDelay) FILTER (WHERE ArrDelay > 0) AS NUMERIC) / COUNT(*) FILTER (WHERE ArrDelay IS NOT NULL),
        SUM(Cancelled) * 100.0 / COUNT(*)
    FROM flight_data
    GROUP BY DayOfMonth
)
SELECT
    dimension,
    period,
    ROUND(AvgArrDelay_AllFlights, 2) AS AvgArrDelay_AllFlights,
    ROUND(AvgArrDelay_PositiveOnly, 2) AS AvgArrDelay_PositiveOnly,
    ROUND(CancellationRate, 2) AS CancellationRate
FROM temporal_performance
ORDER BY sort_order, sort_key;
-- Export output as 'temporal_performance_rates.csv'


-- =======================================================================================
-- 6. ROUTE PERFORMANCE METRICS
-- =======================================================================================
-- aggregate flight origin and destinations to analyze flight route performance
SELECT 
  Origin,
  Dest,
  COUNT(*) AS total_flights,
  COUNT(*) FILTER (WHERE Cancelled = 1) AS cancelled_flights,
  COUNT(*) FILTER (WHERE Diverted = 1) AS diverted_flights,
  ROUND(AVG(ArrDelay) FILTER (WHERE ArrDelay IS NOT NULL), 2) AS avg_arr_delay,
  ROUND(AVG(DepDelay) FILTER (WHERE DepDelay IS NOT NULL), 2) AS avg_dep_delay
FROM flight_data
GROUP BY Origin, Dest
HAVING COUNT(*) > 500 -- Ensures statistical significance across all routes.
ORDER BY total_flights DESC;
-- export output as 'flight_route_performance_master_ml.csv'

--  Route-Level Flight Performance Analysis with Delay and Reliability Metrics
-- finding 10 worst performing flight routes.
SELECT
    Year,  -- Added for temporal analysis
    Origin,
    Dest,
    COUNT(*) AS total_flights,
    -- Delay Metrics
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights,
    ROUND(AVG(ArrDelay) FILTER (WHERE ArrDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_when_late,
    ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_all_flights,
    ROUND(AVG(DepDelay) FILTER (WHERE DepDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_when_late,
    -- Reliability Rates
    ROUND(COUNT(*) FILTER (WHERE Cancelled = 1) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE Diverted = 1) * 100.0 / COUNT(*), 2) AS diversion_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) AS on_time_rate_pct
FROM flight_data
WHERE ArrDelay IS NOT NULL OR DepDelay IS NOT NULL OR Cancelled = 1 OR Diverted = 1
GROUP BY Year, Origin, Dest
HAVING COUNT(*) > 500  -- ensure statistical significance
ORDER BY on_time_rate_pct ASC, total_flights DESC
LIMIT 10;
-- export output as 'overall_worst_performing_routes.csv'
-- 10 worst performing routes.

--overall best performing routes
SELECT
    Year,  -- Added for temporal analysis
    Origin,
    Dest,
    COUNT(*) AS total_flights,
    -- Delay Metrics
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights,
    ROUND(AVG(ArrDelay) FILTER (WHERE ArrDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_when_late,
    ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_all_flights,
    ROUND(AVG(DepDelay) FILTER (WHERE DepDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_when_late,
    -- Reliability Rates
    ROUND(COUNT(*) FILTER (WHERE Cancelled = 1) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE Diverted = 1) * 100.0 / COUNT(*), 2) AS diversion_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) AS on_time_rate_pct
FROM flight_data
WHERE ArrDelay IS NOT NULL OR DepDelay IS NOT NULL OR Cancelled = 1 OR Diverted = 1
GROUP BY Year, Origin, Dest
HAVING COUNT(*) > 500  -- ensure statistical significance
ORDER BY on_time_rate_pct DESC, total_flights DESC
LIMIT 10;
-- export output as 'overall_best_performing_routes.csv'

-- Top 10 worst-performing routes per year 
WITH ranked_routes AS (
  SELECT
    Year,
    Origin,
    Dest,
    COUNT(*) AS total_flights,
    -- Delay Metrics
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights,
    ROUND(AVG(ArrDelay) FILTER (WHERE ArrDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_when_late,
    ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_all_flights,
    ROUND(AVG(DepDelay) FILTER (WHERE DepDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_when_late,
    -- Reliability Rates
    ROUND(COUNT(*) FILTER (WHERE Cancelled = 1) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE Diverted = 1) * 100.0 / COUNT(*), 2) AS diversion_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) AS on_time_rate_pct,
    -- Ranking by worst on-time rate, then highest volume
    ROW_NUMBER() OVER (
      PARTITION BY Year
      ORDER BY
        ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) ASC,
        COUNT(*) DESC
    ) AS route_rank
  FROM flight_data
  WHERE ArrDelay IS NOT NULL OR DepDelay IS NOT NULL OR Cancelled = 1 OR Diverted = 1
  GROUP BY Year, Origin, Dest
  HAVING COUNT(*) > 1000) -- raise statistical significance threshold to 1000 to avoid noise
SELECT *
FROM ranked_routes
WHERE route_rank <= 10
ORDER BY Year, route_rank;
-- export output as 'yearly_worst_routes.csv'

-- Top 10 best performing routes per year
WITH ranked_best_routes AS (
  SELECT
    Year,
    Origin,
    Dest,
    COUNT(*) AS total_flights,
    -- Delay Metrics
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights,
    ROUND(AVG(ArrDelay) FILTER (WHERE ArrDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_when_late,
    ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_all_flights,
    ROUND(AVG(DepDelay) FILTER (WHERE DepDelay >= 15 AND Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_when_late,
    -- Reliability Rates
    ROUND(COUNT(*) FILTER (WHERE Cancelled = 1) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE Diverted = 1) * 100.0 / COUNT(*), 2) AS diversion_rate_pct,
    ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) AS on_time_rate_pct,
    -- Ranking by best on-time rate, then highest volume
    ROW_NUMBER() OVER (
      PARTITION BY Year
      ORDER BY 
        ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) DESC,
        COUNT(*) DESC
    ) AS route_rank
  FROM flight_data
  WHERE ArrDelay IS NOT NULL OR DepDelay IS NOT NULL OR Cancelled = 1 OR Diverted = 1
  GROUP BY Year, Origin, Dest
  HAVING COUNT(*) > 1000)  -- raise statistical significance threshold to 1000 to avoid noise
SELECT *
FROM ranked_best_routes
WHERE route_rank <= 10
ORDER BY Year, route_rank;
-- export output as 'yearly_best_routes.csv'


-- =======================================================================================
-- 7. AIRPORT ANALYSIS
-- =======================================================================================
-- group airports into tiers based on volume of flights handled
SELECT
    Origin,
    COUNT(*) AS total_flights,
    -- 1. Create the Volume Tier feature
    CASE
        WHEN COUNT(*) > 100000 THEN 'Tier 1: Mega-Hub'
        WHEN COUNT(*) >= 10000 AND COUNT(*) <= 100000 THEN 'Tier 2: Major Hub'
        WHEN COUNT(*) >= 1000 AND COUNT(*) < 10000 THEN 'Tier 3: Regional'
        ELSE 'Tier 4: Low-Volume'
    END AS VolumeTier,
    -- 2. Reliability Metrics (Overall Performance)
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights,
    ROUND(COUNT(*) FILTER (WHERE Cancelled = 1) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
    -- 3. Departure Performance Metrics (Ground Ops)
    ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_all_flights,
    ROUND(AVG(TaxiOut), 2) AS avg_taxi_out,
    -- 4. Arrival Performance Metric (Ground Ops)
    ROUND(AVG(TaxiIn), 2) AS avg_taxi_in
FROM flight_data
GROUP BY Origin
ORDER BY total_flights DESC;
-- Export output as 'airport_volume_tiers.csv'

-- Create a Master Origin Performance Table (Airport Operations)
SELECT
    Origin,
    COUNT(*) AS total_flights,
    -- 1. Create the Volume Tier feature
    CASE
        WHEN COUNT(*) > 100000 THEN 'Tier 1: Mega-Hub'
        WHEN COUNT(*) >= 10000 AND COUNT(*) <= 100000 THEN 'Tier 2: Major Hub'
        WHEN COUNT(*) >= 1000 AND COUNT(*) < 10000 THEN 'Tier 3: Regional'
        ELSE 'Tier 4: Low-Volume'
    END AS VolumeTier,
    -- 2. Reliability Metrics (Overall Performance)
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights,
    ROUND(COUNT(*) FILTER (WHERE Cancelled = 1) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
    -- 3. Departure Performance Metrics (Ground Ops)
    ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay_all_flights,
    ROUND(AVG(TaxiOut), 2) AS avg_taxi_out,
    -- 4. Arrival Performance Metric (Used for composite ranking balance)
    ROUND(AVG(TaxiIn), 2) AS avg_taxi_in
FROM flight_data
GROUP BY Origin
HAVING COUNT(*) >= 1000 -- Ensure a minimum viable tier
ORDER BY total_flights DESC;
-- export output as 'master_origin_performance.csv'

-- Create a Master Destination Performance Table (Arrival Congestion)
SELECT
    Dest AS arrival_airport,
    COUNT(*) AS total_arrivals,
    -- 1. Arrival Performance Metrics (Passenger Impact)
    ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay_all_flights_dest,
    ROUND(COUNT(*) FILTER (WHERE ArrDelay < 15 AND Cancelled = 0 AND Diverted = 0) * 100.0 / COUNT(*), 2) AS on_time_rate_pct_dest,
    -- 2. Arrival Ground Operations (Congestion)
    ROUND(AVG(TaxiIn), 2) AS avg_taxi_in_dest
FROM flight_data
GROUP BY arrival_airport
HAVING COUNT(*) >= 1000 -- Ensures robust arrival data for mid-tier airports
ORDER BY total_arrivals DESC;
-- export output as 'master_dest_performance.csv'

-- PASSENGER EXPERIENCE SCORECARD
WITH passengermetrics AS (
    SELECT
        Origin,
        COUNT(*) AS total_flights,
        -- 1. Total failure rate (Highest passenger frustration: Cancelled or Diverted)
        ROUND((SUM(Cancelled) + SUM(Diverted)) * 100.0 / COUNT(*), 2) AS total_failure_rate,
        -- 2. Final outcome (for Completed flights)
        ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay,
	ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay,
        -- 3. Ground metrics (Directly observed by passenger)
        ROUND(AVG(TaxiOut), 2) AS avg_taxi_out,
        ROUND(AVG(TaxiIn), 2) AS avg_taxi_in
    FROM flight_data
    GROUP BY Origin
    HAVING COUNT(*) >= 5000
),
rankedmetrics AS (
    SELECT
        *,
        -- Rank 1: Low Failure Rate (Cancellation + Diversion)
        RANK() OVER (ORDER BY total_failure_rate ASC) AS rank_failure,
        -- Rank 2: Low Arrival Delay
        RANK() OVER (ORDER BY avg_arr_delay ASC) AS rank_arr_delay,
		-- Rank 3: Low Departure Delay
		RANK() OVER (ORDER BY avg_dep_delay ASC) AS rank_dep_delay,
        -- Rank 4: Low Taxi Out (Pre-flight sitting)
        RANK() OVER (ORDER BY avg_taxi_out ASC) AS rank_taxi_out,
        -- Rank 5: Low Taxi In (Post-flight sitting)
        RANK() OVER (ORDER BY avg_taxi_in ASC) AS rank_taxi_in
    FROM passengermetrics)
SELECT
    Origin,
    total_flights,
    avg_arr_delay,
    avg_dep_delay,
    total_failure_rate,
    avg_taxi_out,
    avg_taxi_in,
    -- Sum of Ranks
    (rank_failure + rank_arr_delay + rank_taxi_out + rank_taxi_in) AS composite_score
FROM rankedmetrics
ORDER BY 
	composite_score ASC, -- Lowest composite score = Best Performance
	total_flights DESC  
LIMIT 20;
-- export output as 'passenger_experience_scorecard.csv'

-- DEPARTURE EFFICIENCY INDEX
WITH airportmetrics AS (
    SELECT
        Origin,
        COUNT(*) AS total_flights,
        -- Metrics used for ranking (Lower is better)
        ROUND(SUM(Cancelled) * 100.0 / COUNT(*), 2) AS cancellation_rate,
        ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay,
        ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay,
        ROUND(AVG(TaxiOut), 2) AS avg_taxi_out
    FROM flight_data
    GROUP BY Origin
    HAVING COUNT(*) >= 5000 -- High threshold for robust comparison
),
rankedmetrics AS (
    SELECT
        *,
        -- Rank 1: Low Failure Rate
        RANK() OVER (ORDER BY cancellation_rate ASC) AS rank_cancellation,
        -- Rank 2: Low Arrival Delay
        RANK() OVER (ORDER BY avg_arr_delay ASC) AS rank_arr_delay,
        -- Rank 3: Low Departure Delay
        RANK() OVER (ORDER BY avg_dep_delay ASC) AS rank_dep_delay,
        -- Rank 4: Low Departure Congestion
        RANK() OVER (ORDER BY avg_taxi_out ASC) AS rank_taxi_out
    FROM
        airportmetrics)
SELECT
    Origin,
    total_flights,
    avg_arr_delay,
    cancellation_rate,
    avg_taxi_out,
    -- Sum of Ranks (Lower score means better overall performance)
    (rank_cancellation + rank_arr_delay + rank_dep_delay + rank_taxi_out) AS composite_score
FROM rankedmetrics
ORDER BY
    composite_score ASC, -- Best Airports
    total_flights DESC
LIMIT 20;
-- export output as 'departure_efficiency_index.csv'

--COMPREHENSIVE AIRPORT PERFORMANCE
WITH airportmetrics AS (
    SELECT
        Origin,
        COUNT(*) AS total_flights,
        ROUND(SUM(Cancelled) * 100.0 / COUNT(*), 2) AS cancellation_rate,
        ROUND(AVG(ArrDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_arr_delay,
        ROUND(AVG(DepDelay) FILTER (WHERE Cancelled = 0 AND Diverted = 0), 2) AS avg_dep_delay,
        ROUND(AVG(TaxiOut), 2) AS avg_taxi_out,
        ROUND(AVG(TaxiIn), 2) AS avg_taxi_in
    FROM flight_data
    GROUP BY Origin
    HAVING COUNT(*) >= 5000
),
rankedmetrics AS (
    SELECT
        *,
        RANK() OVER (ORDER BY cancellation_rate ASC) AS rank_cancellation,
        RANK() OVER (ORDER BY avg_arr_delay ASC) AS rank_arr_delay,
        RANK() OVER (ORDER BY avg_dep_delay ASC) AS rank_dep_delay,
        RANK() OVER (ORDER BY avg_taxi_out ASC) AS rank_taxi_out,
        RANK() OVER (ORDER BY avg_taxi_in ASC) AS rank_taxi_in
    FROM airportmetrics)
SELECT
    Origin,
    total_flights,
    avg_arr_delay,
    cancellation_rate,
    avg_taxi_out,
    avg_taxi_in,
    (rank_cancellation + rank_arr_delay + rank_dep_delay + rank_taxi_out + rank_taxi_in) AS composite_score
FROM rankedmetrics
ORDER BY composite_score ASC, total_flights DESC
LIMIT 20;
-- export output as 'comprehensive_airport_performance.csv'
