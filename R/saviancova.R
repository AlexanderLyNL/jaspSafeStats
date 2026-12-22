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

# Savi ANCOVA: one fixed factor, adjusted for covariates, without
# interactions. Without covariates it is a one-way ANOVA.
#
# As for the t-tests there are two steps: the design, see .saviDesign() in
# saviTTestCommon.R, and the test, see .saviAncovaComputeResults(). The
# functions without jaspResults only use safestats.

saviAncovaInternal <- function(jaspResults, dataset = NULL, options, ...) {
  ready <- !identical(options[["dependent"]], "") && length(options[["dependent"]]) > 0 &&
    !identical(options[["fixedFactor"]], "") && length(options[["fixedFactor"]]) > 0

  if (ready)
    .saviAncovaCheckErrors(dataset, options)

  # Step 1: the design
  designObj <- .saviDesign(
    jaspResults, options, designOptions=.saviAncovaDesignOptions,
    makeDesign=function(pb) .saviAncovaDesignFromOptions(options, dataset, ready))

  .saviDesignTable(jaspResults, options, designObj, .saviAncovaDesignOptions)

  # Step 2: the test
  .saviAncovaTableMain(jaspResults, dataset, options, designObj, ready)
  .saviAncovaTableEstimates(jaspResults, dataset, options, designObj, ready)
  .saviAncovaTableDescriptives(jaspResults, dataset, options, ready)
  .saviAncovaPlotEValue(jaspResults, dataset, options, designObj, ready)

  return()
}

# Note: JASP calls this function as long as hasWrappers is false in
# inst/Description.qml. Once the wrappers are generated, this function is
# replaced by the generated file R/saviAncovaWrapper.R.
saviAncova <- function(jaspResults, dataset = NULL, options, ...) {
  saviAncovaInternal(jaspResults, dataset, options, ...)
}

# The options that define the design. With designFromVariables the number
# of groups and of covariates follow the assigned variables, thus, the
# design then depends on these too.
.saviAncovaDesignOptions <- c(
  "designSource", "designFile", "minimalEffectSize", "minimalEffectSizeRule",
  "alpha", "sigmaKnown", "sigma", "designFromVariables", "numberOfGroups",
  "numberOfCovariates", "fixedFactor", "covariates")

.saviAncovaDataOptions <- c(.saviAncovaDesignOptions, "dependent")

# The options of the table of the mean differences
.saviAncovaDifferenceOptions <- c("estimates", "differences", "referenceGroup",
                                  "confidenceSequenceLevel")

.saviAncovaCheckErrors <- function(dataset, options) {
  .hasErrors(dataset, type="factorLevels",
             factorLevels.target=options[["fixedFactor"]],
             factorLevels.amount="< 2", exitAnalysisIfErrors=TRUE)

  .hasErrors(dataset, type="infinity",
             all.target=c(options[["dependent"]], unlist(options[["covariates"]])),
             exitAnalysisIfErrors=TRUE)
}

# The complete rows of the variables of the analysis, with the fixed factor
# as factor. Without jaspResults.
.saviAncovaData <- function(dataset, options) {
  covariates <- unlist(options[["covariates"]])
  columns <- c(options[["dependent"]], options[["fixedFactor"]], covariates)

  someData <- dataset[stats::complete.cases(dataset[, columns, drop=FALSE]),
                      columns, drop=FALSE]
  someData[[options[["fixedFactor"]]]] <- droplevels(as.factor(someData[[options[["fixedFactor"]]]]))

  return(someData)
}

# Step 1: Design ----

# The number of groups and of covariates of the design: those of the
# assigned variables, or those that are fixed beforehand. Without
# jaspResults.
.saviAncovaDesignSize <- function(options, dataset=NULL, ready=FALSE) {
  if (isTRUE(options[["designFromVariables"]]) && ready) {
    someData <- .saviAncovaData(dataset, options)

    return(list("K"=nlevels(someData[[options[["fixedFactor"]]]]),
                "p"=length(unlist(options[["covariates"]]))))
  }

  # Note: The covariates can be assigned before the fixed factor
  nCovariates <- if (isTRUE(options[["designFromVariables"]]) &&
                     length(unlist(options[["covariates"]])) > 0)
    length(unlist(options[["covariates"]])) else options[["numberOfCovariates"]]

  list("K"=options[["numberOfGroups"]], "p"=nCovariates)
}

# From the options to a safestats design. Without jaspResults.
#
# Note: safestats designs these tests from the minimal effect size only
# (scenario 1.b): there is no planned sample size, power or relevance test.
.saviAncovaDesignFromOptions <- function(options, dataset=NULL, ready=FALSE) {
  if (identical(options[["designSource"]], "file"))
    return(.saviDesignFromFile(options, testNames=c("Anova", "Ancova")))

  designSize <- .saviAncovaDesignSize(options, dataset, ready)

  if (designSize[["K"]] < 2)
    stop(gettext("The design needs at least two groups."), call.=FALSE)

  someArgs <- list(
    deltaMin=options[["minimalEffectSize"]], alpha=options[["alpha"]],
    K=designSize[["K"]], sigmaKnown=isTRUE(options[["sigmaKnown"]]),
    deltaMinRule=options[["minimalEffectSizeRule"]])

  # Note: Without covariates the test is a one-way anova
  if (designSize[["p"]] == 0)
    do.call(safestats::designSaviAnova, someArgs)
  else
    do.call(safestats::designSaviAncova, c(someArgs, list(p=designSize[["p"]])))
}

# Step 2: Test ----

# Whether the data agree with the design: the same number of groups and of
# covariates. Returns the message of the disagreement, or NULL. Without
# jaspResults.
.saviAncovaDesignMismatch <- function(designObj, someData, options) {
  nGroups <- nlevels(someData[[options[["fixedFactor"]]]])
  nCovariates <- length(unlist(options[["covariates"]]))

  designK <- designObj[["K"]]
  designP <- if (is.null(designObj[["p"]])) 0 else designObj[["p"]]

  if (identical(as.numeric(designK), as.numeric(nGroups)) &&
      identical(as.numeric(designP), as.numeric(nCovariates)))
    return(NULL)

  gettextf("The design is for %1$s groups and %2$s covariates, and the assigned variables have %3$s groups and %4$s covariates. Change the design, or the variables.",
           designK, designP, nGroups, nCovariates)
}

# The test. Without jaspResults.
.saviAncovaCompute <- function(dataset, options, designObj) {
  someData <- .saviAncovaData(dataset, options)

  mismatch <- .saviAncovaDesignMismatch(designObj, someData, options)

  if (!is.null(mismatch))
    stop(mismatch, call.=FALSE)

  covariates <- unlist(options[["covariates"]])
  sigma <- if (isTRUE(designObj[["sigmaKnown"]])) options[["sigma"]]

  test <- if (length(covariates) == 0)
    safestats::saviAnovaOne(
      data=someData, outcome=options[["dependent"]],
      group=options[["fixedFactor"]], designObj=designObj, sigma=sigma,
      sequential=TRUE)
  else
    safestats::saviAncovaOne(
      data=someData, outcome=options[["dependent"]],
      group=options[["fixedFactor"]], covariates=covariates,
      designObj=designObj, sigma=sigma, sequential=TRUE)

  test[["groupLevels"]] <- levels(someData[[options[["fixedFactor"]]]])
  return(test)
}

# Results functions ----

# The test, computed once and kept in the state of the analysis: the row of
# the main table, the rows of the estimates, and the test for the plot. With
# an error it holds the message instead.
.saviAncovaComputeResults <- function(jaspResults, dataset, options, designObj) {
  if (!is.null(jaspResults[["saviAncovaResults"]]))
    return(jaspResults[["saviAncovaResults"]]$object)

  test <- try(.saviAncovaCompute(dataset, options, designObj), silent=TRUE)

  results <- if (isTryError(test)) {
    list("error"=.extractErrorMessage(test))
  } else {
    eValue <- unname(test[["eValue"]])
    estimates <- test[["estimate"]]

    list(
      "row"=list(
        "cases"=options[["fixedFactor"]],
        "groups"=length(test[["n"]]),
        "n"=sum(test[["n"]]),
        "eValue"=eValue,
        "logEValue"=unname(test[["logEValue"]]),
        "decision"=if (eValue >= 1 / designObj[["alpha"]]) gettext("Reject the null")
        else gettext("No decision yet")),
      "estimates"=data.frame(
        "parameter"=names(estimates), "estimate"=unname(estimates),
        stringsAsFactors=FALSE),
      "test"=test)
  }

  # Save results to state
  jaspResults[["saviAncovaResults"]] <- createJaspState(results)
  jaspResults[["saviAncovaResults"]]$dependOn(.saviAncovaDataOptions)

  # Return results object
  return(results)
}

# Output functions ----
.saviAncovaTableMain <- function(jaspResults, dataset, options, designObj, ready) {
  if (!is.null(jaspResults[["ancovaTable"]]))
    return()

  hasDesign <- !isTryError(designObj)
  isAnova <- if (hasDesign) identical(designObj[["testName"]], "Anova")
  else length(unlist(options[["covariates"]])) == 0

  # Create table
  ancovaTable <- createJaspTable(
    title=if (isAnova) gettext("Savi One-Way ANOVA") else gettext("Savi ANCOVA"))
  ancovaTable$dependOn(.saviAncovaDataOptions)
  ancovaTable$showSpecifiedColumnsOnly <- TRUE
  ancovaTable$position <- 3
  ancovaTable$addCitation(.saviCitation())

  # Add columns to table
  ancovaTable$addColumnInfo(name="cases", title=gettext("Cases"), type="string")
  ancovaTable$addColumnInfo(name="groups", title=gettext("Groups"), type="integer")
  ancovaTable$addColumnInfo(name="n", title=gettext("N"), type="integer")
  ancovaTable$addColumnInfo(name="eValue", title=gettext("e-value"), type="number")
  ancovaTable$addColumnInfo(name="logEValue", title=gettext("log(e-value)"), type="number")
  ancovaTable$addColumnInfo(name="decision", title=gettext("Decision"), type="string")

  # Add footnote: the decision rule of the design
  if (hasDesign)
    ancovaTable$addFootnote(gettextf(
      "The null hypothesis that all group means are equal is rejected as soon as the e-value is at least 1/\u03B1 = %1$s. This holds at any moment: the data may be analysed after each observation, and the study may be stopped or continued.",
      format(1 / designObj[["alpha"]], digits=4)))

  covariates <- unlist(options[["covariates"]])

  if (length(covariates) > 0)
    ancovaTable$addFootnote(gettextf(
      "The group means are adjusted for: %s. The model has no interactions.",
      paste(covariates, collapse=", ")))

  jaspResults[["ancovaTable"]] <- ancovaTable

  # Note: Without a design there is no test
  if (!hasDesign) {
    ancovaTable$setError(gettextf("The test needs a design: %s", .extractErrorMessage(designObj)))
    return()
  }

  if (!ready)
    return()

  ancovaTable$setExpectedSize(1)

  # Compute the results and fill the table
  results <- .saviAncovaComputeResults(jaspResults, dataset, options, designObj)

  if (!is.null(results[["error"]])) {
    ancovaTable$setError(results[["error"]])
    return()
  }

  ancovaTable$addRows(results[["row"]])
}

.saviAncovaTableEstimates <- function(jaspResults, dataset, options, designObj, ready) {
  if (!isTRUE(options[["estimates"]]) || !is.null(jaspResults[["estimatesTable"]]))
    return()

  hasCovariates <- length(unlist(options[["covariates"]])) > 0
  pairwise <- identical(options[["differences"]], "pairwise")
  level <- options[["confidenceSequenceLevel"]]

  # Create table
  estimatesTable <- createJaspTable(
    title=if (hasCovariates) gettext("Adjusted Mean Differences") else gettext("Mean Differences"))
  estimatesTable$dependOn(c(.saviAncovaDataOptions, .saviAncovaDifferenceOptions))
  estimatesTable$showSpecifiedColumnsOnly <- TRUE
  estimatesTable$position <- 4

  # Add columns to table
  #
  # Note: The differences are listed per reference group, of which the name
  # is shown once. All pairs thus read as an indented list.
  overTitle <- gettextf("%s%% Confidence Sequence", format(100 * level))

  estimatesTable$addColumnInfo(name="reference", title=gettext("Compared with"), type="string", combine=TRUE)
  estimatesTable$addColumnInfo(name="group", title=gettext("Group"), type="string")
  estimatesTable$addColumnInfo(name="estimate", title=gettext("Mean Difference"), type="number")
  estimatesTable$addColumnInfo(name="lower", title=gettext("Lower"), type="number", overtitle=overTitle)
  estimatesTable$addColumnInfo(name="upper", title=gettext("Upper"), type="number", overtitle=overTitle)

  estimatesTable$addFootnote(gettext(
    "Mean difference: the group minus the group it is compared with. The intervals hold simultaneously for all differences, and at any sample size: no correction for multiple comparisons is needed."))

  jaspResults[["estimatesTable"]] <- estimatesTable

  if (!ready || isTryError(designObj))
    return()

  results <- .saviAncovaComputeResults(jaspResults, dataset, options, designObj)

  # Note: The main table shows the error
  if (!is.null(results[["error"]]))
    return()

  contrasts <- try(.saviAncovaContrasts(results[["test"]], options), silent=TRUE)

  if (isTryError(contrasts)) {
    estimatesTable$setError(.extractErrorMessage(contrasts))
    return()
  }

  .saviAncovaFillTableEstimates(estimatesTable, contrasts)
}

# The mean differences with their marginal confidence sequences, see
# safestats::saviContrasts(). Without jaspResults.
.saviAncovaContrasts <- function(test, options) {
  reference <- options[["referenceGroup"]]

  # Note: Without a choice, or with a choice of an earlier fixed factor, the
  # reference is the first group
  if (is.null(reference) || identical(reference, "") ||
      !(reference %in% test[["groupLevels"]]))
    reference <- NULL

  safestats::saviContrasts(
    test, type=if (identical(options[["differences"]], "pairwise")) "pairwise" else "reference",
    reference=reference, ciValue=options[["confidenceSequenceLevel"]])
}

.saviAncovaFillTableEstimates <- function(estimatesTable, contrasts) {
  tab <- contrasts[["table"]]

  for (i in seq_len(nrow(tab))) {
    estimatesTable$addRows(list(
      .isNewGroup=i == 1 || tab[["reference"]][i] != tab[["reference"]][i - 1],
      "reference"=tab[["reference"]][i], "group"=tab[["group"]][i],
      "estimate"=tab[["estimate"]][i], "lower"=tab[["lower"]][i],
      "upper"=tab[["upper"]][i]))
  }

  if (!isTRUE(contrasts[["bounded"]]))
    estimatesTable$addFootnote(gettext(
      "There are not enough data yet for bounded intervals."))
}

.saviAncovaTableDescriptives <- function(jaspResults, dataset, options, ready) {
  if (!isTRUE(options[["descriptives"]]) || !is.null(jaspResults[["descriptivesTable"]]))
    return()

  # Create table
  descriptivesTable <- createJaspTable(title=gettext("Descriptives"))
  descriptivesTable$dependOn(c("dependent", "fixedFactor", "covariates", "descriptives"))
  descriptivesTable$showSpecifiedColumnsOnly <- TRUE
  descriptivesTable$position <- 5

  # Add columns to table
  descriptivesTable$addColumnInfo(name="variable", title="", type="string", combine=TRUE)
  descriptivesTable$addColumnInfo(name="group", title=gettext("Group"), type="string")
  descriptivesTable$addColumnInfo(name="n", title=gettext("N"), type="integer")
  descriptivesTable$addColumnInfo(name="mean", title=gettext("Mean"), type="number")
  descriptivesTable$addColumnInfo(name="sd", title=gettext("SD"), type="number")

  jaspResults[["descriptivesTable"]] <- descriptivesTable

  if (!ready)
    return()

  someData <- .saviAncovaData(dataset, options)
  groups <- someData[[options[["fixedFactor"]]]]
  variables <- c(options[["dependent"]], unlist(options[["covariates"]]))

  descriptivesTable$setExpectedSize(length(variables) * nlevels(groups))

  .saviAncovaFillTableDescriptives(descriptivesTable, someData, variables, groups)
}

.saviAncovaFillTableDescriptives <- function(descriptivesTable, someData, variables, groups) {
  for (variable in variables) {
    # Note: The name of the variable is shown once, for its first group
    for (level in levels(groups)) {
      values <- someData[[variable]][groups == level]

      descriptivesTable$addRows(list(
        .isNewGroup=level == levels(groups)[1],
        "variable"=variable, "group"=level, "n"=length(values),
        "mean"=mean(values), "sd"=stats::sd(values)))
    }
  }
}

.saviAncovaPlotEValue <- function(jaspResults, dataset, options, designObj, ready) {
  if (!isTRUE(options[["eValuePlot"]]) || !is.null(jaspResults[["eValuePlot"]]))
    return()

  eValuePlot <- createJaspPlot(title=gettext("E-Value Sequence"), width=480, height=320)
  eValuePlot$dependOn(c(.saviAncovaDataOptions, "eValuePlot"))
  eValuePlot$position <- 6

  # Note: Without variables or design this is the placeholder plot
  jaspResults[["eValuePlot"]] <- eValuePlot

  if (!ready || isTryError(designObj))
    return()

  results <- .saviAncovaComputeResults(jaspResults, dataset, options, designObj)

  if (!is.null(results[["error"]])) {
    eValuePlot$setError(results[["error"]])
    return()
  }

  # Note: Drawn here, and not as a plot recipe, see .saviDesignPlot()
  plotObject <- try(.drawSaviTestPlot(results[["test"]]), silent=TRUE)

  if (isTryError(plotObject))
    eValuePlot$setError(.extractErrorMessage(plotObject))
  else
    eValuePlot$plotObject <- plotObject
}
