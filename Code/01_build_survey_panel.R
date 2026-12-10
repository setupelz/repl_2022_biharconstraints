# Builds Data/processed/bihar_panel_deidentified.dta, the panel Code/02_make_figures_and_tables.R reads.
# Reads Data/raw/bihar_panel_v1.dta (Dataverse version 1, downloaded by Code/00_download_inputs.R)
# and Data/raw/conjoint_wave1.csv. Writes Data/processed/bihar_panel_deidentified.dta.
# 1. Removes identifiers the analysis does not use: interviewer and supervisor (q_3, q_4),
#    interview times (q_6, start, end, SubmissionDate), block, village/town and
#    habitation/ward names (q_8, q_9, q_11, Block, Village_town_name,
#    Habitation_ward_name), full address (q_12), enumerator comments, reason for
#    non-participation (q_1_why) and every free-text "other, specify" field; cuts the
#    village/town census code (q_10, census_ID) to its first digit (8 = rural).
# 2. Adds the wave-1 conjoint columns, which version 1 lacks, from Data/raw/conjoint_wave1.csv
#    (Code/provenance/build_conjoint_extract.R), matched by KEY.
# If the output already exists (for example a later Dataverse version saved under that name),
# it is used as is. Run by run_all.R.
suppressPackageStartupMessages({library(haven); library(dplyr); library(readr)})
out <- file.path("Data", "processed", "bihar_panel_deidentified.dta")
if (!file.exists(out)) {
  v1 <- file.path("Data", "raw", "bihar_panel_v1.dta")
  v1_md5 <- "6cc479820afdc4a6e4074f213dc7a9c7"
  if (unname(tools::md5sum(v1)) != v1_md5) stop(v1, " does not match Dataverse version 1 (md5 ", v1_md5, ")")
  drop_pat <- paste0("^(q_3|q_4|q_6|q_8|q_9|q_11|q_12|q_1_why|enu_comments|start|end|SubmissionDate|",
                     "Block|Village_town_name|Habitation_ward_name|q_3_other)$|_other|otherspecify|other specify")
  dep <- read_dta(v1)
  free <- names(dep)[grepl(drop_pat, names(dep))]
  keep_num <- free[sapply(dep[free], is.numeric) & grepl("_Other$|new_app_n_other$", free)]
  dep <- dep[, setdiff(names(dep), setdiff(free, keep_num))]
  for (c in intersect(c("q_10", "census_ID"), names(dep)))
    dep[[c]] <- ifelse(is.na(dep[[c]]) | dep[[c]] == "", NA, substr(as.character(dep[[c]]), 1, 1))
  conj <- read_csv(file.path("Data", "raw", "conjoint_wave1.csv"), na = "", show_col_types = FALSE,
                   col_types = cols(KEY = "c", scenario_cal_a_4_show_1 = "c", scenario_cal_a_5_show_1 = "c",
                                    scenario_cal_b_4_show_1 = "c", scenario_cal_b_5_show_1 = "c",
                                    scenario_cal_a_4_show_2 = "c", scenario_cal_a_5_show_2 = "c",
                                    scenario_cal_b_4_show_2 = "c", scenario_cal_b_5_show_2 = "c",
                                    .default = "d"))
  stopifnot(all(conj$KEY %in% dep$KEY))
  p2 <- left_join(dep, conj, by = "KEY")
  dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
  write_dta(p2, out)
  message("Built ", out, ": ", nrow(p2), " rows, ", ncol(p2), " columns")
}
