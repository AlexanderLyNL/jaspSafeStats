#
# Copyright (C) 2013-2026 University of Amsterdam
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 2 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#


# Savi meta-analysis of individual participant data: one row per
# participant, in the order of arrival, with a column that gives the site
# (or study), see safestats::saviIpdMa().
#
# The test of a site follows the assigned variables:
#   no grouping variable:              one-sample t-test
#   a grouping variable of two groups: two-sample t-test
#   more groups, or covariates:        one-way anova or ancova
# With a known standard deviation the t-tests are z-tests.

saviIpdMetaAnalysisInternal <- function(jaspResults, dataset = NULL, options, ...) {
  ready <- .saviIpdHasVariable(options[["dependent"]]) && .saviIpdHasVariable(options[["site"]])

  if (ready)
    .saviIpdCheckErrors(dataset, options)

  designOptions <- c(.saviMetaDesignOptions, "sigmaKnown", "sigma",
                     "minimalEffectSizeRule", "groupingVariable", "covariates")

  # Step 1: the design of one site
  designObj <- .saviDesign(
    jaspResults, options, designOptions=designOptions,
    makeDesign=function(pb) .saviIpdDesignFromOptions(options, dataset, ready))

  .saviDesignTable(jaspResults, options, designObj, designOptions)

  # Step 2: the meta-analysis
  .saviIpdTableMain(jaspResults, dataset, options, designObj, ready)
  .saviIpdTableSites(jaspResults, dataset, options, designObj, ready)
  .saviIpdPlot(jaspResults, dataset, options, designObj, ready)

  return()
}

# Note: JASP calls this function as long as hasWrappers is false in
# inst/Description.qml.
saviIpdMetaAnalysis <- function(jaspResults, dataset = NULL, options, ...) {
  saviIpdMetaAnalysisInternal(jaspResults, dataset, options, ...)
}

.saviIpdHasVariable <- function(variable) {
  !is.null(variable) && length(variable) > 0 && !identical(variable, "")
}

.saviIpdDataOptions <- c(
  .saviMetaDesignOptions, "sigmaKnown", "sigma", "minimalEffectSizeRule",
  "dependent", "groupingVariable", "site", "covariates", "arrivalOrder",
  "alphaMeta", "alphaRelevanceMeta", "siteStop", "metaStop")

.saviIpdCheckErrors <- function(dataset, options) {
  .hasErrors(dataset, type="infinity",
             all.target=c(options[["dependent"]], unlist(options[["covariates"]])),
             exitAnalysisIfErrors=TRUE)

  if (.saviIpdHasVariable(options[["groupingVariable"]]))
    .hasErrors(dataset, type="factorLevels",
               factorLevels.target=options[["groupingVariable"]],
               factorLevels.amount="< 2", exitAnalysisIfErrors=TRUE)
}

# The complete rows of the variables, with the column names that
# safestats::saviIpdMa() uses by default. Without jaspResults.
.saviIpdData <- function(dataset, options) {
  covariates <- unlist(options[["covariates"]])
  hasGroup <- .saviIpdHasVariable(options[["groupingVariable"]])
  hasOrder <- .saviIpdHasVariable(options[["arrivalOrder"]])

  someData <- data.frame(
    "site"=droplevels(as.factor(dataset[[options[["site"]]]])),
    "outcome"=as.numeric(dataset[[options[["dependent"]]]]))

  if (hasGroup)
    someData[["group"]] <- as.factor(dataset[[options[["groupingVariable"]]]])

  for (i in seq_along(covariates))
    someData[[paste0("covariate", i)]] <- as.numeric(dataset[[covariates[i]]])

  if (hasOrder)
    someData[["arrivalOrder"]] <- dataset[[options[["arrivalOrder"]]]]

  complete <- stats::complete.cases(someData)
  someData <- someData[complete, , drop=FALSE]

  if (hasGroup)
    someData[["group"]] <- droplevels(someData[["group"]])

  attr(someData, "nExcluded") <- sum(!complete)
  return(someData)
}

# The test of a site: "oneSample", "twoSample" or "oneWay". Before the
# variables are assigned it follows what is assigned so far.
.saviIpdTestType <- function(options, someData=NULL) {
  hasGroup <- .saviIpdHasVariable(options[["groupingVariable"]])
  nCovariates <- length(unlist(options[["covariates"]]))

  if (!hasGroup)
    return("oneSample")

  nGroups <- if (is.null(someData)) 2L else nlevels(someData[["group"]])

  if (nCovariates > 0 || nGroups > 2) "oneWay" else "twoSample"
}

# Step 1: Design ----

# From the options to the design of one site. Without jaspResults.
.saviIpdDesignFromOptions <- function(options, dataset=NULL, ready=FALSE) {
  someData <- if (ready) .saviIpdData(dataset, options)
  testType <- .saviIpdTestType(options, someData)
  sigmaKnown <- isTRUE(options[["sigmaKnown"]])

  if (testType != "oneWay") {
    # Note: With a known standard deviation the test is a z-test, of which
    # the minimal effect is a mean difference: delta times sigma
    return(.saviMetaStudyDesign(
      options, kind=if (sigmaKnown) "z" else "t", testType=testType,
      minimalEffect=if (sigmaKnown) options[["minimalEffectSize"]] * options[["sigma"]],
      sigma=options[["sigma"]]))
  }

  if (identical(options[["designSource"]], "file"))
    return(.saviDesignFromFile(options, testNames=c("Anova", "Ancova")))

  nCovariates <- length(unlist(options[["covariates"]]))

  someArgs <- list(
    deltaMin=options[["minimalEffectSize"]], alpha=options[["alpha"]],
    K=if (is.null(someData)) 2L else nlevels(someData[["group"]]),
    sigmaKnown=sigmaKnown, deltaMinRule=options[["minimalEffectSizeRule"]])

  designObj <- if (nCovariates == 0)
    do.call(safestats::designSaviAnova, someArgs)
  else
    do.call(safestats::designSaviAncova, c(someArgs, list(p=nCovariates)))

  designObj[["jaspNote"]] <- gettext(
    "With more than two groups, or with covariates, the test of a site is a one-way analysis of (co)variance. It is two-sided and has no relevance test.")

  return(designObj)
}

# Step 2: Meta-analysis ----

# The meta-analysis. Without jaspResults.
.saviIpdCompute <- function(dataset, options, designObj) {
  someData <- .saviIpdData(dataset, options)

  if (nrow(someData) == 0)
    stop(gettext("There are no participants without missing values."), call.=FALSE)

  testType <- .saviIpdTestType(options, someData)
  isOneWay <- testType == "oneWay"
  covariateCols <- grep("^covariate[0-9]+$", names(someData), value=TRUE)

  if (isOneWay && !(designObj[["testName"]] %in% c("Anova", "Ancova")))
    stop(gettext("The design is for a t-test or z-test, and the variables ask for an analysis of (co)variance. Change the design, or the variables."), call.=FALSE)

  if (!isOneWay && !identical(designObj[["testType"]], testType))
    stop(gettextf("The design is for a %1$s test, and the variables ask for a %2$s test. Change the design, or the variables.",
                  designObj[["testType"]], testType), call.=FALSE)

  someArgs <- list(
    someData, designObj=designObj, alphaMeta=options[["alphaMeta"]],
    alphaRelevanceMeta=options[["alphaRelevanceMeta"]],
    siteStop=isTRUE(options[["siteStop"]]), metaStop=isTRUE(options[["metaStop"]]),
    timeCol=if ("arrivalOrder" %in% names(someData)) "arrivalOrder")

  if (isOneWay)
    someArgs <- c(someArgs, list(
      analysisType="ancova",
      covariateCols=if (length(covariateCols) > 0) covariateCols,
      sigma=if (isTRUE(designObj[["sigmaKnown"]])) options[["sigma"]]))

  result <- do.call(safestats::saviIpdMa, someArgs)

  result[["nExcluded"]] <- attr(someData, "nExcluded")
  return(result)
}

# The meta-analysis, computed once and kept in the state of the analysis.
# With an error it holds the message instead.
.saviIpdComputeResults <- function(jaspResults, dataset, options, designObj) {
  if (!is.null(jaspResults[["saviIpdResults"]]))
    return(jaspResults[["saviIpdResults"]]$object)

  result <- try(.saviIpdCompute(dataset, options, designObj), silent=TRUE)

  results <- if (isTryError(result)) list("error"=.extractErrorMessage(result))
  else list("result"=result)

  jaspResults[["saviIpdResults"]] <- createJaspState(results)
  jaspResults[["saviIpdResults"]]$dependOn(.saviIpdDataOptions)

  return(results)
}

# Output functions ----
.saviIpdTableMain <- function(jaspResults, dataset, options, designObj, ready) {
  if (!is.null(jaspResults[["metaTable"]]))
    return()

  hasDesign <- !isTryError(designObj)
  relevanceTest <- hasDesign && isTRUE(designObj[["relevanceTest"]])
  metaStop <- isTRUE(options[["metaStop"]])

  metaTable <- createJaspTable(title=gettext("Savi IPD Meta-Analysis"))
  metaTable$dependOn(.saviIpdDataOptions)
  metaTable$showSpecifiedColumnsOnly <- TRUE
  metaTable$position <- 3
  metaTable$addCitation(.saviCitation())

  metaTable$addColumnInfo(name="sites", title=gettext("Sites"), type="integer")
  metaTable$addColumnInfo(name="nUsed", title=gettext("Used"), type="integer", overtitle=gettext("Participants"))
  metaTable$addColumnInfo(name="nTotal", title=gettext("Total"), type="integer", overtitle=gettext("Participants"))
  metaTable$addColumnInfo(name="eValue", title=gettext("Meta e-value"), type="number")
  metaTable$addColumnInfo(name="logEValue", title=gettext("log(meta e-value)"), type="number")

  if (relevanceTest)
    metaTable$addColumnInfo(name="eRelevance", title=gettext("Meta e-relevance"), type="number")

  metaTable$addColumnInfo(name="decision", title=gettext("Decision"), type="string")

  if (metaStop) {
    metaTable$addFootnote(gettextf(
      "The meta-analysis stops for an effect as soon as the meta e-value, the product of the e-values of the sites, is at least 1/\u03B1 = %1$s. Participants after that moment are not used.",
      format(1 / options[["alphaMeta"]], digits=4)))

    if (relevanceTest)
      metaTable$addFootnote(gettextf(
        "It stops for an effect smaller than relevant as soon as the meta e-relevance is at most %s.",
        format(options[["alphaRelevanceMeta"]], digits=4)))
  } else {
    metaTable$addFootnote(gettext(
      "There is no stopping at the level of the meta-analysis: all participants are used, and the meta e-value is the product of the e-values of the sites."))
  }

  if (isTRUE(options[["siteStop"]]))
    metaTable$addFootnote(gettext(
      "A site stops as soon as its own e-value or e-relevance crosses its threshold: its later participants are not used."))

  jaspResults[["metaTable"]] <- metaTable

  if (!hasDesign) {
    metaTable$setError(gettextf("The meta-analysis needs a design: %s", .extractErrorMessage(designObj)))
    return()
  }

  if (!ready)
    return()

  results <- .saviIpdComputeResults(jaspResults, dataset, options, designObj)

  if (!is.null(results[["error"]])) {
    metaTable$setError(results[["error"]])
    return()
  }

  result <- results[["result"]]

  # Note: Without stopping the decision is read off at the end
  decision <- if (metaStop) result[["metaStopDecision"]] else {
    if (result[["logMetaE"]] >= log(1 / options[["alphaMeta"]])) 1
    else if (relevanceTest && isTRUE(result[["logMetaERelevance"]] <= log(options[["alphaRelevanceMeta"]]))) -1
    else 0
  }

  metaTable$addRows(list(
    "sites"=length(result[["nSamples"]]),
    "nUsed"=result[["nUsed"]], "nTotal"=result[["settings"]][["nTotal"]],
    "eValue"=exp(result[["logMetaE"]]), "logEValue"=result[["logMetaE"]],
    "eRelevance"=if (relevanceTest) exp(result[["logMetaERelevance"]]),
    "decision"=.saviMetaDecision(decision)))

  if (result[["nExcluded"]] > 0)
    metaTable$addFootnote(gettextf("%s participants with missing values are left out.", result[["nExcluded"]]))
}

.saviIpdTableSites <- function(jaspResults, dataset, options, designObj, ready) {
  if (!isTRUE(options[["sitesTable"]]) || !is.null(jaspResults[["sitesTable"]]))
    return()

  hasDesign <- !isTryError(designObj)
  relevanceTest <- hasDesign && isTRUE(designObj[["relevanceTest"]])

  sitesTable <- createJaspTable(title=gettext("Sites"))
  sitesTable$dependOn(c(.saviIpdDataOptions, "sitesTable"))
  sitesTable$showSpecifiedColumnsOnly <- TRUE
  sitesTable$position <- 4

  sitesTable$addColumnInfo(name="site", title=gettext("Site"), type="string")
  sitesTable$addColumnInfo(name="n", title=gettext("N used"), type="integer")
  sitesTable$addColumnInfo(name="eValue", title=gettext("e-value"), type="number")

  if (relevanceTest)
    sitesTable$addColumnInfo(name="eRelevance", title=gettext("e-relevance"), type="number")

  sitesTable$addColumnInfo(name="threshold", title=gettext("Own threshold"), type="string")

  if (hasDesign)
    sitesTable$addFootnote(gettextf(
      "Own threshold: whether the e-value of the site alone is at least 1/\u03B1 = %s, or its e-relevance at most its threshold. This is for information: the decision is that of the meta-analysis.",
      format(1 / designObj[["alpha"]], digits=4)))

  jaspResults[["sitesTable"]] <- sitesTable

  if (!ready || !hasDesign)
    return()

  results <- .saviIpdComputeResults(jaspResults, dataset, options, designObj)

  # Note: The main table shows the error
  if (!is.null(results[["error"]]))
    return()

  result <- results[["result"]]
  stopDecision <- result[["stopDecision"]]

  rows <- data.frame(
    "site"=names(result[["nSamples"]]), "n"=unname(result[["nSamples"]]),
    "eValue"=exp(unname(result[["logEValues"]])),
    "threshold"=ifelse(stopDecision == 1, gettext("Effect"),
                       ifelse(stopDecision == -1, gettext("Smaller than relevant"), gettext("Not reached"))),
    stringsAsFactors=FALSE)

  if (relevanceTest)
    rows[["eRelevance"]] <- exp(unname(result[["logERelevance"]]))

  sitesTable$setData(rows)
}

.saviIpdPlot <- function(jaspResults, dataset, options, designObj, ready) {
  if (!isTRUE(options[["eValuePlot"]]) || !is.null(jaspResults[["eValuePlot"]]))
    return()

  jaspPlot <- createJaspPlot(title=gettext("E-Value Sequences"), width=530, height=400)
  jaspPlot$dependOn(c(.saviIpdDataOptions, "eValuePlot"))
  jaspPlot$position <- 5

  # Note: Without variables or design this is the placeholder plot
  jaspResults[["eValuePlot"]] <- jaspPlot

  if (!ready || isTryError(designObj))
    return()

  results <- .saviIpdComputeResults(jaspResults, dataset, options, designObj)

  if (!is.null(results[["error"]])) {
    jaspPlot$setError(results[["error"]])
    return()
  }

  .saviMetaBasePlot(jaspPlot, results[["result"]])
}
