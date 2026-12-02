# Skincare advertising and online attention

**JiHwan Kim · MSc Data Science and Marketing Analytics · Erasmus University Rotterdam**

This project links Korean skincare and cosmetics ads to weekly search and shopping indices. It asks whether product-specific promotion and the way an ad frames a product are associated with changes in male and female online attention.

The research uses ad metadata, speech transcripts and on-screen text from the Advertising Information Center (ADIC), alongside Naver DataLab Search Trend and Shopping Insight. The product-level study covers **25 product terms across seven brands**. The portfolio includes selected research notebooks and a runnable Python and SQL demo using entirely synthetic data.

## Run the demo

From the repository root, run the following with Python 3.10 or later. On Windows, use `py run_demo.py` if `python` is unavailable.

```bash
python run_demo.py
```

The command creates `build/attention_demo.sqlite`, prints the audit results and validates the mart. The included fixture produces **1,039 rows**, with five of six product–channel pairs eligible. It includes a cross-brand alias collision, an ad matching two aliases for one product, an eligible product with no ads, and missing attention observations.

If you have the SQLite CLI, you can inspect the resulting mart with:

```bash
sqlite3 -header -column build/attention_demo.sqlite "SELECT week_start, attention_index, ad_count, ad_count_lag_1w FROM weekly_attention_mart WHERE product_id = 'alder_sun' AND channel = 'search' AND gender = 'male' ORDER BY week_start LIMIT 5;"
```

## How the data is modelled

| Object | Grain | Treatment |
| --- | --- | --- |
| `attention_observations` | Product × week × gender × channel | Load an attention index or retain a missing value as SQL `NULL`. Enforce unique keys and a 0–100 range for observed values. |
| `matched_product_ads` | Product × ad | Match on brand and product mentions. Count each ad once per matched product, even when multiple aliases match. |
| `product_week_exposure` | Product × week | Count matched ads and sum the four ad-level frame scores. |
| `outcome_quality` | Product × channel | Require each gender series to have at least 100 nonmissing weeks, a sample standard deviation of at least 1, and a maximum index of at least 5. |
| `weekly_attention_mart` | Product × week × gender × channel | Retain eligible observations and join same-week and previous-calendar-week exposure. Zero exposure represents no recorded product match. |

The demo is a portfolio adaptation of the thesis data construction. It uses a small English dictionary, fictional product aliases and SQLite. The thesis used Korean-language scoring, the original ADIC and Naver data, and statistical models. In both, ad registrations indicate documented promotional activity. The Naver indices measure relative attention and cannot establish actual search volumes, click totals or sales.

## What the thesis found

- Product-specific promotion was positively associated with subsequent search attention. The main panel models found little evidence that the measured framing dimensions explained a different response by gender. Future promotion was also associated with current attention, which limits causal interpretation.
- For shopping, the leave-one-brand-out RMSE was **0.531** for the pre-attention controls model and **0.576** for the model that added ad context and framing. For search, the mean-only baseline had the lowest pooled RMSE in that comparison.

Source: JiHwan Kim, *Advertising Frames and Gender Differentiated Online Attention in Korean Skincare and Cosmetics*, Erasmus School of Economics MSc thesis, August 2026, Sections 5.3, 5.6 and 5.9.

## Research notebooks

The research notebooks read privately held inputs. This release omits the original API exports, ad transcripts and full research panels. The thesis describes the primary models. The included code covers product keyword collection, an exploratory exposure model, and descriptive and event-window figures.

Install the notebook dependencies with `python -m pip install -r requirements-notebooks.txt`. Launch Jupyter or open the notebooks in VS Code. Put the research inputs in `data/private/` or set `THESIS_DATA_DIR` to an absolute path before starting the kernel. Notebook outputs go to `build/research/`.

| Notebook | Inputs and purpose |
| --- | --- |
| [Naver product-level collection](notebooks/naver_product_level_data_collection.ipynb) | Reads six weekly/monthly cache files from `NaverAPI_Product_Level/raw/` under the private input directory or research output directory. The filenames use `product_search_overall_mf`, `product_shopping_overall` and `product_shopping_gender` with `_week.csv` and `_month.csv` suffixes. The ADIC inputs below are optional for its keyword diagnostic. |
| [Exploratory brand-week exposure](notebooks/exploratory_brand_week_exposure.ipynb) | Uses the collection notebook’s tidy outcome and audit files, or private copies named `product_weekly_outcome_panel.csv` and `noise_audit_product_terms_week.csv`. Also requires `adic_female_basic_cosmetics_with_asr_and_screen_ocr.csv` and `adic_male_cosmetics_with_asr_and_screen_ocr_WITH_DATES.csv`. This specification joins brand-week exposure to product outcomes and predates the thesis’s product-specific exposure specification. |
| [Descriptive figures](notebooks/thesis_descriptive_figures.ipynb) | Uses `product_weekly_outcome_panel.csv`, `product_specific_weekly_outcome_panel_with_exposure.csv`, `strict_noise_audit_product_terms_week.csv` and `brand_weekly_outcome_panel.csv` from the private input directory. Recreates descriptive and event-window figures from the archived panels. |

To collect fresh Naver data in the collection notebook, set the environment variables `NAVER_RUN_API=1`, `NAVER_CLIENT_ID` and `NAVER_CLIENT_SECRET` before starting the kernel.

**Data sources** · [ADIC](https://www.adic.or.kr/) · [Naver Search Trend](https://developers.naver.com/docs/serviceapi/datalab/search/search.md) · [Naver Shopping Insight](https://developers.naver.com/docs/serviceapi/datalab/shopping/shopping.md)
