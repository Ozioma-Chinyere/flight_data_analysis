# ✈️ U.S. Domestic Flight Performance Analysis (2016–2018)

This repository contains the **SQL-based data engineering and analysis pipeline** for U.S. domestic flight operations between 2016 and 2018.  
It represents **Phase 1** of a multi-phase project designed to uncover patterns in flight delays, cancellations, diversions, and airport performance — laying the groundwork for visualization and predictive analytics.

---

## 📦 Dataset

**Source:** [Domestic US Air Flights 2016–2018 (Kaggle)](https://www.kaggle.com/datasets/rulyjanuarfachmi/domesticusairflight2016-2018)

> The raw dataset (~18.5 million rows) is **not included** due to size constraints.  
> Please download it directly from Kaggle and place it in your local environment before running the SQL scripts.

---

## 🧱 Project Structure

```
flight-data-analysis/
├── README.md
├── data/
│ ├── raw/ # Original dataset (not included)
│ └── output/ # CSV exports from SQL analysis
├── sql/
│ └── airline_operations.sql # Main PostgreSQL analysis pipeline
├── notebooks/ # Visualization & ML (future phases)
└── requirements.txt # Python dependencies (for later stages)
```


---

## 🧩 Phase 1: SQL Analysis (Completed)

The SQL phase builds the analytical foundation by processing, cleaning, and analyzing flight records to extract actionable insights.

### 1. **Database Setup**
- Schema creation for `flight_data`
- Data loading using the `COPY` command
- Indexing and performance optimization
- Null and data integrity assessments

### 2. **Time Series Analysis**
- Flight volume trends by:
  - Year  
  - Month  
  - Day of Week  
  - Day of Month  
- Share of total flights per time unit

### 3. **Cancellations**
- Summary statistics (cancelled, diverted, anomaly flights)
- Breakdown of cancellation reasons:
  - Carrier (A)
  - Weather (B)
  - NAS (C)
  - Security (D)
- Temporal cancellation patterns (year, month, weekday, day)
- Detection of anomalies (flights that departed but never arrived)

### 4. **Diversions**
- Overall diversion rates  
- Top impacted origin/destination airports  
- Temporal diversion trends

### 5. **Delays**
- Distribution of delay causes (carrier, weather, NAS, security, late aircraft)
- Delay minutes and flight counts by cause
- Temporal breakdown of delay causes
- Average arrival delay and concurrent cancellation rates

### 6. **Route Performance**
- Route-level reliability metrics: on-time performance, cancellations, diversions
- Benchmarking of the best and worst performing routes overall and yearly
- Creation of a derived dataset - (`flight_route_performance_master_ml.csv`) for Machine Learning.

### 7. **Airport Benchmarking**
- Airport volume tiering (Mega-Hub to Low-Volume)
- Performance metrics:
  - Average delay
  - Cancellation rate
  - Taxi times
- Composite airport scoring:
  - **Overall Operational Performance**
  - **Passenger Experience Scorecard**
  - **Departure Efficiency Index**

---

## 📤 Outputs

All SQL outputs are automatically exported as `.csv` files for further analysis or visualization.  
The key export files include:

| Output File | Description |
|--------------|-------------|
| `summary_cancellations.csv` | Overview of cancellations, diversions, and anomalies |
| `cancellation_reason_breakdown.csv` | Cancellations categorized by reason and time period |
| `temporal_cancellation_percentage.csv` | Cancellation rate trends across time dimensions |
| `delay_cause_distribution.csv` | Delay causes and their total minutes contribution |
| `temporal_performance_rates.csv` | Combined delay and cancellation rates over time |
| `flight_route_performance_master_ml.csv` | Route-level dataset for downstream ML |
| `airport_efficiency_index.csv` | Composite performance index for major airports |

---

## 🛠️ Requirements

- **Database:** PostgreSQL 15+
- **Storage:** ≥ 15 GB free space for large dataset and temp tables
- **Access:** Kaggle dataset download required
- **Optional Tools:** pgAdmin 4 or `psql` CLI for script execution

---

## 🚀 Next Steps

The SQL analysis serves as a foundation for further exploration and predictive modeling.

### 🔹 Phase 2: Data Visualization
- Development of interactive dashboards in **Python/Plotly** 
- Visual summaries focussed on delay causality, temporal trends,  best/worst routes, and insights from airport efficiency index rankings.

### 🔹 Phase 3: Machine Learning
- Implementation of predictive modeling for **delay or cancellation likelihood**
- Feature engineering using route, seasonality, and airport performance metrics to maximize model accuracy.

---

### ✅ Summary

This project provides a full **SQL-first analytical framework** for U.S. flight data —  prepared for visualization and predictive modelling .

---
