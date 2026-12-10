# Builds Data/raw/conjoint_wave1.csv, the wave-1 conjoint columns that version 1 of the
# Dataverse deposit (doi:10.7910/DVN/3N6BI0) lacks. Not run by run_all.R: the output ships.
# Source: the authors' working panel (saved as Data/raw/not_shipped/Bihar_panel_working.dta;
# not shipped: it holds identifiers). Columns: KEY (SurveyCTO submission id, the deposit's row key),
# conj_rep_count, the 24 attribute-level columns scenario_cal_{a,b}_{1..6}_show_{1,2},
# the choices q_52_{1,2} and the preference-strength ratings q_53_{1,2}. No names,
# places or free text. Rows: the interviews with any conjoint value.
# Usage, from the archive root: Rscript Code/provenance/build_conjoint_extract.R
source("renv/activate.R")
suppressPackageStartupMessages({library(haven); library(readr)})
loc <- zap_labels(read_dta("Data/raw/not_shipped/Bihar_panel_working.dta"))
conj <- grep("^q_52_|^q_53_|^scenario_cal_.*_show_|^conj_rep_count$", names(loc), value = TRUE)
x <- as.data.frame(loc[, c("KEY", conj)])
for (c in conj) if (is.character(x[[c]])) x[[c]][x[[c]] == ""] <- NA
x <- x[rowSums(!is.na(x[conj])) > 0, ]
stopifnot(!anyDuplicated(x$KEY))
write_csv(x, "Data/raw/conjoint_wave1.csv", na = "")
cat("conjoint extract:", nrow(x), "rows,", length(conj), "columns\n")
