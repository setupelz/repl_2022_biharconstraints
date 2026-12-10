# Entry point: regenerates every figure of Pelz, Aklin & Urpelainen (2022),
# Energy for Sustainable Development 67, 151-162, and its supplement, the values
# of Table 1, and the as-published and updated versions of Table 3 and Fig. 11.
# Usage, from the archive root: Rscript run_all.R   (about 4 minutes)
# Needs network access: the survey panel (Harvard Dataverse) and the GADM boundaries
# are downloaded once, and the Fig. 1 map tiles are fetched from OpenStreetMap at run time.

for (f in list.files(file.path("Manuscript", c("Figures", "Tables")), full.names = TRUE)) file.remove(f)
dir.create(file.path("Data", "processed", "unused"), showWarnings = FALSE, recursive = TRUE)
cat("R:", R.version.string, "\n")

# 0. Third-party inputs: Dataverse panel (version 1) and GADM 3.6 boundaries.
source(file.path("Code", "00_download_inputs.R"))

# 1. De-identified survey panel with the wave-1 conjoint columns.
source(file.path("Code", "01_build_survey_panel.R"))

# 2. Analysis: Figs. 1-14, SI Figs. A1-A12, Table 1 values.
# Plots that the script draws without saving go to Data/processed/rplots_device.pdf.
# The BART models set their own seed (20210213).
pdf(file.path("Data", "processed", "rplots_device.pdf"), width = 8, height = 6)
source(file.path("Code", "02_make_figures_and_tables.R"), echo = FALSE)
dev.off()

# 3. Table 3 and Fig. 11, as published and updated (see REPLICATION.md).
source(file.path("Code", "03_make_updated_outputs.R"), echo = FALSE)

# Workspace for Code/checks/check_text_numbers.R
save.image(file = file.path("Data", "processed", "workspace.RData"))

pk <- c("dbarts", "cjoint", "readxl", "haven", "dplyr", "tidyr", "ggplot2", "modelsummary",
        "splitstackshape", "sf", "ggspatial", "patchwork", "scales", "here")
print(sapply(pk, function(p) as.character(packageVersion(p))))
