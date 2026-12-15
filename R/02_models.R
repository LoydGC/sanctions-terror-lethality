# Fixed effects count models of terrorism casualties on lagged sanction intensity
# Run from the repository root, after 01_build_dataset.R

library(rio)
library(tidyverse)
library(fixest)
library(broom)
library(dotwhisker)
library(modelsummary)

dir.create("output", showWarnings = FALSE)

panel <- import("data/processed/iterateSanc.dta")

# Variance far exceeds the mean, so negative binomial is the main model
c(mean = mean(panel$cas_total_yr), variance = var(panel$cas_total_yr))


# 1. Models -------------------------------------------------------------------

controls <- cas_total_yr ~ lag_intensity + lag_polity + lag_conflict + lag_gd_ptss +
  lag_GDPpc + lag_alt_info + lag_population + lag_cas_total | country + year

models <- list(
  "NB1" = fenegbin(cas_total_yr ~ lag_intensity | country + year,
                   data = panel, cluster = "country"),
  "NB2" = fenegbin(controls, data = panel, cluster = "country"),
  "P"   = fepois(controls, data = panel, cluster = "country")
)


# 2. Regression table ---------------------------------------------------------

labels <- c(
  lag_intensity  = "Intensity (t-1)",
  lag_polity     = "Democracy (t-1)",
  lag_conflict   = "Conflict (t-1)",
  lag_gd_ptss    = "Repression (t-1)",
  lag_GDPpc      = "GDP per capita (t-1)",
  lag_alt_info   = "Free press (t-1)",
  lag_population = "Population (t-1)",
  lag_cas_total  = "Casualties (t-1)"
)

modelsummary(models,
             coef_map = labels,
             stars = TRUE,
             title = "DV: Casualties",
             output = "output/regression_table.md")


# 3. Coefficient plot ---------------------------------------------------------

coefs <- bind_rows(
  tidy(models$NB1, conf.int = TRUE) %>% filter(term == "lag_intensity") %>%
    mutate(model = "Negative binomial, no controls"),
  tidy(models$NB2, conf.int = TRUE) %>% filter(term %in% names(labels)) %>%
    mutate(model = "Negative binomial, controls"),
  tidy(models$P, conf.int = TRUE) %>% filter(term %in% names(labels)) %>%
    mutate(model = "Poisson, controls")
) %>%
  mutate(term = unname(labels[term]))

p <- dwplot(coefs, vline = geom_vline(xintercept = 0, linetype = "dashed")) +
  labs(x = "Estimate", y = NULL, color = NULL) +
  theme_classic(base_size = 12) +
  theme(legend.position = "bottom", legend.direction = "vertical")

ggsave("output/coefficient_plot.png", p, width = 8, height = 6.5, dpi = 300, bg = "white")
