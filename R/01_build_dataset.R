# Build the analysis panel: EUSANCT sanctions + ITERATE terrorism, 1989-2015
# Run from the repository root.
#
# Inputs (not included, see README):
#   data/raw/EUSANCT_Dataset_Dyadic.dta
#   data/raw/ITERATE_COMMON_FILE_1968_2018.xls
#   data/raw/codeconvert.xlsx   (ITERATE country code -> country name)
# Output:
#   data/processed/iterateSanc.dta

library(rio)
library(tidyverse)
library(countrycode)
library(data.table)
library(labelled)

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)


# 1. Sanctions (treatment and controls) ---------------------------------------

sanctions <- import("data/raw/EUSANCT_Dataset_Dyadic.dta") %>%
  select(sender, iso3n = ccode, cname, year,
         impositionEU_target, impositionUN_target, impositionUS_target,
         p_polity, conflict, gd_ptss, GDPpc_constant_USD_WDI,
         v2xme_alt_info_index, pop_tot_WDI, sanction_dyad) %>%
  mutate(
    log_gdp_per_capita = log(GDPpc_constant_USD_WDI + 1),
    pop_tot_WDI = log(pop_tot_WDI + 1),
    # Imposition intensity for whichever sender the row belongs to; 0 if none
    intensity = as.numeric(case_when(
      sender == "EU" ~ impositionEU_target,
      sender == "UN" ~ impositionUN_target,
      sender == "US" ~ impositionUS_target
    )),
    intensity = replace_na(intensity, 0)
  ) %>%
  select(sender, iso3n, cname, year, intensity, p_polity, conflict, gd_ptss,
         log_gdp_per_capita, v2xme_alt_info_index, pop_tot_WDI, sanction_dyad) %>%
  filter(year >= 1989, year <= 2015)


# 2. Terrorism casualties (outcome) -------------------------------------------

code_convert <- import("data/raw/codeconvert.xlsx") %>%
  mutate(
    code = as.numeric(code),
    country = if_else(country == "Kazakistan", "Kazakhstan", country),
    iso3n = countrycode(country, origin = "country.name",
                        destination = "iso3n", warn = FALSE)
  )

terrorism <- import("data/raw/ITERATE_COMMON_FILE_1968_2018.xls") %>%
  select(year = Year,
         code = `1st nationality of terrorists`,
         wounded_total = `Total indiv. Wounded`,
         killed_total = `Total # of indiv killed`) %>%
  mutate(
    # ITERATE missing value codes
    code = ifelse(code %in% c(997, 998, 999), NA, code),
    wounded_total = ifelse(wounded_total == 999, NA, wounded_total),
    killed_total = ifelse(killed_total == 999, NA, killed_total)
  ) %>%
  left_join(code_convert, by = "code") %>%
  mutate(cas_total = wounded_total + killed_total) %>%
  group_by(iso3n, year) %>%
  summarize(cas_total_yr = sum(cas_total)) %>%
  as.data.frame() %>%
  filter(year >= 1989, year <= 2015) %>%
  mutate(
    iso3n = ifelse(iso3n == 729 & year <= 2010, 736, iso3n),  # Sudan before the split
    iso3n = ifelse(iso3n == 275, 376, iso3n)                  # Palestinian territories -> Israel
  )


# 3. Merge, fill out the year sequence, lag one year --------------------------

panel <- inner_join(sanctions, terrorism, by = c("year", "iso3n")) %>%
  rename(country = cname) %>%
  arrange(country, sender, year) %>%
  complete(nesting(country, sender), year = full_seq(year, period = 1)) %>%
  rename(population = pop_tot_WDI,
         GDPpc = log_gdp_per_capita,
         alt_info_index = v2xme_alt_info_index)

lag_year <- function(x, year) ifelse(year != 1989, dplyr::lag(x), NA)

panel <- panel %>%
  mutate(
    lag_intensity  = lag_year(intensity, year),
    lag_polity     = lag_year(p_polity, year),
    lag_conflict   = lag_year(conflict, year),
    lag_gd_ptss    = lag_year(gd_ptss, year),
    lag_GDPpc      = lag_year(GDPpc, year),
    lag_alt_info   = lag_year(alt_info_index, year),
    lag_population = lag_year(population, year),
    lag_cas_total  = lag_year(cas_total_yr, year)
  ) %>%
  na.omit()


# 4. Label and save -----------------------------------------------------------

var_label(panel) <- list(
  sender = "Sender Country",
  year = "Year",
  iso3n = "ISO3N",
  country = "Sanctioned State",
  intensity = "Intensity of Sanction",
  p_polity = "Democracy",
  conflict = "Conflict",
  gd_ptss = "Repression",
  GDPpc = "Logged GDP Per Capita",
  alt_info_index = "Free Press",
  population = "Log of Population Total",
  sanction_dyad = "Imposition of Sanction",
  cas_total_yr = "Total Casualties",
  lag_intensity = "Lagged Intensity",
  lag_polity = "Lagged Democracy",
  lag_conflict = "Lag of Conflict",
  lag_gd_ptss = "Lagged Repression",
  lag_GDPpc = "Lagged Log of GDP Per Capita",
  lag_alt_info = "Lagged Free Press",
  lag_population = "Lagged Log of Population Total",
  lag_cas_total = "Lagged Total Casualties"
)

export(panel, "data/processed/iterateSanc.dta")
