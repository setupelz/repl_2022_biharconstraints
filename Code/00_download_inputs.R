# Downloads the third-party inputs that are not shipped, into Data/raw/, and checks their md5.
#   bihar_panel_v1.dta     Bihar Firm Survey panel, Harvard Dataverse doi:10.7910/DVN/3N6BI0,
#                          version 1 (file Bihar_panel.dta, original Stata format), CC0 1.0
#   gadm36_ind_{1,2}_sf.rds  GADM 3.6 boundaries for India, levels 1 (states) and 2 (districts),
#                          R sf format, for Fig. 1. GADM data are free for academic and other
#                          non-commercial use; redistribution needs GADM's permission
#                          (https://gadm.org/license.html), so they are not part of this repository.
# A file already present with the right md5 is not downloaded again. Run by run_all.R.
options(timeout = max(900, getOption("timeout")))
files <- list(
  list(dest = "bihar_panel_v1.dta", md5 = "6cc479820afdc4a6e4074f213dc7a9c7",
       url = "https://dataverse.harvard.edu/api/access/datafile/5790977?format=original"),
  list(dest = "gadm36_ind_1_sf.rds", md5 = "3ee0451fd3db3827d13a6e139ebb0669",
       url = "https://geodata.ucdavis.edu/gadm/gadm3.6/Rsf/gadm36_IND_1_sf.rds"),
  list(dest = "gadm36_ind_2_sf.rds", md5 = "f28c0a644996d16b7223ed241065fc53",
       url = "https://geodata.ucdavis.edu/gadm/gadm3.6/Rsf/gadm36_IND_2_sf.rds"))
dir.create(file.path("Data", "raw"), showWarnings = FALSE, recursive = TRUE)
for (f in files) {
  dest <- file.path("Data", "raw", f$dest)
  if (!file.exists(dest)) {
    message("Downloading ", f$url)
    utils::download.file(f$url, dest, mode = "wb", quiet = TRUE)
  }
  if (unname(tools::md5sum(dest)) != f$md5) stop(dest, " does not match the expected file (md5 ", f$md5, ")")
}
