# Run the savi t-tests of this module in R with jaspTools
#
# This runs the same R code as JASP does, with the options of the forms, and
# shows the output in the browser. Errors come with a normal R traceback.
#
# One-time set-up:
#
#   install.packages("remotes")
#   remotes::install_github("jasp-stats/jaspTools")
#   remotes::install_github("AlexanderLyNL/safestats@meta")   # or the package code you have
#
# and, after each (re)install of jaspTools:
#
#   library(jaspTools)
#   setupJaspTools()

library(jaspTools)

# The folder of this module: the one with DESCRIPTION and inst/Description.qml
modulePath <- "~/jaspSafeStats"          # <-- change to where the module is
setPkgOption("module.dirs", modulePath)

# Some data ----
set.seed(1)
dat <- data.frame(
  score=rnorm(60, mean=0.5),
  before=rnorm(60, mean=10),
  group=factor(rep(c("control", "treatment"), each=30)))
dat$after <- dat$before+rnorm(60, mean=0.4)

# One sample ----
# The defaults of the form, as JASP would send them: a complete design
# (minimal effect size 0.5, power 0.8, alpha 0.05, two-sided, relevance test)
options <- analysisOptions("saviTTestOneSample")
str(options, max.level=1)

# Opening the analysis: the default design and its plot, without data
options$setSeed <- TRUE
options$seed <- 1
resultsDesign <- runAnalysis("saviTTestOneSample", dataset=NULL, options=options)

# The test
options$dependent <- "score"
options$descriptives <- TRUE
options$eValuePlot <- TRUE
options$confidenceSequencePlot <- TRUE

results <- runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# The tables as R objects
results[["results"]][["designContainer"]]
results[["results"]][["ttest"]][["data"]]

# Check against safestats directly
designObj <- safestats::designSaviT(deltaMin=0.5, power=0.8, seed=1,
                                    testType="oneSample", relevanceTest=TRUE,
                                    alphaRelevance=0.05)
designObj
safestats::saviTTest(dat$score, designObj=designObj)$eValue

# The design scenarios ----
# 1.b: minimal effect size only (no plot of stopping times)
options$designScenario <- "sampleSize"
options$powerSpecified <- FALSE
runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# 2: power, given the minimal effect size and the planned sample size
options$designScenario <- "power"
options$plannedSampleSize <- 40
runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# 3.a: minimal effect size, given the planned sample size and the power
options$designScenario <- "effectSize"
options$powerSpecified <- TRUE
options$power <- 0.8
runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# 3.b: planned sample size only
options$powerSpecified <- FALSE
runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# Known standard deviation: a z-test
options <- analysisOptions("saviTTestOneSample")
options$sigmaKnown <- TRUE
options$sigma <- 1
options$dependent <- "score"
runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# Another e-variable
options <- analysisOptions("saviTTestOneSample")
options$eType <- "eCauchy"
options$dependent <- "score"
runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# Paired samples ----
options <- analysisOptions("saviTTestPairedSamples")
options$pairs <- list(c("after", "before"))
options$descriptives <- TRUE
options$eValuePlot <- TRUE

results <- runAnalysis("saviTTestPairedSamples", dataset=dat, options=options)

# Independent samples ----
options <- analysisOptions("saviTTestIndependentSamples")
options$dependent <- "score"
options$group <- "group"
options$descriptives <- TRUE
options$eValuePlot <- TRUE
options$confidenceSequencePlot <- TRUE

results <- runAnalysis("saviTTestIndependentSamples", dataset=dat, options=options)

# Save a design, and load it again (the preregistration) ----
designFile <- file.path(tempdir(), "design.rds")

options <- analysisOptions("saviTTestOneSample")
options$designSavePath <- designFile
runAnalysis("saviTTestOneSample", dataset=NULL, options=options, view=FALSE)
file.exists(designFile)

options$designSavePath <- ""
options$designSource <- "file"
options$designFile <- designFile
options$dependent <- "score"
results <- runAnalysis("saviTTestOneSample", dataset=dat, options=options)

# ANCOVA ----
set.seed(2)
trial <- data.frame(
  arm=factor(sample(c("placebo", "low", "high"), 90, replace=TRUE),
             levels=c("placebo", "low", "high")),
  age=rnorm(90, mean=50, sd=8))
trial$sbp <- 120-c(placebo=0, low=3, high=6)[as.character(trial$arm)]+
  0.3*trial$age+rnorm(90, sd=6)

# Opening the analysis: the default design, without data
options <- analysisOptions("saviAncova")
str(options, max.level=1)
runAnalysis("saviAncova", dataset=NULL, options=options)

# Without covariates: a one-way ANOVA
options$dependent <- "sbp"
options$fixedFactor <- "arm"
options$descriptives <- TRUE
options$eValuePlot <- TRUE
results <- runAnalysis("saviAncova", dataset=trial, options=options)

# With a covariate: the ANCOVA
options$covariates <- "age"
results <- runAnalysis("saviAncova", dataset=trial, options=options)
results[["results"]][["ancovaTable"]][["data"]]

# Check against safestats directly
designObj <- safestats::designSaviAncova(deltaMin=0.5, K=3, p=1)
safestats::saviAncovaOne(sbp ~ arm + age, data=trial, designObj=designObj)$eValue

# The mean differences with their confidence sequences: by default with the
# first group, here with another reference group, and then all pairs
options$referenceGroup <- "high"
results <- runAnalysis("saviAncova", dataset=trial, options=options)
results[["results"]][["estimatesTable"]][["data"]]

options$differences <- "pairwise"
results <- runAnalysis("saviAncova", dataset=trial, options=options)
options$differences <- "reference"
options$referenceGroup <- ""

# A design that is fixed beforehand has to agree with the variables:
# this one is for four groups, and gives a message in the main table
options$designFromVariables <- FALSE
options$numberOfGroups <- 4
options$numberOfCovariates <- 1
runAnalysis("saviAncova", dataset=trial, options=options)

# Meta-analysis of summary statistics ----
# One row per study, in the order in which the studies became available
studies <- safestats::generateMaData(nStudies=6, n=60, esTrue=0.3,
                                     measure="MD", seed=2)

# Opening the analysis: the default design, without data
options <- analysisOptions("saviMetaAnalysis")
runAnalysis("saviMetaAnalysis", dataset=NULL, options=options)

# Mean differences: a t-test per study
options$measure <- "MD"
options$mean1 <- "m1i"; options$sd1 <- "sd1i"; options$sampleSize1 <- "n1i"
options$mean2 <- "m2i"; options$sd2 <- "sd2i"; options$sampleSize2 <- "n2i"
options$studyLabel <- "study"
options$minimalEffectSize <- 0.3
results <- runAnalysis("saviMetaAnalysis", dataset=studies, options=options)

# Check against safestats directly
designObj <- safestats::designSaviT(deltaMin=0.3, relevanceTest=TRUE,
                                    testType="twoSample")
safestats::saviMa(data=studies, measure="MD", designObj=designObj)

# Effect sizes with standard errors: a z-test per study, with a confidence
# sequence
generic <- safestats::generateMaData(nStudies=5, n=80, esTrue=0.3,
                                     measure="GEN", seed=2)
generic$se <- sqrt(generic$vi)

options <- analysisOptions("saviMetaAnalysis")
options$measure <- "GEN"
options$effectSize <- "yi"; options$standardError <- "se"
options$minimalEffectSize <- 0.3
options$confidenceSequencePlot <- TRUE
results <- runAnalysis("saviMetaAnalysis", dataset=generic, options=options)

# Meta-analysis of individual participant data ----
# One row per participant, in the order of arrival
set.seed(1)
participants <- safestats::generateIpdData(n=300, esTrue=0.4, nSites=4)
participants$group <- factor(as.character(participants$group))

# Opening the analysis: the default design, without data
options <- analysisOptions("saviIpdMetaAnalysis")
runAnalysis("saviIpdMetaAnalysis", dataset=NULL, options=options)

# Two groups: a two-sample t-test per site
options$dependent <- "outcome"
options$site <- "site"
options$groupingVariable <- "group"
options$minimalEffectSize <- 0.4
options$alphaMeta <- 0.05; options$alphaRelevanceMeta <- 0.05
results <- runAnalysis("saviIpdMetaAnalysis", dataset=participants, options=options)

# Check against safestats directly
designObj <- safestats::designSaviT(deltaMin=0.4, relevanceTest=TRUE,
                                    testType="twoSample")
safestats::saviIpdMa(participants, designObj=designObj, alphaMeta=0.05)

# Each site stops by itself, and no stopping of the meta-analysis
options$siteStop <- TRUE
options$metaStop <- FALSE
results <- runAnalysis("saviIpdMetaAnalysis", dataset=participants, options=options)

# Three groups and a covariate: an ancova per site
ancovaData <- safestats::generateIpdData(
  n=300, nSites=3, analysisType="ancova",
  groupEffects=c(A=0, B=0.5, C=1), covariateSlope=0.5)

options <- analysisOptions("saviIpdMetaAnalysis")
options$dependent <- "outcome"; options$site <- "site"
options$groupingVariable <- "group"; options$covariates <- "covariate"
options$alphaMeta <- 0.05
results <- runAnalysis("saviIpdMetaAnalysis", dataset=ancovaData, options=options)

# Debugging ----
# An error in the analysis is shown in the output. For a traceback in R:
#
#   options(error=recover)      # or: debugonce(jaspSafeStats:::.saviTTestMain)
#                               #     debugonce(jaspSafeStats:::saviAncovaInternal)
#   runAnalysis("saviTTestOneSample", dataset=dat, options=options)
