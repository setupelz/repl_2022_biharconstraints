# Builds Data/raw/sampling_district_targets.csv, the district-level number of firms planned per
# district, from the sampling plan Data/raw/not_shipped/Sampling/Bihar_firm survye (2).xls.
# Not run by run_all.R: the output ships.
# The sampling plan is not part of this repository: it names the sampled villages
# and towns with census IDs and coordinates and is derived from SHRUG
# (CC BY-NC-SA 4.0). The code below is the aggregation the 2021 analysis script did
# on the plan itself (sheets 2 and 3, summed by district).
# Usage, from the archive root: Rscript Code/provenance/build_sampling_targets.R
suppressPackageStartupMessages({ library(dplyr); library(readxl); library(stringr) })
f <- file.path("Data", "raw", "not_shipped", "Sampling", "Bihar_firm survye (2).xls")
d <- rbind(
  read_xls(f, sheet = 2) %>% select(District = "District name", nsample = "Number of firms to survey"),
  read_xls(f, sheet = 3) %>% select(District = "District name", nsample = "Number of firms to survey")) %>%
  group_by(District) %>%
  dplyr::summarise(n = sum(nsample)) %>%
  mutate(District = str_to_title(District))
write.csv(d, file.path("Data", "raw", "sampling_district_targets.csv"), row.names = FALSE)
print(as.data.frame(d))
