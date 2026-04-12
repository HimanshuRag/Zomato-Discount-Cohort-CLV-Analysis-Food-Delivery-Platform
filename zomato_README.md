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

| Metric | Discount Acquired | Organic Acquired | Gap |
|--------|-----------------|-----------------|-----|
| Month-1 Retention | ~42% | ~61% | Organic 23% higher |
| 12-Month CLV (est.) | INR 1,840 | INR 2,680 | INR 840 per customer |
| Avg Discount Used | 34% | 8% | — |
| Coupon Dependency Rate | 38% of customers | 6% of customers | — |

**Fast Food, Chinese, and Beverages** — the 3 highest-volume discount categories — show net margins below 9% after discount subsidy. They are growing GMV while destroying unit economics.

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

---

*Connect with me: [linkedin.com/in/gunika-sharma-analyst](https://linkedin.com/in/gunika-sharma-analyst)*
