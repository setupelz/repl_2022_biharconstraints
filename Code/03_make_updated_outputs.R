# As-published and updated versions of Table 3 and Fig. 11 (REPLICATION.md).
# Uses objects built by Code/02_make_figures_and_tables.R (bihar_df, apps_num, apps_hours,
# consumption); run_all.R runs it in the same session after 02.
# Table 3 has no generating script in the archive. The published values reproduce exactly when
#   firms are grouped by q_44 ("uses grid electricity", 278 / 418 firms); the published header
#   gives the primary-source group sizes (283 / 413).
#   table3_electricity_use_as_published.tex: q_44 grouping with the published header.
#   table3_electricity_use_updated.tex: q_44 grouping with the true group sizes.
#   Data/processed/unused/table3_electricity_use_by_primary_source.tex: grouping by primary source
#   (283 / 413), which the figures use, for reference (not in the paper).
# Fig. 11: Code/02 draws mean_se (mean +- 1 SE); the caption says 95% confidence intervals.
#   fig11_price_drop_response_assets_as_published.png: +- 1 SE (the same file Code/02 writes).
#   fig11_price_drop_response_assets_updated.png: +- 1.96 SE.
suppressPackageStartupMessages({library(dplyr); library(tidyr); library(ggplot2); library(patchwork)})
stopifnot(exists("bihar_df"), exists("apps_num"), exists("apps_hours"), exists("consumption"))
srvs <- c("Light", "Phone", "Fans", "IT", "Fridge", "Mechanical", "Thermal", "Other")
w <- left_join(apps_num, apps_hours, by = c("instanceID", "grid", "name", "label", "service", "watts")) %>%
  mutate(dailywh = watts * number * hours) %>% group_by(instanceID, service) %>%
  summarise(dailywh = sum(dailywh, na.rm = TRUE), .groups = "drop") %>%
  pivot_wider(names_from = service, values_from = dailywh) %>%
  left_join(bihar_df %>% filter(q_1 == 1) %>% transmute(instanceID, q44 = q_44, prim = as.numeric(gridognone == "Grid")),
            by = "instanceID")
tab3 <- function(g, n0, n1, file) {
  rows <- sapply(srvs, function(s) {
    a <- w[[s]][g == 0]; b <- w[[s]][g == 1]
    sprintf("%s & %.0f & %.0f & %.0f & %.0f & %.0f & %.0f\\\\", s, mean(a), sd(a), mean(b), sd(b), mean(b) - mean(a),
            sqrt(var(a) / length(a) + var(b) / length(b)))
  })
  hdr <- c("\\begin{tabular}[t]{lrrrrrr}", "\\toprule",
           sprintf("\\multicolumn{1}{c}{ } & \\multicolumn{2}{c}{All others (N=%d)} & \\multicolumn{2}{c}{Grid-connected (N=%d)} & \\multicolumn{1}{c}{    } & \\multicolumn{1}{c}{    } \\\\", n0, n1),
           "\\cmidrule(l{3pt}r{3pt}){2-3} \\cmidrule(l{3pt}r{3pt}){4-5}",
           "  & Mean & Std. Dev. & Mean  & Std. Dev.  & Diff. in Means & Std. Error\\\\", "\\midrule")
  writeLines(c(hdr, rows, "\\bottomrule", "\\end{tabular}"), file)
  cat("wrote", file, "\n")
}
tab3(w$q44, 283, 413, "Manuscript/Tables/table3_electricity_use_as_published.tex")
tab3(w$q44, sum(w$q44 == 0), sum(w$q44 == 1), "Manuscript/Tables/table3_electricity_use_updated.tex")
tab3(w$prim, sum(w$prim == 0), sum(w$prim == 1), "Data/processed/unused/table3_electricity_use_by_primary_source.tex")

fig11 <- function(mult) {
  d <- bihar_df %>% filter(q_1 == 1, q_44 == 1) %>% left_join(consumption, by = "instanceID") %>%
    select(assets = q_35, `Daily Wh`, q_49_5, q_49_7, q_49_8, q_49_9) %>%
    rename("Hire employees" = q_49_5, "Buy machines" = q_49_7, "Buy appliances" = q_49_8, "Borrow to invest" = q_49_9) %>%
    pivot_longer(-c(assets, `Daily Wh`)) %>% mutate(value = case_when(value == 0 ~ "No", value == 1 ~ "Yes")) %>% na.omit()
  p <- function(y, lab) ggplot(d, aes(name, .data[[y]], colour = value)) +
    stat_summary(fun.data = mean_se, fun.args = list(mult = mult), geom = "errorbar", width = 0.1) +
    stat_summary(fun.data = mean_se, fun.args = list(mult = mult), geom = "point") +
    theme_bw() + labs(x = NULL, y = lab, colour = "Response")
  p("assets", "Total assets (Rupees)") / p("Daily Wh", "Estimated daily electricity consumption (Wh)") +
    plot_layout(guides = "collect") & theme(legend.position = "top")
}
ggsave("Manuscript/Figures/fig11_price_drop_response_assets_as_published.png", fig11(1), width = 5, height = 6)
ggsave("Manuscript/Figures/fig11_price_drop_response_assets_updated.png", fig11(1.96), width = 5, height = 6)
cat("wrote Fig. 11 as_published (+-1 SE) and updated (+-1.96 SE)\n")
