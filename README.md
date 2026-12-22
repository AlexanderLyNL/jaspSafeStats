# jaspSafeStats

Safe anytime-valid inference with e-values in JASP, based on the R package
[safestats](https://github.com/AlexanderLyNL/safestats) (branch `meta`).

## Design first, then test

An analysis opens with a complete default design: minimal effect size 0.5,
power 0.8, type I error 0.05, two-sided, with a relevance test at 0.05. The
design is always shown above the results, in the form that `print()` of a
design has in R.

The form follows the three scenarios of `safestats::designSaviT`:

1. **Sample size**, given the minimal effect size and the power (or without
   power: only the E-variable is defined).
2. **Power**, given the minimal effect size and the planned sample size.
3. **Minimal effect size**, given the planned sample size and the power (or
   without power).

With a known standard deviation the test is a z-test. The type of
E-variable, the simulations and the seed, and saving and loading a design
are under *Advanced Design Options*.

## Analyses

- Savi one sample, paired samples and independent samples t-test.
- Savi ANCOVA: one fixed factor, adjusted for covariates, without
  interactions. Without covariates it is a one-way ANOVA. Its design is made
  from the minimal effect size only: safestats has no planned sample size,
  power or relevance test for it yet. Its table of mean differences
  has marginal confidence sequences, with a choice of the reference group
  or all pairwise differences (`safestats::saviContrasts()`).
- Savi meta-analysis of summary statistics (`safestats::saviMa()`): effect
  sizes with standard errors, correlations, mean differences and means.
- Savi meta-analysis of individual participant data
  (`safestats::saviIpdMa()`): per site a one-sample or two-sample t-test (or
  z-test), or a one-way analysis of (co)variance.

## Structure

- `inst/Description.qml`: the menu.
- `inst/qml/common/SaviDesign.qml` and `SaviDesignAdvanced.qml`: the design
  options, shared by the forms.
- `inst/qml/SaviTTest*.qml`: the forms.
- `R/saviTTestCommon.R`: the analysis, shared by the three t-tests. The
  functions without `jaspResults` only use safestats, and can be run outside
  of JASP.
- `R/savittest*.R`: the three entry points, `<func>Internal`.
- `R/saviancova.R`: the ANCOVA.
- `R/saviMetaCommon.R`, `R/savimetaanalysis.R`, `R/saviipdmetaanalysis.R`:
  the two meta-analyses. Their plots are the base graphics plots of
  safestats, passed to JASP as a function.
- `tests/manual/runWithJaspTools.R`: runs the analyses in R with jaspTools.

## Development

Add this folder to JASP as a development module, see the
[tutorial](https://github.com/jasp-stats/jasp-desktop/blob/development/Docs/development/jasp-modules-tutorial.md).

The wrappers that make the analyses callable from R (`hasWrappers` in
`inst/Description.qml`) are not generated yet. To generate them, run the
workflow `update-wrappers` of
[jasp-actions](https://github.com/jasp-stats/jasp-actions), and then set
`hasWrappers: true`.
