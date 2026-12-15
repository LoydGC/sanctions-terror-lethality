# Economic Sanctions and Terror Lethality (2022)

> **Undergraduate research paper from March 2022**, written during my sophomore year and posted here as an archive.

Do more intense economic sanctions change how deadly terrorism is? Most work on the question counts attacks, which treats every attack as equal. This paper uses casualties (killed plus wounded) instead.

[**Read the paper**](paper/economic-sanctions-terror-lethality.pdf)

## Method

- Panel of sanctioned countries, 1989 to 2015, with EU, UN and US as senders
- Outcome: casualties by terrorist nationality and year
- Treatment: sanction intensity (0 to 6), lagged one year
- Negative binomial and Poisson models with country and year fixed effects, standard errors clustered by country

## Results

Sanction intensity has no statistically significant relationship with next-year casualties. Armed conflict is a strong positive predictor.

| | NB, no controls | NB, controls | Poisson, controls |
|:--|--:|--:|--:|
| Sanction intensity (t-1) | -0.065 (0.046) | -0.020 (0.031) | -0.031 (0.025) |
| Armed conflict (t-1) | | 2.425*** (0.673) | 1.790*** (0.437) |
| Observations | 780 | 780 | 780 |

\*\*\* p < 0.001. Full table in [output/regression_table.md](output/regression_table.md).

![Coefficient plot](output/coefficient_plot.png)

## Repository

```
R/01_build_dataset.R   merge, clean and lag the panel
R/02_models.R          estimate models, export table and plot
paper/                 full paper
output/                regression table and coefficient plot
```

## Data

Not included. ITERATE is a licensed dataset.

- EUSANCT (Weber and Schneider 2022), dyadic dataset, which also supplies the controls
- ITERATE (Mickolus et al.), Common File 1968 to 2018, available by license

Place raw files in `data/raw/`. The crosswalk from ITERATE country codes to country names (`codeconvert.xlsx`) has been lost and would need to be rebuilt from the ITERATE codebook.

## Notes

This is largely reproduced from my sophomore year undergraduate research paper, as it was when written and created. Claude was used to clean up the file formatting and prepare it for posting on GitHub. Written in Applied Research I and II, with thanks to Dr. Mike Denly. One known bug is left in place so the results match the paper: Palestinian territories are recoded to Israel after aggregation, which duplicates Israel in 1993, 1994 and 1997.
