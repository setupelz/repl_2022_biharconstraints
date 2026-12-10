# Main analysis of the paper (the 2021 script), with the input and path changes listed in REPLICATION.md.
# Reads Data/processed/bihar_panel_deidentified.dta, Data/raw/gadm36_ind_{1,2}_sf.rds,
# Data/raw/sampling_district_targets.csv and Data/raw/appliance_wattages.csv.
# Writes Manuscript/Figures/fig1 to fig14 and figA1 to figA11 (.png; SI Figs. A10 and A12 are
# fig13 and fig14), Manuscript/Tables/table1_appliance_utilisation.csv (the values of Table 1) and
# two summaries not in the paper to Data/processed/unused/.
# Run by run_all.R; Fig. 1 fetches OpenStreetMap tiles at run time.

# Metadata ---------------------------------------------------------------------
# title: "Productive electricity use, supply quality constraints and supply 
#         preferences in emerging economies: Evidence from micro and small 
#         enterprises in Bihar, India"
# author: "Setu Pelz, Michael Aklin, Johannes Urpelainen"

# Load necessary packages ------------------------------------------------------

# 2026 archive: pacman::p_load replaced by library(), so that a missing package
# stops the run instead of installing the latest CRAN version mid-run. Versions
# are pinned in renv.lock. ggspatial's annotation_map_tile() also needs
# prettymapr and rosm installed.

# Tidyverse
library(tidyr); library(dplyr); library(purrr); library(ggplot2); library(patchwork)
library(readxl); library(stringr); library(lubridate); library(forcats); library(ggExtra)

# Misc
library(here); library(splitstackshape); library(modelsummary); library(cjoint)
library(randomizr); library(dbarts)

# Spatial
library(sf); library(mapview); library(ggspatial)

# Load data -----------------------------------------------------------------------
# 2026 archive: the 2021 code read the raw wave-1 delivery
# (Data/Main Survey/Main Data/Bihar Firm Survey_Main Data_Shared_21st March.xlsx),
# which holds interviewer names and addresses. It now reads wave 1 of the
# de-identified panel (Data/processed/bihar_panel_deidentified.dta). The wave-2 appliance columns
# q_54_<k> are dropped because matches("q_54_2") below would pick them up. Every
# output is identical on this file.
bihar_df <- haven::zap_labels(haven::read_dta(here::here("Data", "processed", "bihar_panel_deidentified.dta"))) %>%
  filter(wave == 0) %>%
  select(-matches("^q_54_[0-9]+$")) %>%
  mutate(across(where(is.character), ~ ifelse(. == "", NA, .)))

bihar_sf <- readRDS(here::here("Data", "raw", "gadm36_ind_2_sf.rds")) %>% 
  filter(NAME_1 == "Bihar") %>% 
  select(District = NAME_2) %>% 
  mutate(District = str_to_title(District))

bihar_state_sf <- readRDS(here::here("Data", "raw", "gadm36_ind_1_sf.rds")) %>% 
  filter(NAME_1 == "Bihar")

# 2026 archive: the 2021 code summed the planned firms per district from the
# sampling plan (Data/Sampling/Bihar_firm survye (2).xls, sheets 2 and 3), which
# names the sampled villages. The district totals are now read from
# Data/raw/sampling_district_targets.csv (Code/provenance/build_sampling_targets.R).
bihar_sampling_sf <- readr::read_csv(here::here("Data", "raw", "sampling_district_targets.csv"),
                                     show_col_types = FALSE)

bihar_sampling_sf <- left_join(bihar_sampling_sf, bihar_sf, by = "District")

ent_type <- data.frame(stringsAsFactors=FALSE,
                       q_29 = c(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
                                16, 17, 18, 19, 20, 21, 22, 23, 24, 25),
                       type = c("Food:Groceries",
                                "Food:Fruits",
                                "Food:Sweets",
                                "Retail:Clothes",
                                "Retail:Electronics",
                                "Retail:Agricultural",
                                "Retail:Medical",
                                "Digital:MobileRepair",
                                "Digital:CyberCafé",
                                "Digital:Photostudio",
                                "Trades:Tailoring", 
                                "Trades:Beauty",
                                "Trades:Carpentry", 
                                "Trades:CycleRepair",
                                "Trades:CarBikeRepair",
                                "Health:ClinicVet",
                                "Agri:Mill",
                                "Misc:Warehouse", 
                                "Agri:ColdStorage",
                                "Agri:MilkChilling", 
                                "Misc:Betelkiosk",
                                "Digital:Printing",
                                "Food:Vegetables",
                                "Misc:Other",
                                "Retail:BuildMaterials")) %>% 
  mutate(category = str_extract(type, pattern = "^.*(?=(:))"))

# Electricity source labels
elec_src <- data.frame(stringsAsFactors=FALSE,
                       q_43_1 = c("1", "2", "3", "4", "5", "6"),
                       elec = c("Grid", "SHS","Microgrid","Generator", "None",
                                "Other"))

# Reasons for not using the grid labels
nogridreason <- data.frame(stringsAsFactors=FALSE,
                           q_44_1 = c(1, 2, 3, 4, 5, 6, 7, 8, 9),
                           reason = c("Cannot afford", "Don't need", "Can't get", 
                                      "Unreliable", "Voltage fluctuation", 
                                      "Inadequate power", "Don't know how", 
                                      "Too far", "Other"))

# Energy services and appliances
apptable <- readr::read_csv(here::here("Data", "raw", "appliance_wattages.csv"))

# Uniform grid, off-grid and not electrified designation
bihar_df <- bihar_df %>% 
  mutate(q_43_1 = ifelse(is.na(q_43_1), q_43, q_43_1),
         gridognone = case_when(q_43_1 == 1 ~ "Grid",
                                 q_43_1 == 5 ~ "None",
                                 TRUE ~ "Offgrid"))

# Research Design --------------------------------------------------------------

# Sampling map
bihar_sampled <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(District = q_7) %>% 
  mutate(District = str_to_title(District)) %>% 
  dplyr::count(District, name = "Sampled") %>% 
  right_join(bihar_sampling_sf) %>% 
  mutate(perc_sampled = round(Sampled / n, 2) * 100) %>% 
  st_sf()

ggplot(bihar_sampled, aes(fill = perc_sampled)) +
  annotation_map_tile(zoom = 8) +
  geom_sf(aes(geometry = geometry), data = bihar_sf, inherit.aes = F, alpha = 0.3, lwd = 1) +
  geom_sf(aes(geometry = geometry), alpha = 0.3) +
  scale_fill_viridis_c(limits = c(0,100), breaks = seq(0,100,20)) +
  labs(fill = "% Sampled") +
  theme_bw()

ggsave(filename = here("Manuscript", "Figures", "fig1_sampling_map.png"),
       width = 6, height = 6*0.618)

# Enterprise types
bihar_df %>% 
  left_join(ent_type) %>% 
  filter(q_1 == 1) %>% 
  count(type) %>% 
  left_join(ent_type) %>% 
  ggplot(aes(type, n, fill = fct_rev(category), label = n)) +
  geom_col() +
  geom_label(show.legend = F) +
  scale_fill_brewer(type = "qual", palette = 2) +
  coord_flip() +
  labs(x = NULL,
       y = "Count",
       fill = "Category") +
  theme_bw()

ggsave(filename = here("Manuscript", "Figures", "fig2_enterprise_types.png"),
       width = 6, height = 6*0.618)

# Electricity use among grid- and all other MSEs -------------------------------

# Primary electricity source
a <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  left_join(elec_src) %>% 
  mutate(elec = factor(elec, 
                       levels = c("Grid", "Microgrid","Generator", "SHS",
                                  "Other", "None"))) %>% 
  dplyr::count(elec) %>% 
  mutate(pct = n / sum(n)) %>% 
  ggplot(aes(elec, pct, label = scales::percent(pct, accuracy = 1))) +
  geom_col() +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  geom_label() +
  coord_flip() +
  labs(x = NULL,
       y = NULL,
       subtitle = "Primary source of electricity (N = 696)") + 
  theme_bw()

# Reason for no grid connection
b <- bihar_df %>% 
  filter(q_1 == 1, gridognone != "Grid") %>% 
  select(q_44_1) %>% 
  splitstackshape::cSplit_e("q_44_1", sep = " ", drop = T) %>% 
  summarise_all(~(sum( . == 1, na.rm = T)/n())) %>% 
  pivot_longer(cols = everything()) %>% 
  transmute(q_44_1 = as.double(str_extract(name, pattern = "(\\d+)(?!.*\\d)")),
            pct = value) %>% 
  left_join(nogridreason) %>% 
  mutate(reason = factor(reason, 
                         levels = c("Cannot afford", "Don't need", "Can't get", 
                                    "Unreliable", "Voltage fluctuation", 
                                    "Inadequate power", "Don't know how", 
                                    "Too far", "Other"))) %>% 
  ggplot(aes(reason, pct, label = scales::percent(pct, accuracy = 1))) +
  geom_col() +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  geom_label() +
  coord_flip() +
  labs(x = NULL,
       y = NULL,
       subtitle = "Reasons for no grid connection (N = 283)") + 
  theme_bw()

a + b + plot_layout(nrow = 1)

ggsave(filename = here("Manuscript", "Figures", "fig4_sources_nongrid_reasons.png"),
       width = 8, height = 6*0.618)

# Comparing grid and all other MSE profits, assets and electricity consumption
apps_num <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(grid = as.numeric(gridognone == "Grid")) %>% 
  select(instanceID, grid, matches("q_54_2")) %>% 
  pivot_longer(cols = -c(instanceID, grid), values_to = "number") %>% 
  mutate(name = as.double(str_extract(name, pattern = "([^_]*$)"))) %>% 
  left_join(apptable)

# Appliance ownership
apps_num %>% 
  mutate(own = as.numeric(number > 0)
         ) %>% 
  group_by(label) %>% 
  summarise(Observations = length(unique(instanceID)),
            FirmsOwning = sum(own, na.rm = T)) %>% 
  mutate(prop = scales::percent(FirmsOwning / Observations, accuracy = 1)) %>% 
  arrange(desc(FirmsOwning)) %>% 
  write.csv(here::here("Data", "processed", "unused", "appliance_ownership.csv"))

# Engineering estimation of electricity consumption
apps_hours <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(grid = as.numeric(gridognone == "Grid")) %>% 
  select(instanceID, grid, matches("q_54_4")) %>% 
  pivot_longer(cols = -c(instanceID, grid), values_to = "hours") %>% 
  mutate(name = as.double(str_extract(name, pattern = "([^_]*$)"))) %>% 
  left_join(apptable)

consumption <- left_join(apps_num, apps_hours)

consumption <- consumption %>% 
  mutate(dailywh = watts*number*hours) %>% 
  group_by(grid, instanceID, service) %>% 
  summarise(dailywh = sum(dailywh, na.rm = T)) %>% 
  pivot_wider(names_from = service, values_from = dailywh) %>% 
  ungroup() %>% 
  mutate(grid = ifelse(grid == 1, "Grid-connected", "All others")) %>% 
  select(instanceID, grid, c("Light", "Phone", "Fans",  "IT", "Fridge", "Mechanical",
                 "Thermal", "Other")) %>% 
  transmute(instanceID, grid,
            "Daily Wh" = select(.,"Light", "Phone", "Fans",  "IT", "Fridge", "Mechanical",
                        "Thermal", "Other") %>% rowSums(.))

# Overview of firm assets, profits, employe salary and electricity consumption
a <- bihar_df %>%
  filter(q_1 == 1) %>%  
  select("Total Assets" = q_35) %>% 
  ggplot(aes(`Total Assets`)) +
  geom_histogram(aes(y = stat(width*density)), bins = 100) +
  geom_step(stat = "ecdf") +
  coord_cartesian(xlim = c(0,200000)) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(x = "Total Assets in Indian Rupees",
       y = "Cumulative Probability") +
  theme_bw()

b <- bihar_df %>%
  filter(q_1 == 1) %>%  
  select("Total Profits" = q_39) %>% 
  ggplot(aes(`Total Profits`)) +
  geom_histogram(aes(y = stat(width*density)), bins = 100) +
  geom_step(stat = "ecdf") +
  coord_cartesian(xlim = c(0,40000)) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(x = "Monthly Profits in Indian Rupees",
       y = "Cumulative Probability") +
  theme_bw() 

c <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(q_31_1 = ifelse(is.na(q_31_1),0,q_31_1),
         q_31_4 = ifelse(is.na(q_31_4),0,q_31_4),
         ft_totalsalaries = q_31_1 * q_31_4) %>% 
  select("Full-time Employee Salaries" = ft_totalsalaries) %>% 
  ggplot(aes(`Full-time Employee Salaries`)) +
  geom_histogram(aes(y = stat(width*density)), bins = 100) +
  geom_step(stat = "ecdf") +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  coord_cartesian(xlim = c(0,40000)) +
  labs(x = "Monthly Employee Salaries in Indian Rupees",
       y = "Cumulative Probability") +
  theme_bw() 

d <- consumption %>%
  ggplot(aes(`Daily Wh`)) +
  geom_histogram(aes(y = stat(width*density)), bins = 500) +
  geom_step(stat = "ecdf") +
  coord_cartesian(xlim = c(0,5000)) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(x = "Estimated daily electricity consumption (Wh)",
       y = "Cumulative Probability") +
  theme_bw()

ggsave(wrap_plots(a,b,c,d),
       filename = here("Manuscript", "Figures", "fig3_enterprise_wealth.png"),
       width = 8, height = 6)

# Overview of firm assets, electricity consumption and category, highlighting 
# those with top 3 reasons for no grid connection
a <- bihar_df %>%
  mutate(group = case_when(
    q_44_1_1 == 1 ~ "Cannot afford",
    q_44_1_2 == 1 ~ "Don't need",
    q_44_1_3 == 1 ~ "Can't get",
    gridognone == "Grid" ~ "Connected"),
    group = factor(group, levels = c("Connected", "Can't get", "Don't need",
                                     "Cannot afford"))
  ) %>% 
  filter(q_1 == 1, !is.na(group)) %>% 
  select("Total Assets" = q_35, group) %>% 
  ggplot(aes(`Total Assets`, colour = group, fill = group)) +
  geom_line(stat = "ecdf", show.legend = F) +
  coord_cartesian(xlim = c(0,200000)) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(x = "Total Assets in Indian Rupees",
       y = "Cumulative Probability",
       colour = "Group") +
  theme_bw() +
  theme(legend.position = "top")

b <- consumption %>%
  left_join(bihar_df %>% select(instanceID, gridognone, q_44_1_1:q_44_1_3)) %>% 
  mutate(group = case_when(
    q_44_1_1 == 1 ~ "Cannot afford",
    q_44_1_2 == 1 ~ "Don't need",
    q_44_1_3 == 1 ~ "Can't get",
    gridognone == "Grid" ~ "Connected"),
    group = factor(group, levels = c("Connected", "Can't get", "Don't need",
                                     "Cannot afford"))
  ) %>% 
  filter(!is.na(group)) %>%
  ggplot(aes(`Daily Wh`, colour = group, fill = group)) +
  geom_line(stat = "ecdf", show.legend = F) +
  coord_cartesian(xlim = c(0,5000)) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(x = "Estimated daily electricity consumption (Wh)",
       y = "Cumulative Probability",
       colour = "Group") +
  theme_bw() +
  theme(legend.position = "top")

c <- bihar_df %>%
  left_join(ent_type) %>% 
  mutate(group = case_when(
    q_44_1_1 == 1 ~ "Cannot afford",
    q_44_1_2 == 1 ~ "Don't need",
    q_44_1_3 == 1 ~ "Can't get",
    gridognone == "Grid" ~ "Connected"),
    group = factor(group, levels = c("Connected", "Can't get", "Don't need",
                                     "Cannot afford"))
  ) %>% 
  filter(q_1 == 1, !is.na(group)) %>% 
  ggplot(aes(category, fill = group)) +
  geom_bar() +
  labs(x = NULL, y = "Total firms", fill = "Group", colour = "Group") +
  theme_bw() +
  theme(legend.position = "top")

d <- bihar_df %>%
  mutate(group = case_when(
    q_44_1_1 == 1 ~ "Cannot afford",
    q_44_1_2 == 1 ~ "Don't need",
    q_44_1_3 == 1 ~ "Can't get",
    gridognone == "Grid" ~ "Connected"),
    group = factor(group, levels = c("Connected", "Can't get", "Don't need",
                                     "Cannot afford"))
  ) %>% 
  filter(q_1 == 1, !is.na(group)) %>% 
  transmute(rural = ifelse(strtrim(q_10,1) == 8, "Rural", "Urban"),
            group = group) %>% 
  ggplot(aes(rural, fill = group)) +
  geom_bar() +
  labs(x = NULL, y = "Total firms", fill = "Group", colour = "Group") +
  theme_bw() +
  theme(legend.position = "top")

ggsave(wrap_plots(a,b,c,d) + plot_layout(guides = "collect") & theme(legend.position = "top"),
       filename = here("Manuscript", "Figures", "fig5_grid_vs_nongrid.png"),
       width = 8, height = 6)

# Comparing grid and all other MSE energy services
left_join(apps_num, apps_hours) %>% 
  mutate(dailywh = watts*number*hours) %>% 
  group_by(grid, instanceID, service) %>% 
  summarise(dailywh = sum(dailywh, na.rm = T)) %>% 
  pivot_wider(names_from = service, values_from = dailywh) %>% 
  ungroup() %>% 
  mutate(grid = ifelse(grid == 1, "Grid-connected", "All others")) %>% 
  select(instanceID, grid, c("Light", "Phone", "Fans",  "IT", "Fridge", "Mechanical",
                             "Thermal", "Other")) %>% 
  transmute(grid = grid,
            across(c(Light:Thermal), ~ifelse(.>0,1,0))
  ) %>% 
  pivot_longer(cols = c(Light:Thermal), names_to = "srv", values_to = "use") %>% 
  group_by(grid, srv) %>% 
  summarise(use = mean(use)) %>% 
  mutate(srv = factor(srv, levels = c("Light", "Phone", "Fans",  "IT", "Fridge", "Mechanical",
                                      "Thermal"))
  ) %>% 
  ggplot(aes(srv, use, fill = fct_rev(grid))) +
  geom_col(position = position_dodge2()) +
  geom_label(aes(label = scales::percent(use, accuracy = 1)),
             position = position_dodge2(width = 0.9),
             show.legend = F) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(x = NULL,
       y = "Proportion of firms",
       fill = "Category") +
  theme(legend.position = "top")

ggsave(filename = here("Manuscript", "Figures", "fig6_grid_offgrid_services.png"),
       width = 6, height = 6*0.618)

# Appliance and energy service utilization summary tables (appendices)
apps <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(instanceID, grid = q_44, matches("q_54_2")) %>% 
  pivot_longer(cols = -c(instanceID, grid)) %>% 
  mutate(name = as.double(str_extract(name, pattern = "([^_]*$)"))) %>% 
  left_join(apptable)

apps_summary <- apps %>%
  mutate(value = ifelse(is.na(value),0,value)) %>% 
  group_by(instanceID, grid, service, label) %>% 
  summarise(value = ifelse(mean(value > 0),1,0)) %>% 
  mutate(grid = ifelse(grid == 1, "Grid", "Others")) %>% 
  ungroup() %>% 
  group_by(service) %>% 
  pivot_wider(names_from = label, values_from = value)

apps_summary <- datasummary(service * (Light_Incand+Light_CFL+Light_LED+Light_Tube+
                                         Mobile+Radio+Fan_Table+Fan_Ceiling+AirCooler+
                                         AC+MusicSystem+Laptop_PC+TV+Fridge+
                                         WashingMachine+WaterPump+Grinder_Mixer+
                                         AirCompressor+Mill_FlourOil+`MechanicalDevice_>1kW`+
                                         Stove+Iron_Clothes+Iron_Soldering+Iron_Welding+
                                         HotAirGun+Laminator+`ThermalDevice_>1kW`+Inverter+
                                         Other+Printer+Scale) ~ grid * (mean + SD),
                            data = apps_summary, sparse_header = T, output = "data.frame") %>% 
  filter(`Grid mean` != "")

readr::write_csv(apps_summary, here::here("Manuscript", "Tables", "table1_appliance_utilisation.csv"))

apps_summary <- apps %>%
  mutate(value = ifelse(is.na(value),0,value)) %>% 
  group_by(instanceID, grid, service) %>% 
  summarise(value = ifelse(mean(value > 0),1,0)) %>% 
  mutate(grid = ifelse(grid == 1, "Grid", "Others")) %>% 
  ungroup() %>% 
  group_by(service) %>% 
  pivot_wider(names_from = service, values_from = value)

apps_summary <- datasummary(Light + Phone + Fans + IT + Fridge +  Mechanical +
                              Thermal + Other ~ grid * (mean + SD),
                            data = apps_summary, sparse_header = T, output = "data.frame") %>% 
  filter(`Grid mean` != "")

readr::write_csv(apps_summary, here::here("Data", "processed", "unused", "service_utilisation.csv"))

# Electricity as a growth constraint -------------------------------------------

# Severity of firm problems (among electrified firms)
bihar_df %>% 
  filter(q_1 == 1, gridognone != "None") %>% 
  transmute("Timely payment" = q_49_4_1,
         "Good employees" = q_49_4_2,
         "Affordable materials" = q_49_4_3,
         "Good equipment" = q_49_4_4,
         "Affordable credit" = q_49_4_5,
         "Corrupt bureaucrats" = q_49_4_6,
         "Reliable electricity" = q_49_4_7,
         q_44 = ifelse(gridognone == "Grid", "Grid MSEs", "All other electrified MSEs")) %>% 
  pivot_longer(-q_44) %>% 
  mutate(value = case_when(
    value == 0 ~ "None",
    value == 1 ~ "Minor",
    value == 2 ~ "Major"
  )) %>% 
  na.omit() %>% 
  group_by(q_44, name) %>% 
  count(value = factor(value)) %>% 
  mutate(pct = n / sum(n)) %>% 
  ggplot(aes(name, pct, fill = value, 
             label = scales::percent(pct, accuracy = 1))) +
  geom_col() +
  geom_text(position = position_stack(vjust = 0.5), show.legend = F, size = 3) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  scale_fill_manual(values = c("#e41a1c","#bebada", "#4daf4a"),
                    guide = guide_legend(reverse = T)) +
  labs(fill = "Problem:",
       x = NULL,
       y = "Percentage of firms") +
  theme_bw() +
  coord_flip() +
  facet_wrap(~q_44, nrow = 2) +
  theme(legend.position = "top")

ggsave(filename = here("Manuscript", "Figures", "fig8_firm_problems.png"),
       width = 5, height = 6)

# Grid electricity quality
a <- bihar_df %>% 
  filter(q_1 == 1, gridognone == "Grid") %>% 
  select(availability = q_44_3) %>% 
  ggplot(aes(availability)) +
  geom_density() +
  geom_vline(aes(xintercept = mean(availability)), linetype = 2) +
  geom_label(aes(x = mean(availability), y = 0.175, 
                 label = paste0("Mean = ",round(mean(availability),1)))) +
  scale_x_continuous(breaks = seq(0,24,2)) +
  labs(x = "Hours available per day",
       y = "Density") +
  theme_bw()

b <- bihar_df %>% 
  filter(q_1 == 1, gridognone == "Grid") %>% 
  select("Days with blackouts (past month)" = q_44_5) %>% 
  pivot_longer(everything()) %>% 
  ggplot(aes(value)) +
  geom_density() +
  geom_vline(aes(xintercept = mean(value)), linetype = 2) +
  geom_label(aes(x = mean(value), y = 0.5, 
                 label = paste0("Mean = ",round(mean(value),1))), hjust = 0) +
  facet_wrap(~name) +
  scale_x_continuous(breaks = seq(0,14,2), limits = c(0,10)) +
  labs(x = "Days per month",
       y = "Density") +
  theme_bw()

c <- bihar_df %>% 
  filter(q_1 == 1, gridognone == "Grid") %>% 
  select("Days with voltage fluctuation (past month)" = q_44_7) %>% 
  pivot_longer(everything()) %>% 
  ggplot(aes(value)) +
  geom_density() +
  geom_vline(aes(xintercept = mean(value)), linetype = 2) +
  geom_label(aes(x = mean(value), y = 0.7, 
                 label = paste0("Mean = ",round(mean(value),1))), hjust = 0) +
  facet_wrap(~name) +
  scale_x_continuous(breaks = seq(0,14,2)) +
  labs(x = "Days per month",
       y = "Density") +
  theme_bw()

a/(b + c)

ggsave(filename = here("Manuscript", "Figures", "fig7_grid_quality.png"),
       width = 6, height = 6)

# Perception of affordability
bihar_df %>% 
  filter(q_1 == 1, gridognone != "None") %>% 
  mutate(gridognone = ifelse(gridognone == "Grid", "Grid MSEs",
                             "All other electrified MSEs")
  ) %>% 
  select(gridognone,
         Affordable = q_49_1,
         Reliable = q_49_2,
         Adequate = q_49_3) %>% 
  pivot_longer(cols = -gridognone) %>% 
  mutate(value = case_when(
    value == 0 ~ "No",
    value == 1 ~ "Yes")) %>% 
  na.omit() %>% 
  group_by(gridognone, name) %>% 
  count(value = factor(value)) %>% 
  mutate(pct = n / sum(n)) %>% 
  ggplot(aes(name, pct, fill = value, 
             label = scales::percent(pct, accuracy = 1))) +
  geom_col() +
  geom_text(position = position_stack(vjust = 0.5), show.legend = F, size = 3) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  scale_fill_manual(values = c("#e41a1c","#4daf4a"),
                    guide = guide_legend(reverse = T)) +
  labs(fill = "Is the supply... :",
       x = NULL,
       y = "Percentage of firms") +
  theme_bw() +
  coord_flip() +
  facet_wrap(~gridognone, nrow = 2) +
  theme(legend.position = "top")

ggsave(filename = here("Manuscript", "Figures", "fig9_supply_perception.png"),
       width = 5, height = 6)

# Response if electricity became cheaper
bihar_df %>% 
  filter(q_1 == 1, q_44 == 1) %>% 
  select("Hire employees" = q_49_5,
         "Buy machines" = q_49_7,
         "Buy appliances" = q_49_8,
         "Borrow to invest" = q_49_9) %>% 
  pivot_longer(everything()) %>% 
  mutate(value = case_when(
    value == 0 ~ "No",
    value == 1 ~ "Yes"
  )) %>% 
  na.omit() %>% 
  group_by(name) %>% 
  count(value = factor(value)) %>% 
  mutate(pct = n / sum(n)) %>% 
  ggplot(aes(name, pct, fill = value, 
             label = scales::percent(pct, accuracy = 1))) +
  geom_col() +
  geom_label(position = position_stack(vjust = 0.5), show.legend = F) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  scale_fill_manual(values = c("#e41a1c", "#4daf4a"),
                    guide = guide_legend(reverse = T)) +
  labs(fill = "Legend",
       x = NULL,
       y = "Percentage of firms") +
  theme_bw() +
  coord_flip()

ggsave(filename = here("Manuscript", "Figures", "fig10_price_drop_response.png"),
       width = 6, height = 6*0.618)

# Firm size and electricity consumption by response to cheaper electricity
a <- bihar_df %>% 
  filter(q_1 == 1, q_44 == 1) %>% 
  left_join(consumption) %>% 
  left_join(ent_type) %>% 
  select(assets = q_35, `Daily Wh`, category, q_49_5, q_49_7, q_49_8, q_49_9) %>% 
  rename("Hire employees" = q_49_5,
         "Buy machines" = q_49_7,
         "Buy appliances" = q_49_8,
         "Borrow to invest" = q_49_9) %>% 
  pivot_longer(-c(category, assets, `Daily Wh`)) %>% 
  mutate(value = case_when(
    value == 0 ~ "No",
    value == 1 ~ "Yes"
  )) %>% 
  na.omit() %>% 
  ggplot(aes(name, assets, colour = value)) +
  stat_summary(fun.data = mean_se,  
               geom = "errorbar", width = 0.1) +
  stat_summary(fun.data = mean_se,  
               geom = "point") +
  theme_bw() +
  labs(x = NULL, y = "Total assets (Rupees)", colour = "Response")

b <- bihar_df %>% 
  filter(q_1 == 1, q_44 == 1) %>% 
  left_join(consumption) %>% 
  left_join(ent_type) %>% 
  select(assets = q_35, `Daily Wh`, category, q_49_5, q_49_7, q_49_8, q_49_9) %>% 
  rename("Hire employees" = q_49_5,
         "Buy machines" = q_49_7,
         "Buy appliances" = q_49_8,
         "Borrow to invest" = q_49_9) %>% 
  pivot_longer(-c(category, assets, `Daily Wh`)) %>% 
  mutate(value = case_when(
    value == 0 ~ "No",
    value == 1 ~ "Yes"
  )) %>% 
  na.omit() %>% 
  ggplot(aes(name, `Daily Wh`, colour = value)) +
  stat_summary(fun.data = mean_se,  
               geom = "errorbar", width = 0.1) +
  stat_summary(fun.data = mean_se,  
               geom = "point") +
  theme_bw() +
  labs(x = NULL, y = "Estimated daily electricity consumption (Wh)", colour = "Response")

a/b + plot_layout(guides = "collect") & theme(legend.position = "top")

ggsave(filename = here("Manuscript", "Figures", "fig11_price_drop_response_assets_as_published.png"),
       width = 5, height = 6)

# Conjoint analysis ------------------------------------------------------------

# reshape dataframe
conjoint_df <- bihar_df %>% 
  left_join(ent_type) %>% 
  filter(q_1 == 1) %>% 
  select(entid = instanceID, category = category, matches("q_52"), matches("show")) %>% 
  pivot_longer(cols = -c(entid,category), names_pattern = "(.+)_(\\d+)", 
               names_to = c(".value", "set")) %>% 
  mutate(scen_a = as.numeric(q_52 == 0),
         scen_b = as.numeric(q_52 == 1)
  ) %>% 
  pivot_longer(cols = c(scen_a, scen_b)) %>% 
  transmute(
    entid = entid,
    category = category,
    set = set,
    a_avail = ifelse(name == "scen_a", scenario_cal_a_1_show, scenario_cal_b_1_show),
    b_black = ifelse(name == "scen_a", scenario_cal_a_2_show, scenario_cal_b_2_show),
    c_volfl = ifelse(name == "scen_a", scenario_cal_a_3_show, scenario_cal_b_3_show),
    d_apps = ifelse(name == "scen_a", scenario_cal_a_4_show, scenario_cal_b_4_show),
    e_srcs = ifelse(name == "scen_a", scenario_cal_a_5_show, scenario_cal_b_5_show),
    f_cost = ifelse(name == "scen_a", scenario_cal_a_6_show, scenario_cal_b_6_show),
    taken = value
  ) %>% 
  mutate(across(c(a_avail:f_cost), ~as.factor(.)))

# estimate average marginal component effects with errors clustered at entid

conjoint_amce <- amce(taken ~ a_avail + b_black + c_volfl + 
                        d_apps + e_srcs + f_cost,
                  data = conjoint_df, respondent.id = "entid", 
                  baselines = list(a_avail = "18", b_black = "1",
                                   c_volfl = "1", e_srcs = "the grid",
                                   f_cost = "5"))

plot.amce(conjoint_amce, 
          xlab = "Change in predicted probability of selecting an electricity service", 
          attribute.names = c("Availability (hours)", "Blackouts (days with)", 
                              "Voltage fluctuation (days with)", "Appliances", 
                             "Source", "Cost per kWh (INR)"), label.baseline = T
)

ggsave(filename = here("Manuscript", "Figures", "fig12_conjoint_acme.png"),
       width = 8, height = 6)

# Heterogeneous treatment effects ----------------------------------------------

# Custom function for displaying counts above boxplots using long-form of data (4 obs per enterprise)
give.n <- function(x){
  return(c(y = 1, label = length(x)/4))
}

# Prepare data (if earlier scripts were not run)
apps_num <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(grid = as.numeric(gridognone == "Grid")) %>% 
  select(instanceID, grid, matches("q_54_2")) %>% 
  pivot_longer(cols = -c(instanceID, grid), values_to = "number") %>% 
  mutate(name = as.double(str_extract(name, pattern = "([^_]*$)"))) %>% 
  left_join(apptable)

apps_hours <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(grid = as.numeric(gridognone == "Grid")) %>% 
  select(instanceID, grid, matches("q_54_4")) %>% 
  pivot_longer(cols = -c(instanceID, grid), values_to = "hours") %>% 
  mutate(name = as.double(str_extract(name, pattern = "([^_]*$)"))) %>% 
  left_join(apptable)

# join long format conjoint dataframe (above) with firm characteristics
heteffects <- 
  left_join(conjoint_df %>% 
              transmute(entid = entid,
                        category = category,
                        a_avail = a_avail,
                        b_black = b_black,
                        c_volfl = c_volfl,
                        d_appslight = as.numeric(d_apps == "lights and phone charging only"),
                        d_appsall = as.numeric(d_apps == "any appliance you need"),
                        e_srcsgrid = as.numeric(e_srcs == "the grid"),
                        e_srcsmg = as.numeric(e_srcs == "a microgrid"),
                        f_cost = f_cost,
                        taken = taken),
            bihar_df %>%
              mutate(grid = factor(ifelse(gridognone == "Grid", "Yes", "No"))) %>% 
              select(entid = instanceID, grid, assets = q_35, profits = q_39,
                     )) %>% 
  left_join(left_join(apps_num, apps_hours) %>% 
              pivot_wider(names_from = service, values_from = number) %>% 
              ungroup() %>% 
              select(entid = instanceID, grid, 
                     c("Light", "Phone", "Fans",  "IT", "Fridge", "Mechanical",
                       "Thermal", "Other")) %>% 
              group_by(entid) %>% 
              summarise(across(c(Light:Thermal), ~sum(.,na.rm =T))) %>% 
              transmute(entid = entid,
                        across(c(Light:Thermal), ~ifelse(.>0,1,0))
              ) %>% 
              transmute(entid = entid,
                        distinctsrvs = factor(
                          select(.,c(Light:Thermal)) %>% rowSums(., na.rm = T)))
  ) %>% 
  select(-entid)

# interact availability with firm characteristics

heteffavail <- heteffects %>% 
  select(taken, a_avail, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "a_avail", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffavail %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "a_avail_24"] <- "1"

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "a_avail_24"] <- "0"

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                  y.train = heteffavail$taken, 
                  x.test = test_set)

heteffavail <- within(heteffavail,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                 out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffavail$ate_hats <- pnorm(heteffavail$ate_hats)

upper_limit <- 1

a <- ggplot(heteffavail, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffavail, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffavail) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffavail, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
plot_annotation(
  subtitle = "Predicted probability of choosing service with high availability")

ggsave(filename = here("Manuscript", "Figures", "figA1_heteff_availability.png"),
       width = 8, height = 6)

# interact blackouts with firm characteristics

heteffblack <- heteffects %>% 
  select(taken, b_black, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "b_black", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffblack %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "b_black_0"] <- "1"

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "b_black_0"] <- "0"

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffblack$taken, 
                 x.test = test_set)

heteffblack <- within(heteffblack,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffblack$ate_hats <- pnorm(heteffblack$ate_hats)

a <- ggplot(heteffblack, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffblack, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffblack) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffblack, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of choosing service with low blackouts")

ggsave(filename = here("Manuscript", "Figures", "figA2_heteff_blackouts.png"),
       width = 8, height = 6)

# interact voltage fluctuation with firm characteristics

heteffvolfl <- heteffects %>% 
  select(taken, c_volfl, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "c_volfl", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffvolfl %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "c_volfl_0"] <- "1"

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "c_volfl_0"] <- "0"

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffvolfl$taken, 
                 x.test = test_set)

heteffvolfl <- within(heteffvolfl,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffvolfl$ate_hats <- pnorm(heteffvolfl$ate_hats)

a <- ggplot(heteffvolfl, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffvolfl, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffvolfl) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffvolfl, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of choosing service with low voltage fluctuation")

ggsave(filename = here("Manuscript", "Figures", "figA3_heteff_voltage.png"),
       width = 8, height = 6)

# interact appliance preferences with firm characteristics

heteffapps <- heteffects %>% 
  select(taken, d_appsall, category, grid, assets, distinctsrvs)

training_set <- heteffapps %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "d_appsall"] <- 1

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "d_appsall"] <- 0

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffapps$taken, 
                 x.test = test_set)

heteffapps <- within(heteffapps,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffapps$ate_hats <- pnorm(heteffapps$ate_hats)

a <- ggplot(heteffapps, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffapps, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffapps) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffapps, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of choosing service enabling use of any appliance")

ggsave(filename = here("Manuscript", "Figures", "figA4_heteff_appliances.png"),
       width = 8, height = 6)

# interact grid preference with firm characteristics

heteffgrid <- heteffects %>% 
  select(taken, e_srcsgrid, category, grid, assets, distinctsrvs)

training_set <- heteffgrid %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "e_srcsgrid"] <- 1

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "e_srcsgrid"] <- 0

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffgrid$taken, 
                 x.test = test_set)

heteffgrid <- within(heteffgrid,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffgrid$ate_hats <- pnorm(heteffgrid$ate_hats)

a <- ggplot(heteffgrid, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffgrid, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffgrid) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffgrid, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of choosing grid over minigrid connection")

ggsave(filename = here("Manuscript", "Figures", "figA5_heteff_grid.png"),
       width = 8, height = 6)

# interact cost preference with firm characteristics

heteffcost <- heteffects %>% 
  select(taken, f_cost, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "f_cost", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffcost %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "f_cost_1"] <- 1

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "f_cost_1"] <- 0

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffcost$taken, 
                 x.test = test_set)

heteffcost <- within(heteffcost,
                     {ate_hats <-
                       apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                               out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffcost$ate_hats <- pnorm(heteffcost$ate_hats)

a <- ggplot(heteffcost, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffcost, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffcost) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffcost, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of choosing a low-cost service")

ggsave(filename = here("Manuscript", "Figures", "figA6_heteff_cost.png"),
       width = 8, height = 6)

# Heterogeneous treatment effects (inverse) -------------------------------------

# interact availability with firm characteristics

heteffavail <- heteffects %>% 
  select(taken, a_avail, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "a_avail", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffavail %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "a_avail_6"] <- "1"

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "a_avail_6"] <- "0"

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffavail$taken, 
                 x.test = test_set)

heteffavail <- within(heteffavail,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffavail$ate_hats <- pnorm(heteffavail$ate_hats)

upper_limit <- 1

a <- ggplot(heteffavail, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffavail, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffavail) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffavail, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of accepting service with low availability")

ggsave(filename = here("Manuscript", "Figures", "figA7_heteff_availability_inv.png"),
       width = 8, height = 6)

# interact blackouts with firm characteristics

heteffblack <- heteffects %>% 
  select(taken, b_black, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "b_black", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffblack %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "b_black_15"] <- "1"

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "b_black_15"] <- "0"

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffblack$taken, 
                 x.test = test_set)

heteffblack <- within(heteffblack,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffblack$ate_hats <- pnorm(heteffblack$ate_hats)

a <- ggplot(heteffblack, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffblack, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffblack) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffblack, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of accepting service with high blackouts")

ggsave(filename = here("Manuscript", "Figures", "figA8_heteff_blackouts_inv.png"),
       width = 8, height = 6)

# interact voltage fluctuation with firm characteristics

heteffvolfl <- heteffects %>% 
  select(taken, c_volfl, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "c_volfl", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffvolfl %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "c_volfl_15"] <- "1"

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "c_volfl_15"] <- "0"

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffvolfl$taken, 
                 x.test = test_set)

heteffvolfl <- within(heteffvolfl,
                      {ate_hats <-
                        apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                                out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffvolfl$ate_hats <- pnorm(heteffvolfl$ate_hats)

a <- ggplot(heteffvolfl, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffvolfl, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffvolfl) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffvolfl, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of accepting service with high voltage fluctuation")

ggsave(filename = here("Manuscript", "Figures", "figA9_heteff_voltage_inv.png"),
       width = 8, height = 6)

# interact appliance preferences with firm characteristics

heteffapps <- heteffects %>% 
  select(taken, d_appslight, category, grid, assets, distinctsrvs)

training_set <- heteffapps %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "d_appslight"] <- 1

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "d_appslight"] <- 0

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffapps$taken, 
                 x.test = test_set)

heteffapps <- within(heteffapps,
                     {ate_hats <-
                       apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                               out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffapps$ate_hats <- pnorm(heteffapps$ate_hats)

a <- ggplot(heteffapps, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffapps, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffapps) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffapps, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of accepting service enabling only lights and charging")

ggsave(filename = here("Manuscript", "Figures", "fig13_heteff_appliances_inv.png"),
       width = 8, height = 6)

# interact grid preference with firm characteristics

heteffgrid <- heteffects %>% 
  select(taken, e_srcsmg, category, grid, assets, distinctsrvs)

training_set <- heteffgrid %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "e_srcsmg"] <- 1

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "e_srcsmg"] <- 0

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffgrid$taken, 
                 x.test = test_set)

heteffgrid <- within(heteffgrid,
                     {ate_hats <-
                       apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                               out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffgrid$ate_hats <- pnorm(heteffgrid$ate_hats)

a <- ggplot(heteffgrid, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffgrid, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffgrid) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffgrid, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of choosing minigrid over grid connection")

ggsave(filename = here("Manuscript", "Figures", "figA11_heteff_grid_inv.png"),
       width = 8, height = 6)

# interact cost preference with firm characteristics

heteffcost <- heteffects %>% 
  select(taken, f_cost, category, grid, assets, distinctsrvs) %>% 
  splitstackshape::cSplit_e(split.col = "f_cost", drop = T, 
                            type = "character", fill = "0")

training_set <- heteffcost %>% select(-taken)

test_set <- training_set[rep(1:nrow(training_set), 2),]

test_set[1:nrow(training_set), "f_cost_30"] <- 1

test_set[(nrow(training_set)+1):(2*nrow(training_set)), "f_cost_30"] <- 0

set.seed(20210213)

out_bart <- bart(x.train = training_set, 
                 y.train = heteffcost$taken, 
                 x.test = test_set)

heteffcost <- within(heteffcost,
                     {ate_hats <-
                       apply(out_bart$yhat.test[,1:nrow(training_set)] - 
                               out_bart$yhat.test[,(nrow(training_set)+1):(2*nrow(training_set))],2,mean)})

heteffcost$ate_hats <- pnorm(heteffcost$ate_hats)

a <- ggplot(heteffcost, aes(x=factor(grid), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") +
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Grid connected?", y = "Predicted probability")

b <- ggplot(heteffcost, aes(x=factor(distinctsrvs), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Number of distinct energy services utilised", 
       y = "Predicted probability")

c <- ggplot(heteffcost) + 
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  geom_smooth(aes(x=log(assets), y=ate_hats)) +
  geom_histogram(aes(x=log(assets),y=..count../sum(..count..))) + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Natural log of assets (INR)", 
       y = "Predicted probability")

d <- ggplot(heteffcost, aes(x=factor(category), y=ate_hats)) + 
  geom_boxplot() +
  stat_summary(fun.data = give.n, geom = "text") +
  geom_hline(yintercept=0.5, linetype="dashed", color = "black") + 
  scale_y_continuous(limits = c(0,1), breaks = seq(0,1,0.2)) +
  labs(x = "Firm category", 
       y = "Predicted probability")

(a + b) / (c + d) + 
  plot_annotation(
    subtitle = "Predicted probability of accepting a high-cost service")

ggsave(filename = here("Manuscript", "Figures", "fig14_heteff_cost_inv.png"),
       width = 8, height = 6)

# Appendices -------------------------------------------------------------------

# Firm-type aggregates


