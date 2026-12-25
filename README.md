# Zomato Discount Cohort Analysis
### Are discount campaigns building Zomato's business — or destroying it?

**By Gunika Sharma** | Data Analyst Project | Python • SQL • Power BI • Excel

---

## The Problem Nobody Talks About

Zomato runs 40–60% discount campaigns to acquire new customers at scale.
The GMV numbers look great. But no one is tracking what happens *after* acquisition.

**Three questions this project answers:**

1. Do discount-acquired customers retain as well as organically-acquired customers at 30, 60, and 90 days?
2. What is the real 12-month Customer Lifetime Value (CLV) gap between the two cohorts?
3. Which restaurant categories are absorbing the most discount cost — and is it destroying their margin?

---

## Key Findings

Figures below are recomputed from the cleaned synthetic data after the fixes described in **Data quality notes**. The analysis population excludes 5,008 orders dated before the customer's acquisition date, leaving **4,992 orders** from **2,149 customers**.

| Metric | Discount Acquired | Organic Acquired | Gap |
|--------|-----------------|-----------------|-----|
| Month-1 Retention | 26.7% | 21.9% | Discount cohort is higher at month 1 on this synthetic extract |
| 12-Month CLV (est.) | INR 2,020 | INR 2,787 | Organic higher by INR 767 per customer |
| Avg Discount Used | 33.7% | 8.8% | — |
| Coupon Dependency Rate | 93.6% of customers | 33.1% of customers | — |

Month-1 retention is the unweighted average of cohort-level month-1 rates in notebook 2. It does **not** show organic customers retaining better than discount-acquired customers.

**Fast Food (6.7%)** and **Chinese (9.8%)** are the only categories with net margin below 10% after the discount subsidy. **Beverages (29.8%)** and **Desserts (21.8%)** have the highest margin rates. Worst category is selected by **margin percentage**, not by absolute net margin in INR.

---

## Project Structure

```
zomato-discount-cohort-analysis/
│
├── notebooks/
│   ├── 01_data_cleaning.ipynb        ← Data generation, cleaning pipeline
│   └── 02_cohort_analysis.ipynb      ← Cohort, CLV, margin, dependency analysis
│
├── sql/
│   └── zomato_queries.sql            ← 10 production-grade SQL queries
│
├── data/
│   ├── 01_customers.csv              ← Customer master (synthetic)
│   ├── 02_cleaned_orders.csv         ← Cleaned order data
│   ├── 03_clv_output.csv             ← CLV per customer
│   ├── 04_margin_analysis.csv        ← Category margin breakdown
│   └── 05_discount_dependency.csv    ← Coupon dependency scoring
│
├── outputs/
│   ├── 01_cohort_heatmap.png
│   ├── 02_clv_analysis.png
│   └── 03_margin_erosion.png
│
└── README.md
```

---

## How to Run

```bash
# 1. Clone the repo
git clone https://github.com/GunikaSharma/zomato-discount-cohort-analysis.git
cd zomato-discount-cohort-analysis

# 2. Install dependencies
pip install pandas numpy matplotlib seaborn jupyter

# 3. Run notebooks in order
jupyter notebook notebooks/01_data_cleaning.ipynb
jupyter notebook notebooks/02_cohort_analysis.ipynb

# 4. SQL queries — load 02_cleaned_orders.csv into SQLite/DB Browser
# Then run sql/zomato_queries.sql
# The script creates orders_analysis, which excludes pre-acquisition orders.
```

---

## Tools & Techniques Used

| Tool | Purpose |
|------|---------|
| Python / Pandas | Data generation, cleaning, analysis |
| NumPy | Synthetic data modelling |
| Matplotlib / Seaborn | Cohort heatmaps, CLV charts |
| SQL (SQLite) | Cohort retention queries, CLV, Pareto analysis |
| Power BI | Interactive dashboard (connect to CSV outputs) |
| Excel | Pivot table summary, discount threshold analysis |

**Key analytical methods:** Cohort retention analysis, RFM scoring, Customer Lifetime Value (CLV) modelling,
contribution margin analysis, Pareto (80/20) analysis, discount sensitivity threshold detection.

---

## Real-World Recommendation

Replace blanket discount campaigns with a 3-tier intervention model:

1. **Day 0–14 post-acquisition:** No discount. Track organic repeat behaviour.
2. **Day 14 (no second order):** Personalised 15% re-engagement offer (not 40%).
3. **Day 45 (still inactive):** Category-specific offer co-funded by high-margin restaurants.

This alone is estimated to reduce discount cost by 30–35% while improving 90-day retention for acquired users.

---

## Dataset Note

Order-level coupon data is not publicly available for Zomato.
This project uses synthetic data generated with realistic distribution parameters
drawn from Zomato's published investor reports and industry benchmarks.
The Kaggle "Zomato Restaurants India" dataset provides the restaurant/category layer.

## Data quality notes

- **Category casing.** The dirty-data step used two independent random samples when uppercasing `restaurant_category`. Pandas aligned those samples by index and wrote `NaN` into 100 categories. The injection now samples the rows once, and category labels are standardised before category-level rating imputation. The cleaned file has 0 missing categories.
- **Pre-acquisition orders.** Order dates were generated independently of acquisition dates, so 5,008 of 10,000 cleaned orders fall before `acquisition_date`. These rows are kept and marked with `pre_acquisition_order = True`. Notebook 2 and the SQL view `orders_analysis` exclude them from cohort, CLV, margin and dependency metrics.
- **12-month CLV.** CLV = average paid order value × orders per month × 12. Orders per month uses the span from first to last order, with a minimum active span of 30 days. The previous 1-day floor made single-order customers look like 30 orders per month. Notebook 2 and SQL Query 5 now use the same rule, and both give average CLV of INR 2,020 (discount) and INR 2,787 (organic).
- **Margin ranking.** The notebook previously sorted categories by absolute net margin, so Desserts (lowest INR margin, 21.8% margin rate) was reported as the worst category. Categories are now sorted by `margin_pct`, matching SQL Query 6. Fast Food is the lowest margin rate at 6.7%.

---

*Connect with me: [linkedin.com/in/gunika-sharma-analyst](https://linkedin.com/in/gunika-sharma-analyst)*
