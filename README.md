# Supply preferences and productive electricity use constraints among micro and small enterprises in Bihar, India

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25122642.svg)](https://doi.org/10.5281/zenodo.25122642)

Archived on Zenodo: https://doi.org/10.5281/zenodo.25122642 (all versions).

Replication archive for Pelz, S., Aklin, M. and Urpelainen, J. (2022). Supply preferences and productive electricity use constraints among micro and small enterprises in Bihar, India. *Energy for Sustainable Development* 67, 151-162. https://doi.org/10.1016/j.esd.2022.01.004

Survey data: Harvard Dataverse, "Bihar Firm Survey", https://doi.org/10.7910/DVN/3N6BI0 (CC0 1.0). Pre-analysis plan: EGAP 20200312AA, https://doi.org/10.17605/OSF.IO/AKSWJ. How to cite: `CITATION.cff`. Replication notes: `REPLICATION.md`.

## Data access

- **Ships:** `Data/raw/appliance_wattages.csv` (appliance wattages), `Data/raw/sampling_district_targets.csv` (planned firms per district, for Fig. 1), `Data/raw/conjoint_wave1.csv` (the wave-1 conjoint attribute levels, choices and ratings, by survey `KEY`; version 1 of the Dataverse deposit lacks them) and the two questionnaires.
- **Downloaded:** `Code/00_download_inputs.R` downloads the survey panel (`Bihar_panel.dta`, Dataverse version 1, original Stata format) from https://doi.org/10.7910/DVN/3N6BI0 and the GADM 3.6 boundaries for India (levels 1 and 2), and checks their md5. `Code/01_build_survey_panel.R` removes the identifier and free-text columns the analysis does not use, adds the columns of `Data/raw/conjoint_wave1.csv` by `KEY`, and writes `Data/processed/bihar_panel_deidentified.dta`, the file the analysis reads. If that file is already present (for example a later Dataverse version saved under that name), it is used as is. The Fig. 1 map tiles are fetched from OpenStreetMap at run time, so that map's shading can differ from the published one.
- **On request:** nothing.

## Requirements

- R 4.2 (tested with R 4.2.3 on macOS, aarch64) and network access.
- Packages pinned in `renv.lock` (renv 1.0.7): `Rscript -e 'renv::restore()'`. modelsummary is pinned to 0.6.5, because version 2 renamed the `datasummary()` columns the script filters on. A restore into an empty library has not been tested; the archive was run with a library built from CRAN binaries for R 4.2.

## Run

```
Rscript run_all.R
```

From the archive root; about 4 minutes. It empties `Manuscript/Figures/` and `Manuscript/Tables/`, then runs the four numbered scripts in `Code/`. Plots drawn without saving go to `Data/processed/rplots_device.pdf`. `Rscript Code/checks/check_text_numbers.R`, run afterwards, prints the numbers quoted in the text and figure labels for comparison with the paper.

## Script to output

Figures are in `Manuscript/Figures/`, tables in `Manuscript/Tables/`. Where an output differs from the published version, both are kept, with the suffixes `_as_published` and `_updated` (see `REPLICATION.md`).

| Script | Output | Paper |
| --- | --- | --- |
| `Code/02_make_figures_and_tables.R` | `fig1_sampling_map.png` | Fig. 1 |
| `Code/02_make_figures_and_tables.R` | `fig2_enterprise_types.png` | Fig. 2 |
| `Code/02_make_figures_and_tables.R` | `fig3_enterprise_wealth.png` | Fig. 3 |
| `Code/02_make_figures_and_tables.R` | `fig4_sources_nongrid_reasons.png` | Fig. 4 |
| `Code/02_make_figures_and_tables.R` | `fig5_grid_vs_nongrid.png` | Fig. 5 |
| `Code/02_make_figures_and_tables.R` | `fig6_grid_offgrid_services.png` | Fig. 6 |
| `Code/02_make_figures_and_tables.R` | `table1_appliance_utilisation.csv` | Table 1, utilisation columns (grid-connected and all other firms); the wattage column is `Data/raw/appliance_wattages.csv` |
| none | Table 2 | Attribute levels; fixed text |
| `Code/03_make_updated_outputs.R` | `table3_electricity_use_as_published.tex`, `table3_electricity_use_updated.tex` | Table 3 as published and with the true group sizes |
| `Code/02_make_figures_and_tables.R` | `fig7_grid_quality.png` | Fig. 7 |
| `Code/02_make_figures_and_tables.R` | `fig8_firm_problems.png` | Fig. 8 |
| `Code/02_make_figures_and_tables.R` | `fig9_supply_perception.png` | Fig. 9 |
| `Code/02_make_figures_and_tables.R` | `fig10_price_drop_response.png` | Fig. 10 |
| `Code/02_make_figures_and_tables.R`, `Code/03_make_updated_outputs.R` | `fig11_price_drop_response_assets_as_published.png` | Fig. 11 as published (±1 SE) |
| `Code/03_make_updated_outputs.R` | `fig11_price_drop_response_assets_updated.png` | Fig. 11 with ±1.96 SE |
| `Code/02_make_figures_and_tables.R` | `fig12_conjoint_acme.png` | Fig. 12 |
| `Code/02_make_figures_and_tables.R` | `fig13_heteff_appliances_inv.png`, `fig14_heteff_cost_inv.png` | Figs. 13 and 14, also Supplement Figs. A10 and A12 |
| `Code/02_make_figures_and_tables.R` | `figA1_heteff_availability.png`, `figA2_heteff_blackouts.png`, `figA3_heteff_voltage.png`, `figA4_heteff_appliances.png`, `figA5_heteff_grid.png`, `figA6_heteff_cost.png` | Supplement Figs. A1 to A6 |
| `Code/02_make_figures_and_tables.R` | `figA7_heteff_availability_inv.png`, `figA8_heteff_blackouts_inv.png`, `figA9_heteff_voltage_inv.png`, `figA11_heteff_grid_inv.png` | Supplement Figs. A7, A8, A9 and A11 |

Table 1 was typeset by hand from the utilisation values and the wattages; the code writes its values, not its LaTeX layout. All 25 rows match the published table.

Three outputs are not in the paper and go to `Data/processed/unused/` (not tracked): utilisation by service (`service_utilisation.csv`) and ownership rate by appliance (`appliance_ownership.csv`), both from `Code/02_make_figures_and_tables.R`, and Table 3 with firms grouped by primary source (`table3_electricity_use_by_primary_source.tex`, from `Code/03_make_updated_outputs.R`).

## Layout

| Path | Contents |
| --- | --- |
| `run_all.R` | Entry point |
| `Code/00_download_inputs.R` | Downloads the Dataverse panel and the GADM boundaries, with md5 checks |
| `Code/01_build_survey_panel.R` | De-identifies the panel and adds the conjoint columns |
| `Code/02_make_figures_and_tables.R` | The 2021 analysis script, with the input and path changes listed in `REPLICATION.md` |
| `Code/03_make_updated_outputs.R` | As-published and updated Table 3 and Fig. 11 |
| `Code/checks/check_text_numbers.R` | Prints the numbers quoted in the text, from the workspace `run_all.R` saves |
| `Code/provenance/build_conjoint_extract.R`, `build_sampling_targets.R` | Built `Data/raw/conjoint_wave1.csv` and `sampling_district_targets.csv`. They need the authors' working panel and the sampling plan, which are restricted (identifiers) and not shipped; not run by `run_all.R` |
| `Code/provenance/data_quality_review.R` | Data-quality review script of 26 February 2020, cited in `REPLICATION.md`. It needs the interim survey deliveries, which are restricted (identifiers) and not shipped, and packages outside `renv.lock` (clubSandwich, ggrepel, naniar, plm, stargazer, summarytools, writexl); not run by `run_all.R` |
| `Data/raw/` | Shipped inputs and, after the download step, the downloaded ones |
| `Data/processed/` | Panel, workspace, on-screen plots and, in `unused/`, outputs not in the paper, written by `run_all.R` (not tracked) |
| `Manuscript/Figures/`, `Manuscript/Tables/` | Generated outputs, named by the paper's figure and table numbers |
| `renv.lock`, `renv/`, `.Rprofile` | Pinned R environment |
| `repl_2022_biharconstraints.Rproj` | Marks the archive root for `here()` |

## Inputs

| File | Source | Version or DOI | Licence | Ships |
| --- | --- | --- | --- | --- |
| `Data/raw/bihar_panel_v1.dta` | Bihar Firm Survey panel (`Bihar_panel.dta`), Harvard Dataverse | doi:10.7910/DVN/3N6BI0, version 1 (md5 6cc47982...) | CC0 1.0 | no (downloaded by `Code/00_download_inputs.R`) |
| `Data/raw/conjoint_wave1.csv` | Wave-1 conjoint columns (29) from the authors' working panel, by `KEY` (`Code/provenance/build_conjoint_extract.R`) | this archive | CC0 1.0 | yes |
| `Data/processed/bihar_panel_deidentified.dta` | De-identified panel with the conjoint columns; built by `Code/01_build_survey_panel.R` | generated | CC0 1.0 | no (generated) |
| `Data/raw/appliance_wattages.csv` | Authors' appliance wattage table | this archive | CC0 1.0 | yes |
| `Data/raw/sampling_district_targets.csv` | Planned firms per district, summed from the sampling plan (`Code/provenance/build_sampling_targets.R`) | this archive | CC0 1.0 | yes |
| `Data/raw/questionnaires/questionnaire_wave{1,2}.pdf` | Harvard Dataverse (`Questionnaire_Wave1.pdf`, `Questionnaire_Wave2.pdf`) | doi:10.7910/DVN/3N6BI0 v1.0 | CC0 1.0 | yes |
| `Data/raw/gadm36_ind_{1,2}_sf.rds` | GADM 3.6, India levels 1 and 2 (`gadm36_IND_{1,2}_sf.rds`), gadm.org via geodata.ucdavis.edu | 3.6 (md5 in `Code/00_download_inputs.R`) | Academic and non-commercial use; no redistribution without permission | no (downloaded) |
| OpenStreetMap tiles (Fig. 1) | openstreetmap.org via ggspatial/rosm | fetched at run time | ODbL | no (downloaded) |
| Sampling plan (`Bihar_firm survye (2).xls`) | Authors, from SHRUG v1.4 | | CC BY-NC-SA 4.0 (SHRUG) | no (names sampled villages) |
| Raw wave-1 survey deliveries | Survey firm, 2020 | | | no (identifiers) |

The pre-analysis plan and its power calculations are on OSF (doi:10.17605/OSF.IO/AKSWJ).

## Licence

Code: MIT (`LICENSE`). Data: CC0 1.0, as deposited on Harvard Dataverse. Third-party inputs as in the table above.
