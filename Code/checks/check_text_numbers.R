# Recomputes the numbers quoted in the paper's text and figure labels, for comparison with the
# published values (sample sizes, shares, quantiles, Table 3 rows, Fig. 7 and 8 values, AMCE intervals).
# Reads Data/processed/workspace.RData, which run_all.R saves after Code/03; uses only objects
# that Code/02_make_figures_and_tables.R builds. Prints to the console; writes no files.
# Usage, from the archive root after run_all.R: Rscript Code/checks/check_text_numbers.R
source("renv/activate.R")
suppressPackageStartupMessages({library(dplyr); library(tidyr)})
load("Data/processed/workspace.RData")
w <- bihar_df %>% filter(q_1 == 1)
pc <- function(x) sprintf("%.1f%%", 100 * x)

cat("== Sample\n"); cat("N complete:", nrow(w), "\n")
print(table(w$gridognone)); print(round(100 * prop.table(table(w$gridognone)), 1))
cat("q_44 == 1 (uses grid at all):", sum(w$q_44 == 1, na.rm = TRUE), "\n")
cat("cross-tab primary source group vs q_44:\n"); print(table(w$gridognone, w$q_44, useNA = "ifany"))

cat("\n== Fig 4 left: primary source shares\n")
print(round(100 * prop.table(table(w$q_43_1)), 1))
cat("\n== Fig 4 right: reasons for no grid (non-grid firms)\n")
ng <- w %>% filter(gridognone != "Grid")
cat("N non-grid:", nrow(ng), "\n")
for (k in 1:9) {
  v <- paste0("q_44_1_", k)
  if (v %in% names(ng)) cat(k, pc(sum(ng[[v]] == 1, na.rm = TRUE) / nrow(ng)), "\n")
}

cat("\n== Fig 5 N (grouped)\n")
g <- w %>% mutate(group = case_when(q_44_1_1 == 1 ~ "Cannot afford", q_44_1_2 == 1 ~ "Don't need",
                                    q_44_1_3 == 1 ~ "Can't get", gridognone == "Grid" ~ "Connected"))
print(table(g$group, useNA = "ifany")); cat("N non-missing group:", sum(!is.na(g$group)), "\n")

cat("\n== Fig 3 / text: quantiles\n")
cat("assets p75:", quantile(w$q_35, .75, na.rm = TRUE), " share assets < 50000:", pc(mean(w$q_35 < 50000, na.rm = TRUE)), "\n")
cat("profits p75:", quantile(w$q_39, .75, na.rm = TRUE), " median:", median(w$q_39, na.rm = TRUE), "\n")
cat("daily Wh all firms: p75 =", quantile(consumption$`Daily Wh`, .75), " share < 1000 Wh:", pc(mean(consumption$`Daily Wh` < 1000)), "\n")
gc <- consumption %>% filter(grid == "Grid-connected")
cat("daily Wh grid-connected: p75 =", quantile(gc$`Daily Wh`, .75), " share < 2000 Wh:", pc(mean(gc$`Daily Wh` < 2000)),
    " share < 1000 Wh:", pc(mean(gc$`Daily Wh` < 1000)), "\n")
cat("full-time staff: share with zero:", pc(mean(is.na(w$q_31_1) | w$q_31_1 == 0)), "\n")

cat("\n== Table 3 (daily Wh by service; groups by primary source)\n")
srv <- left_join(apps_num, apps_hours) %>% mutate(dailywh = watts * number * hours) %>%
  group_by(grid, instanceID, service) %>% summarise(dailywh = sum(dailywh, na.rm = TRUE), .groups = "drop") %>%
  pivot_wider(names_from = service, values_from = dailywh)
for (s in c("Light", "Phone", "Fans", "IT", "Fridge", "Mechanical", "Thermal", "Other")) {
  a <- srv[[s]][srv$grid == 0]; b <- srv[[s]][srv$grid == 1]
  cat(sprintf("%-10s others %5.0f (%5.0f)  grid %5.0f (%5.0f)  diff %5.0f  se %4.0f  n=%d/%d\n", s, mean(a), sd(a), mean(b), sd(b),
              mean(b) - mean(a), sqrt(var(a) / length(a) + var(b) / length(b)), length(a), length(b)))
}

cat("\n== Fig 7: grid quality means (grid-connected)\n")
gq <- w %>% filter(gridognone == "Grid")
cat("hours", round(mean(gq$q_44_3), 2), " blackout days", round(mean(gq$q_44_5), 2), " volt days", round(mean(gq$q_44_7), 2), " n", nrow(gq), "\n")

cat("\n== Fig 8: problem severity (electrified firms)\n")
pr <- w %>% filter(gridognone != "None") %>% mutate(grp = ifelse(gridognone == "Grid", "Grid", "Other"))
cat("N by group:"); print(table(pr$grp))
for (v in paste0("q_49_4_", 1:7)) {
  t <- pr %>% filter(!is.na(.data[[v]])) %>% count(grp, val = .data[[v]]) %>% group_by(grp) %>% mutate(p = round(100 * n / sum(n)))
  cat(v, ":", paste(t$grp, t$val, t$p, sep = "/", collapse = "  "), "\n")
}

cat("\n== Fig 9: is supply affordable (q_49_1) / reliable (q_49_2) / adequate (q_49_3)\n")
for (v in c("q_49_1", "q_49_2", "q_49_3")) {
  t <- pr %>% filter(!is.na(.data[[v]])) %>% count(grp, val = .data[[v]]) %>% group_by(grp) %>% mutate(p = round(100 * n / sum(n)))
  cat(v, ":", paste(t$grp, t$val, t$p, sep = "/", collapse = "  "), "\n")
}

cat("\n== Fig 10: response to cheaper electricity (q_44 == 1)\n")
pd <- w %>% filter(q_44 == 1); cat("N:", nrow(pd), "\n")
for (v in c("q_49_5", "q_49_7", "q_49_8", "q_49_9")) cat(v, "yes:", pc(mean(pd[[v]] == 1, na.rm = TRUE)), " n=", sum(!is.na(pd[[v]])), "\n")

cat("\n== Fig 11: mean_se intervals are +-1 SE (caption says 95% CI)\n")
x <- ggplot2::mean_se(c(1, 2, 3)); cat("mean_se(1,2,3): ", unlist(x), " -> half-width = 1 SE\n")
f11 <- pd %>% left_join(consumption %>% select(instanceID, `Daily Wh`), by = "instanceID") %>%
  select(assets = q_35, wh = `Daily Wh`, q_49_5, q_49_7, q_49_8, q_49_9) %>%
  pivot_longer(c(q_49_5, q_49_7, q_49_8, q_49_9), names_to = "q", values_to = "resp") %>% filter(!is.na(resp)) %>%
  pivot_longer(c(assets, wh), names_to = "var") %>% group_by(var, q, resp) %>%
  summarise(n = sum(!is.na(value)), mean = mean(value, na.rm = TRUE), se = sd(value, na.rm = TRUE) / sqrt(n), .groups = "drop") %>%
  mutate(lo1 = mean - se, hi1 = mean + se, lo95 = mean - 1.96 * se, hi95 = mean + 1.96 * se)
print(as.data.frame(f11), digits = 5)
cat("Yes/No intervals overlap, by panel and question:\n")
ov <- f11 %>% group_by(var, q) %>% summarise(overlap95 = max(lo95) <= min(hi95), overlap1se = max(lo1) <= min(hi1), .groups = "drop")
print(as.data.frame(ov))

cat("\n== Heterogeneous-effects group counts\n")
print(table(heteffects$grid) / 4); print(table(heteffects$distinctsrvs) / 4); print(table(heteffects$category) / 4)

cat("\n== Conjoint design checks\n")
chk <- conjoint_df %>% group_by(entid, set) %>% summarise(s = sum(taken), n = n(), .groups = "drop")
cat("choice sets:", nrow(chk), " with exactly one option taken:", sum(chk$s == 1 & chk$n == 2), "\n")
for (a in c("a_avail", "b_black", "c_volfl", "d_apps", "e_srcs", "f_cost")) {
  cat(a, ":", paste(names(table(conjoint_df[[a]])), table(conjoint_df[[a]]), sep = "=", collapse = "  "), "\n")
}
cat("cost levels chi-square vs uniform: p =", signif(chisq.test(table(conjoint_df$f_cost))$p.value, 3), "\n")
cat("mean of taken:", mean(conjoint_df$taken), "\n")
cat("\n== AMCE intervals quoted in the text (estimate +- 1.96 SE, percentage points)\n")
s <- summary(conjoint_amce)$amce
for (i in seq_len(nrow(s))) cat(sprintf("%-8s %-35s %7.1f  [%6.1f, %6.1f]  p=%.3f\n", s$Attribute[i], s$Level[i],
  100 * s$Estimate[i], 100 * (s$Estimate[i] - 1.96 * s$`Std. Err`[i]), 100 * (s$Estimate[i] + 1.96 * s$`Std. Err`[i]), s$`Pr(>|z|)`[i]))
