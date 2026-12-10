# Data-quality review script of 26 February 2020 (deposited as R/constraints_mainreview.R),
# kept as evidence for REPLICATION.md item 12. It tabulates, for each conjoint scenario, the share
# of firms choosing the option with more favourable attributes; it estimates no effects.
# It reads the interim and raw survey deliveries, which hold identifiers and are not shipped,
# so it does not run from this archive. Not run by run_all.R. The script is unchanged.

#' ---
#' title: Energy as a growth constraint main survey data review (26/2/2020)
#' author: SP
#' date: 2020/02/26
#' output:
#'    html_document:
#'      toc: true
#'      code_folding: "hide"
#' ---
#' 

# library(here)
# rmarkdown::render(here::here("R", "constraints_mainreview.R"))

# LOAD NECESSARY PACKAGES ------------------------------------------------------

#install.packages(pacman)
library(pacman)

# tidyverse
p_load(dplyr, tidyr, plyr, readr, stringr, ggplot2, readxl, ggrepel, ggExtra, forcats)

# analysis
p_load(stargazer, clubSandwich, plm, sf, mapview)

# misc
p_load(here, patchwork, naniar, summarytools, lubridate)

# READ IN DATA -----------------------------------------------------------------

bihar_df <- read_xlsx(here::here("Data", 
                           "Main Survey", "Main Data", 
                           "Bihar Firm Survey_Main Data_Shared_21st March.xlsx"),
                      skip = 1)

bihar_sf <- readRDS(here::here("Data", "gadm36_IND_2_sf.rds")) %>% 
  filter(NAME_1 == "Bihar") %>% 
  select(District = NAME_2) %>% 
  mutate(District = str_to_title(District))

bihar_state_sf <- readRDS(here::here("Data", "gadm36_IND_1_sf.rds")) %>% 
  filter(NAME_1 == "Bihar")

bihar_sampling_sf <- rbind(read_xls(here::here("Data", "Sampling", "Bihar_firm survye (2).xls"),
                              sheet = 2) %>% 
                             select(District = "District name", nsample = "Number of firms to survey"),
                           read_xls(here::here("Data", "Sampling", "Bihar_firm survye (2).xls"),
                                    sheet = 3) %>% 
                             select(District = "District name", nsample = "Number of firms to survey")) %>% 
  group_by(District) %>% 
  dplyr::summarise(n = sum(nsample)) %>% 
  mutate(District = str_to_title(District))

bihar_sampling_sf <- left_join(bihar_sampling_sf, bihar_sf, by = "District")

#' 
#' ---

ent_type <- data.frame(stringsAsFactors=FALSE,
                      q_29 = c(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18,
                             19, 20, 21, 22, 23, 24, 25),
                      type = c("Grocery shop", "Fruit/juice shop", "Sweet shop",
                             "Readymade shop for clothes/bags/etc.",
                             "Hardware/electronics shop",
                             "Agricultural inputs (such as fertilizer)", "Medical store",
                             "Mobile repair/Recharge shop", "Cyber café (photocopier/ printer/ scanner)",
                             "Photo-studio", "Tailoring shop", "Beauty parlor",
                             "Carpentry shop", "Cycle, handcart repair shop",
                             "Car/bike service center",
                             "Private clinic/nursing home/veterinary", "Flour or oil extraction mill",
                             "Godowns/warehouse", "Cold storage",
                             "Dairy/milk Chilling Center", "betel shop",
                             "Banner printing/ Printing press/ Photo Farming", "Vegetable Vendor",
                             "Others. SPECIFY:", "Building / Construction meterial shop")
            )


# DATA SUMMARY -----------------------------------------------------------------

bihar_df %>% 
  dplyr::count(q_1 == 1)

# Map of sampled districts

bihar_sampled <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(District = q_7) %>% 
  mutate(District = str_to_title(District)) %>% 
  dplyr::count(District, name = "Sampled") %>% 
  right_join(bihar_sampling_sf) %>% 
  mutate(perc_sampled = round(Sampled / n, 2) * 100)

bihar_sampled %>% 
  transmute(District = District, 
            PercentComplete = ifelse(is.na(perc_sampled),0,perc_sampled)) %>% 
  knitr::kable()

map <- bihar_sampled %>% 
  st_sf()
  
ggplot(bihar_sampled, aes(fill = perc_sampled)) +
  geom_sf(aes(geometry = geometry), data = bihar_sf, inherit.aes = F) +
  geom_sf(aes(geometry = geometry)) +
  labs(fill = "Percentage samplied")

bihar_df %>% 
  filter(q_1 == 1) %>% 
  group_by(q_10) %>% 
  dplyr::summarise(n()) %>% 
  dplyr::summarise(n())

bihar_df %>% 
  mutate(date = lubridate::ymd(as_date(SubmissionDate))) %>% 
  group_by(date) %>% 
  dplyr::summarise(mean = mean(q_1))

bihar_df %>% 
  ggplot(aes(q_3, duration/60, colour = factor(q_1))) +
  geom_boxplot() +
  geom_jitter() +
  coord_flip() +
  labs(title = "Survey duration",
            x = "Enumerator",
            y = "Minutes",
            colour = "Surveyed")

#' 
#' ---

bihar_df %>% 
  ggplot(aes(factor(lubridate::ymd(as_date(SubmissionDate))), fill = factor(q_1))) +
  geom_bar() +
  coord_flip() +
  labs(title = "Survey count",
       x = "Enumerator",
       y = "Surveys",
       fill = "Surveyed")

#' 
#' ---

bihar_df %>% 
  group_by(q_9) %>% 
  dplyr::count() %>% 
  knitr::kable(digits = 2, caption = "District/Town Name")

#' 
#' ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  dplyr::count(q_16) %>% 
  knitr::kable(digits = 2, caption = "Position in firm")

#' 
#' ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  ggplot(aes(q_17_1)) +
  geom_histogram() +
  labs(title = "Time spent working", x = "hours")

#' 
#' ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  dplyr::count(q_26) %>% 
  knitr::kable(digits = 2, caption = "Government Caste")

#' 
#' ---

bihar_df %>% 
  left_join(ent_type) %>% 
  mutate(type = fct_reorder(type, q_29)) %>% 
  filter(q_1 == 1) %>% 
  ggplot(aes(fct_rev(type))) +
  geom_bar() +
  coord_flip() +
  labs(x = "Enterprise type")

#' 
#' ---

bihar_df %>% 
  filter(q_1 == 1, !is.na(q_29_other)) %>% 
  dplyr::count(q_29_other) %>% 
  knitr::kable(digits = 2, caption = "Other enterprise types")

#' 
#' ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  rowwise() %>% 
  transmute(start_time = q_32_h + q_32_m/60,
            end_time = q_33_h + q_32_m/60 + 12,
            total_time = end_time - start_time) %>% 
  ggplot(aes(total_time)) +
  geom_histogram() +
  labs(title = "Time enterprise is operational")

#'
#'  ---

bihar_df %>% 
  filter(q_1 == 1, q_34 != 0) %>% 
  select(q_34:q_34_2_unit) %>% 
  knitr::kable(digits = 2, caption = "Debt")

#' 
#'  ---

bihar_df %>%
  filter(q_1 == 1) %>% 
  mutate(ft_totalsalaries = ifelse(!is.na(q_31_1), q_31_1 * q_31_4, 0),
         estimated_profits = q_38 - q_36 - q_37 - ft_totalsalaries) %>% 
  select(assets_total = q_35, ft_employees = q_31_1, ft_salary = q_31_4, ft_totalsalaries,
         exp_materials = q_36, exp_repair = q_37,
         turnover = q_38,
         estimated_profits, stated_profits = q_39) %>% 
  ggplot(aes(estimated_profits, stated_profits)) +
  geom_point()

#' 
#'  ---

light_src <- data.frame(stringsAsFactors=FALSE,
                       q_42 = c(1, 2, 3, 4, 5, 6, 7, 8),
                       light = c("Grid electricity", "Solar standalone system",
                              "Solar or diesel microgrid/minigrid",
                              "Diesel generator", "Solar lantern", "Kerosene lamp",
                              "Other. SPECIFY", "Rechargeble Battery")
             )

bihar_df %>% 
  filter(q_1 == 1) %>% 
  left_join(light_src) %>% 
  mutate(light = fct_reorder(light, q_42)) %>% 
  ggplot(aes(fct_rev(light))) +
  geom_bar() +
  coord_flip() +
  labs(title = "Main source of lighting")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(q_43 = str_replace(q_43, "1", "GRID")) %>% 
  mutate(q_43 = str_replace(q_43, "2", "SHS")) %>% 
  mutate(q_43 = str_replace(q_43, "3", "MG")) %>% 
  mutate(q_43 = str_replace(q_43, "4", "DG")) %>% 
  mutate(q_43 = str_replace(q_43, "5", "None")) %>% 
  mutate(q_43 = str_replace(q_43, "6", "OTH")) %>% 
  ggplot(aes(q_43)) +
  geom_bar() +
  coord_flip() +
  labs(title = "Sources of electricity")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1, grepl(q_43, pattern = "6")) %>% 
  ggplot(aes(q_43_other)) +
  geom_bar() +
  coord_flip() +
  labs(title = "Sources of electricity (OTHERS)")

#' 
#'  ---

elec_src <- data.frame(stringsAsFactors=FALSE,
                       q_43_1_1 = c("1", "2", "3", "4", "5", "6"),
                       elec = c("Grid electricity", "Solar standalone system",
                              "Solar or diesel microgrid/minigrid",
                              "Diesel generator", "No electricity", "Other. SPECIFY")
             )

bihar_df %>% 
  filter(q_1 == 1) %>% 
  mutate(q_43_1_1 = ifelse(is.na(q_43_1_1), q_43, q_43_1_1)) %>% 
  left_join(elec_src) %>% 
  ggplot(aes(fct_rev(elec))) +
  geom_bar() +
  coord_flip() +
  labs(title = "Main source of electricity")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1, q_43_2_1 > 0) %>% 
  ggplot(aes(q_43_2_1)) +
  geom_bar() +
  labs(title = "Bar chart of % of electricity from the grid")

#' 
#'  ---

bihar_df %>% 
  filter(q_44 == 1) %>% 
  ggplot(aes(q_44_3, q_44_4, colour = q_7)) +
  geom_jitter(width = 0.2, height = 0.2, alpha = 0.5) +
  labs(x = "Hours Grid Available", y = "Hours Grid Used", colour = "District")

#' 
#'  ---

bihar_df %>% 
  filter(q_44 == 1) %>% 
  ggplot(aes(factor(q_44_8), fill = factor(q_44_9))) +
  geom_bar() +
  labs(fill = "0 = Produce Same, 1 = Produce Less",
       x = "0 = No Effect, 1 = Less Revenue",
       title = "What happens when the grid goes down")

options <- data.frame(stringsAsFactors=FALSE,
                    q_44_10 = c(0, 1, 2, 3, 4, 5),
                    options = c("Shuts down production/closes the shop",
                            "Uses a backup generator",
                            "Uses a microgrid/minigrid", "Use a standalone solar device",
                            "Continue working without electricity", "Other. SPECIFY")
           )

bihar_df %>% 
  filter(q_44 == 1) %>% 
  left_join(options) %>% 
  ggplot(aes(factor(q_44_8), fill = factor(options))) +
  geom_bar() +
  labs(x = "0 = No Effect, 1 = Less Revenue",
       fill = "",
       title = "What happens when the grid goes down")

#' 
#'  ---

bihar_df %>% 
  select(q_44_10_other) %>% 
  filter(!is.na(q_44_10_other)) %>% 
  count() %>% 
  knitr::kable(digits = 2, caption = "What do you do when the grid goes down - Other")

#' 
#'  ---

bihar_df %>% 
  filter(q_44 == 1) %>% 
  ggplot(aes(q_44_12)) +
  geom_histogram() +
  labs(title = "Grid connection cost")

#' 
#'  ---

bihar_df %>% 
  filter(q_44 == 1) %>% 
  ggplot(aes(q_44_14)) +
  geom_histogram() +
  labs(title = "Grid monthly expenditure")

#' 
#'  ---

bihar_df %>% 
  select(q_44_19:q_44_25) %>% 
  gather(service, use) %>% 
  filter(use == 1) %>% 
  count() %>% 
  select(service, freq) %>% 
  mutate(service_label = c("Light", "Phone/Radio", "Space Cooling", "IT/Music", "Refrigeration",
                     "Mechanical", "Thermal")) %>% 
  knitr::kable(digits = 2, caption = "Grid Energy Services")

#' 
#' ---

options <- data.frame(stringsAsFactors=FALSE,
                    q_45_2 = c(1, 2, 3, 4, 5, 6),
                    options = c("Cannot afford it (or do not earn enough)",
                            "Dont need electricity",
                            "Unable to find a shop selling solar standalone systems",
                            "Power supply from solar standalone systems is inadequate",
                            "Already have adequate power supply from another source",
                            "Other. SPECIFY:")
           )

bihar_df %>% 
  left_join(options) %>% 
  filter(q_1 == 1) %>% 
  dplyr::count(options) %>% 
  knitr::kable(digits = 2, caption = "Reason for not using SHS")

#' 
#'  ---

bihar_df %>% 
  ggplot(aes(q_45_5, q_45_6)) +
  geom_point() +
  labs(x = "SHS Panel Wattage",
       y = "SHS Battery Ah")

#'
#'---

bihar_df %>% 
  select(q_45_9:q_45_15) %>% 
  gather(service, use) %>% 
  filter(use == 1) %>% 
  count() %>% 
  select(service, freq) %>% 
  mutate(service_label = c("Phone/Radio", "Space Cooling", "Light")) %>% 
  knitr::kable(digits = 2, caption = "SHS Energy Services")

#' 
#' ---

options <- data.frame(stringsAsFactors=FALSE,
                    q_46_2 = c(1, 2, 3, 4, 5, 6, 7, 8, 9),
                    options = c("Cannot afford (or do not earn enough)",
                            "Do not need electricity",
                            "There is no micro/minigrid nearby",
                            "Power supply from the micro/minigrid is inadequate",
                            "Already have adequate power supply from another source",
                            "Dont know how to get the connection to the micro/minigrid",
                            "The micro/minigrid is expensive",
                            "The micro/minigrid service is not good/reliable", 
                            "Other. SPECIFY:")
           )
  
bihar_df %>% 
  left_join(options) %>% 
  filter(q_1 == 1) %>% 
  dplyr::count(options) %>% 
  knitr::kable(digits = 2, caption = "Reason for not connecting to a minigrid")

#' 
#'  ---

bihar_df %>% 
  filter(q_46 == 1) %>% 
  ggplot(aes(q_46_9)) +
  geom_histogram() +
  labs(title = "Cost of minigrid connection")

#' 
#'  ---

bihar_df %>% 
  select(q_46_15:q_46_21) %>% 
  gather(service, use) %>% 
  filter(use == 1) %>% 
  count() %>% 
  select(service, freq) %>% 
  mutate(service_label = c("Light", "Phone/Radio", "Space Cooling", "IT/Music", "Thermal")) %>% 
  knitr::kable(digits = 2, caption = "Minigrid Energy Services")

#' 
#' ---

bihar_df %>% 
  select(q_49_1, q_49_2, q_49_3) %>% 
  summarise_all(list(mean = ~mean(., na.rm = T))) %>% 
  knitr::kable(digits = 2, caption = "Electricity access impression proportions: Cheap = 1, Reliable = 1, Sufficient = 1")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_49_4_1:q_49_4_7) %>% 
  gather(question, value) %>%
  group_by(question, value) %>% 
  dplyr::count() %>% 
  spread(question, n) %>% 
  knitr::kable(digits = 2, caption = "Enterprise challenges (0  = none, 1 = minor, 2 = major)")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_49_5:q_49_9) %>% 
  summarise_all(list(mean = ~mean(., na.rm = T))) %>% 
  knitr::kable(digits = 2, caption = "Grid/Minigrid Firms next step if supply becomes cheaper")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_49_10_a:q_49_13) %>% 
  summarise_all(list(mean = ~mean(., na.rm = T))) %>% 
  knitr::kable(digits = 2, caption = "Grid/Minigrid Firms next step if supply becomes more reliable")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_50:q_51) %>% 
  gather(question, value) %>%
  group_by(question, value) %>% 
  dplyr::count() %>% 
  spread(question, n) %>% 
  knitr::kable(digits = 2, caption = "Satisfaction with electricity and lighting (1  = Unsatisfied, 2 = Neutral, 3 = Satisfied)")

#' 
#'  ---

apps <- data.frame(stringsAsFactors=FALSE,
                  appliance = c("_1", "_2", "_3", "_4", "_5", "_6", "_7", "_8", "_9", 10, 11, 12, 13, 14, 15, 16, 17, 18,
                         19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31),
                  label = c("Incandescent bulbs", "CFL bulbs", "LED lights", "Tube light",
                         "Mobile phones", "Small radios", "Table fans",
                         "Ceiling fans", "Air cooler", "Air conditioner",
                         "Music System", "Laptop / Computer", "Television", "Refrigerator",
                         "Washing machine", "Electric Water Pump", "Grinder/mixer",
                         "Air compressor", "Flour / Oil Mill",
                         "Other Electric Motor (>1kW)", "Electric stove", "Electric iron",
                         "Soldering iron", "Welding machine", "Hot air gun",
                         "Lamination machine", "Other Thermal Work (>1kW)", "Inverter",
                         "Others SPECIFY:", "Printer/Scanner",
                         "Electric weighing Scale")
        )


bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_54_1_1:q_54_1_29) %>% 
  summarise_all(list(~mean(., na.rm = T))) %>% 
  gather(appliance, usage_rate) %>% 
  mutate(appliance = str_extract(string = appliance, pattern = "..$")) %>% 
  left_join(apps) %>% 
  knitr::kable(digits = 2, caption = "Current appliance usage rates")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1, !is.na(q_54_1_other)) %>% 
  dplyr::count(q_54_1_other) %>% 
  knitr::kable(digits = 2, caption = "Other appliances")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(starts_with("q_54_2")) %>% 
  summarise_all(list(~mean(., na.rm = T))) %>% 
  gather(appliance, mean_quantity) %>% 
  mutate(appliance = str_extract(string = appliance, pattern = "..$")) ->
  counts

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(starts_with("q_54_3")) %>%
  select(-contains("other")) %>% 
  summarise_all(list(~mean((. == 1), na.rm = T))) %>% 
  gather(appliance, mean_src_grid) %>% 
  mutate(appliance = str_extract(string = appliance, pattern = "..$")) ->
  src_grid

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(starts_with("q_54_4")) %>% 
  summarise_all(list(~mean(., na.rm = T))) %>% 
  gather(appliance, mean_hours) %>% 
  mutate(appliance = str_extract(string = appliance, pattern = "..$")) ->
  hrs

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(starts_with("q_54_5")) %>% 
  summarise_all(list(~mean(., na.rm = T))) %>% 
  gather(appliance, mean_secsrcrqd) %>% 
  mutate(appliance = str_extract(string = appliance, pattern = "..$")) -> 
  src_sec

join_all(list(counts,src_grid,hrs,src_sec), by='appliance', type='left') %>% 
  left_join(apps) %>% 
  knitr::kable(digits = 2, caption = "Current appliance mean quantities, % source = grid, mean use hours, % source = other")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_56_1:q_56_6) %>% 
  summarise_all(list(~mean(., na.rm = T))) %>% 
  knitr::kable(digits = 2, caption = "If grid electricity prices increased by 10%, would your firm: (MEANS SHOWN)")

#' 
#'  ---

bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(q_58_1:q_58_6) %>% 
  summarise_all(list(~mean(., na.rm = T))) %>% 
  knitr::kable(digits = 2, caption = "If grid electricity prices doubled, would your firm: (MEANS SHOWN)")

#' 
#'  ---

# Conjoint Analysis
#' ### Conjoint Analysis

bihar_df_ca <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(matches("cal"), -matches("show"), -matches("agin"), -matches("a_5"), -matches("b_5"), -ends_with("_4"),
         -ends_with("_5"), -ends_with("_6"), q_2)

bihar_df_ca <- bihar_df_ca %>% 
  mutate_at(vars(matches("a_1")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("a_2")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("a_3")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("a_4")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("a_6")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_1")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("b_2")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_3")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_4")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("b_6")), ~scale(., center = F)) %>% 
  mutate(scen_1_better = ifelse(rowSums(.[,1:5]) < rowSums(.[,6:10]), "0", "1"),
         scen_2_better = ifelse(rowSums(.[,11:15]) < rowSums(.[,16:20]), "0", "1")) 

bihar_df_ca <- bihar_df_ca %>% 
  select(q_2:scen_2_better)

bihar_df %>% 
  filter(q_1 == 1) %>%
  select(q_2, q_52_1, q_52_2) %>% 
  left_join(bihar_df_ca) -> bihar_df_ca

bihar_df_ca <- bihar_df_ca %>% 
  mutate(scen_1_better_selected = ifelse(q_52_1 == scen_1_better, "yes","no"),
         scen_2_better_selected = ifelse(q_52_2 == scen_2_better, "yes","no")) 

bihar_df_ca %>% 
  summarise(prop_better_scen1 = mean(scen_1_better_selected == "yes"),
            prop_better_scen2 = mean(scen_2_better_selected == "yes")) %>% 
  knitr::kable(digits = 3, caption = "Proportion of enterprises choosing the normatively 'better' option in each scenario")

#' ### Including grid/minigrid variable
#' Here I set the grid to be the 'better' option.

bihar_df_ca <- bihar_df %>% 
  filter(q_1 == 1) %>% 
  select(matches("cal"), -matches("show"), -matches("agin"), -ends_with("_4"),
         -ends_with("_5"), -ends_with("_6"), q_2)

bihar_df_ca <- bihar_df_ca %>% 
  mutate_at(vars(matches("a_1")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("a_2")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("a_3")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("a_4")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("a_5")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("a_6")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_1")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("b_2")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_3")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_4")), ~-scale(., center = F)) %>% 
  mutate_at(vars(matches("b_5")), ~scale(., center = F)) %>% 
  mutate_at(vars(matches("b_6")), ~scale(., center = F)) %>% 
  mutate(scen_1_better = ifelse(rowSums(.[,1:6]) < rowSums(.[,7:12]), "0", "1"),
         scen_2_better = ifelse(rowSums(.[,13:18]) < rowSums(.[,19:24]), "0", "1")) 

bihar_df_ca <- bihar_df_ca %>% 
  select(q_2:scen_2_better)

bihar_df %>% 
  filter(q_1 == 1) %>%
  select(q_2, q_52_1, q_52_2) %>% 
  left_join(bihar_df_ca) -> bihar_df_ca

bihar_df_ca <- bihar_df_ca %>% 
  mutate(scen_1_better_selected = ifelse(q_52_1 == scen_1_better, "yes","no"),
         scen_2_better_selected = ifelse(q_52_2 == scen_2_better, "yes","no")) 

bihar_df_ca %>% 
  summarise(prop_better_scen1 = mean(scen_1_better_selected == "yes"),
            prop_better_scen2 = mean(scen_2_better_selected == "yes")) %>% 
  knitr::kable(digits = 3, caption = "Proportion of enterprises choosing the normatively 'better' option in each scenario")

#' ### Outlier Review
#' 

bihar_df_outliers <- bihar_df %>% 
  transmute(enterpriseID = q_2,
            enumerator = q_3,
            q_34 = q_34 > 100000,
            q_35 = (q_35 > 100000 | q_35 == 0),
            q_36 = q_36 > 50000,
            q_37 = q_37 > 5000,
            q_44_5_1 = q_44_5_1 > q_38,
            q_38 = (q_38 > 100000 | q_38 == 0),
            q_44_5 = q_44_5 > 5,
            q_44_5_2 = q_44_5_2 > 10,
            q_44_12 = q_44_12 > 5000,
            q_44_14 = q_44_14 > 1000,
            q_47_10 = q_47_10 > 10,
            q_47_15 = q_47_15 > 1000) %>% 
  mutate_if(is.logical, ~ifelse(. == TRUE, 1, NA)) %>% 
  mutate(total_to_check = rowSums(select(.,q_34:q_47_15), na.rm = T)) %>% 
  filter(total_to_check != 0)

writexl::write_xlsx(bihar_df_outliers, "2020_03_02_outliers.xlsx")

bihar_df_outliers %>% 
  dplyr::count(enumerator, name = "total_to_check") %>% 
  left_join(bihar_df %>% filter(q_1 == 1) %>% select(enumerator = q_3) %>% dplyr::count(enumerator)) %>% 
  mutate(proportion_to_check = total_to_check / n) %>% 
  ggplot(aes(enumerator, proportion_to_check)) +
  geom_col() +
  coord_flip()

bihar_df_outliers %>% 
  select(q_34:q_47_15) %>% 
  summarise_all(~sum(., na.rm = T)) %>% 
  gather(question, total_to_check) %>% 
  ggplot(aes(question, total_to_check)) +
  geom_col()
