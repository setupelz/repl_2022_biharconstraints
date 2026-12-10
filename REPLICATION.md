# Replication notes

Pelz, S., Aklin, M. and Urpelainen, J. (2022). Supply preferences and productive electricity use constraints among micro and small enterprises in Bihar, India. *Energy for Sustainable Development* 67, 151–162. https://doi.org/10.1016/j.esd.2022.01.004

The repository has been audited and updated since publication. The following minor changes were identified.

The archive was rerun against the published article, its journal supplement and the pre-analysis plan registered on OSF (https://doi.org/10.17605/OSF.IO/AKSWJ). Every figure in the paper and the supplement was regenerated from `Code/02_make_figures_and_tables.R` (deposited as `R/analysis.R`) and the survey data. Table 3 had no script in the archive; a new script reproduces it exactly. Table 2 is fixed text and was not regenerated.

## Changes to results

**1. Supply source: grid against microgrid.**

Fig. 12 and `Code/02_make_figures_and_tables.R` give the effect of offering a microgrid instead of the grid as −4.4 percentage points (95% CI −8.6 to −0.3; p = 0.038 unadjusted). Over the 19 conjoint contrasts, the Benjamini–Hochberg adjusted p-value is 0.055; every other contrast the paper reports as significant has an adjusted p-value below 0.05. The paper applies no adjustment for multiple comparisons. The text describes this result as no preference:
- Introduction: "firms do not present a preference for grid or mini-grid supply";
- Results, Supply preferences: "This aligns with our pre-registered hypothesis, confirming that there is no inherent preference for grid supply";
- Results, last paragraph on heterogeneity: "enterprises are less concerned as to whether they are connected to the national grid or a minigrid";
- Conclusion: "identifying no inherent bias towards the national grid" and "MSEs are agnostic to the electricity source".

The registered hypothesis H6a states that firms are equally likely to choose grid or microgrid supply. The unadjusted estimate is significant at the 5% level the paper uses; the adjusted one is not. The Conclusion's statement of no preference therefore holds with a multiple-comparison adjustment and not without one. For scale, restricting supply to lights and phone charging lowers acceptance by 28.4 points, and a price rise from 5 to 10 INR/kWh by 9.3 points.

**2. Results, Supply preferences:** "The latter result rebuts our pre-registered hypothesis" (on voltage fluctuation). One to five fluctuation days is not significant (−5.2 points, p = 0.077), but fifteen days lowers acceptance by 8.9 points (95% CI 3.1 to 14.6, p = 0.002). The hypothesis is supported at the most extreme level.

**3. Fig. 11: error bars and the consumption half of one sentence.**

The error bars are one standard error either side of the mean, while the caption calls them 95% confidence intervals. Welch t-tests of the "Yes" against the "No" group confirm the asset differences for all four responses (p ≤ 0.006). For electricity consumption, only "buy machines" differs significantly (p = 0.024); "hire employees" (p = 0.10), "buy appliances" (p = 0.46) and "borrow to invest" (p = 0.39) do not. The consumption half of the sentence "larger firms and those with higher current electricity consumption would exhibit stronger price elasticity" therefore holds for one of the four responses. Both versions are in `Manuscript/Figures/fig11_price_drop_response_assets_as_published.png` and `..._updated.png`.

## Text and labels

**4. Results, Supply preferences:** the text gives the interval for a price rise from 5 to 10 INR/kWh as [2.6 to 15.0]; the estimate (9.3, standard error 3.4) gives [2.6 to 16.0].

**5. Abstract, Introduction and Conclusion:** grid-connected firms report on average 1.3 days with blackouts per month (Fig. 7), where the text gives "less than one day". The 0.6 days with voltage fluctuation is below one.

**6. Table 3 header:** the values are for firms that use grid electricity at all (418) against all others (278). The header gives 413 and 283, which are the group sizes for grid as the primary source used in Figs. 4 to 9. Every value in the table matches the 418 / 278 grouping. Table 1's utilisation columns use the same 418 / 278 grouping.

**7. Figs. 10 and 11 captions:** both say N = 413 grid-connected MSEs. The figures plot 416 firms: the code selects the 418 firms that use grid electricity at all, and 416 of them answered.

**8. Results, Descriptive analysis:** 59% of firms (413 of 696) name the grid as their primary source, as Fig. 4 shows; the text says 60%. The reasons for having no grid connection are 52%, 34% and 17% (Fig. 4); the text says 53%, 35% and 17%.

**9. Fig. 5 caption:** the caption gives N = 676; the figure has N = 677.

**10. Supplement, Section A1:** the text refers to "Tables A1 through A6" and "Tables A7 through A12"; these are figures.

**11. Shares near the thresholds:** "Three-quarters of firms report total assets <50,000 INR" holds for assets of at most 50,000 INR (74%; 66% are strictly below). "75% of firms consume less than one kilowatt-hour per day", in the abstract and Conclusion, reads 73% in the data (75th percentile 1.1 kWh). For grid-connected firms, 74% consume less than 2 kWh per day.

## Pre-registration

**12. Pre-registration timing:** Section 3 (Supply preferences) says the hypotheses were registered "prior to data collection". The registration (EGAP ID 20200312AA, OSF AKSWJ) was registered on 12 March 2020 (OSF API, `date_registered` 2020-03-12T15:21). Completed interviews are dated 19 February to 19 March 2020; 512 of the 696 are dated before 12 March. The registration form gives the data collection start as 23 February 2020 and states that it was registered "prior to researcher access to outcome data". The archive holds interim data deliveries dated 26 February 2020 (160 completed interviews) and 2 March 2020 (284), both containing the conjoint choices. A data-quality review script dated 26 February 2020 (`Code/provenance/data_quality_review.R`) tabulates, for each conjoint scenario, the share of firms choosing the option with more favourable attributes (0.625 and 0.662). It estimates no effects.

**13. Analyses in the pre-analysis plan that the paper does not report or describes differently.**
- The plan's second outcome, the strength of each firm's preference (hypotheses 1b to 6b, survey question 53), is not reported or mentioned. The data hold it (`q_53_1`, `q_53_2`).
- The heterogeneity hypotheses on resilience to outages (hypotheses 9a to 9c and 10a) are not reported.
- The plan's observational regressions on responses to a hypothetical 10% rise and a doubling of the grid price are not reported. The paper instead reports responses to a hypothetical price fall (Figs. 10 and 11), which the plan does not mention.
- Section 3 says the pre-analysis plan stated expectations for grid-connected firms. The plan has hypotheses on energy-service use and on resilience, not on grid connection.
- The plan lists six cost levels (1 to 25 INR/kWh). The experiment used seven (up to 30), as Table 2 shows. The levels were not drawn with equal frequency: 1 and 5 INR appear in 466 and 474 of 2,784 profiles, the other five in 346 to 385. The model description in Section 3 still lists the plan's six levels.
- The plan's power calculation assumed 1,216 firms. The paper reports the shortfall to 696 firms (COVID-19) but not the lower power that follows from it.

## Notes on method

**14. What the heterogeneous-effect plots show (Figs. 13, 14 and A1 to A12).** For each firm the code takes the BART posterior mean of the difference in the latent (probit-scale) prediction with and without the extreme attribute level, and plots its normal CDF. A value of 0.5 therefore means no effect, which is how the dashed line works. The y-axis label "predicted probability of accepting" is not what is plotted: the value is a transformed effect size, not a probability that the firm accepts the service.

**15. Counterfactual rows in the BART step.** To predict the effect of, say, the 30 INR level, the code sets that level's indicator to 1 and then to 0 while leaving the indicators of the profile's actual level unchanged. A profile shown at 5 INR is thus also predicted with both the 5 and 30 INR indicators on. These rows lie outside the data the model was fitted to. The published plots reproduce exactly with this code; how much the choice moves them was not tested.

**16. Two definitions of "grid-connected".** Figs. 4 to 9, 13, 14 and the supplement group firms by primary source (413 grid). Tables 1 and 3 and Figs. 10 and 11 group by any grid use (418). Five firms whose primary source is off-grid but which also use the grid fall on different sides in the two groupings.

## Changes made to run the archive

These fix paths, inputs and the software environment. No analysis logic was changed. Each change is marked with a comment in `Code/02_make_figures_and_tables.R`.

- `Code/02_make_figures_and_tables.R` wrote figures to `1_Manuscript(energyuse)/Figures`; it now writes them to `Manuscript/Figures`.
- `Code/02_make_figures_and_tables.R` read the raw wave-1 survey delivery of 21 March 2020, which holds interviewer names and addresses. It now reads wave 1 of the de-identified panel `Data/processed/bihar_panel_deidentified.dta` (see Data below). The conjoint estimates, the BART predictions, the three summary tables and every figure file except the Fig. 1 map tiles are byte-identical to the run on the raw file.
- `Code/02_make_figures_and_tables.R` summed the planned firms per district from the sampling plan, which names the sampled villages with census IDs and coordinates. It now reads the 19 district totals from `Data/raw/sampling_district_targets.csv` (`Code/provenance/build_sampling_targets.R`, run on the sampling plan); the totals are identical.
- `Code/00_download_inputs.R` downloads the GADM 3.6 boundaries for Fig. 1, which may not be redistributed, and checks them against the 2020 files (identical md5).
- `Code/02_make_figures_and_tables.R` loads its packages with `library()` instead of `pacman::p_load()`, which installed the latest CRAN version of any missing package mid-run.
- modelsummary is pinned to 0.6.5 (January 2021). Version 2 renamed the columns of `datasummary()` output, and the script stops at `filter(\`Grid mean\` != "")`.
- `prettymapr` and `rosm` are installed for the Fig. 1 map tiles, which `ggspatial` needs but the script does not load. The tiles are downloaded from OpenStreetMap at run time; their colours differ from the 2021 rendering.
- `Code/03_make_updated_outputs.R` (new) writes the as-published and revised versions of Table 3 and Fig. 11. Its as-published Table 3 is byte-identical to the archived table, and its as-published Fig. 11 is pixel-identical to the figure `Code/02_make_figures_and_tables.R` draws.

## Data

The deposited survey file on Harvard Dataverse (doi:10.7910/DVN/3N6BI0, `Bihar_panel.dta`) holds the same wave-1 values as the raw file this code reads, for every variable the analysis uses, except that it lacks the 26 conjoint columns (choices and attribute levels). The archive ships these columns as `Data/raw/conjoint_wave1.csv` (attribute levels and choices only), and `Code/01_build_survey_panel.R` joins them to the deposited file, so the conjoint results (Figs. 12 to 14 and the whole supplement) reproduce from the deposit plus this file. The deposited wave-1 questionnaire codes question 49.1 as "0 Cheap, 1 Expensive"; the fielded survey form and the data use "0 Expensive, 1 Cheap", which is how Fig. 9 reads them.

`Code/01_build_survey_panel.R` writes `Data/processed/bihar_panel_deidentified.dta` at run time: a de-identified copy of the deposited panel with the wave-1 conjoint columns added: interviewer and supervisor names, interview times, block, village and ward names, addresses, enumerator comments and free-text answers are removed, and the village census code is cut to its first digit. Every result is unchanged on it.
