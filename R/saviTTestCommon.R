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

# Savi t-tests: one sample, paired samples and independent samples
#
# The three analyses share this file. An analysis has two steps, as in a
# preregistered study:
#
#   1. Design: fixed before the data are seen, see .saviDesign()
#   2. Test:   the data analysed with that design, see
#              .saviTTestComputeTableResults()
#
# The functions without jaspResults (.saviTTestDesignFromOptions,
# .saviTTestComputeRow) only use safestats, and can be run and tested
# outside of JASP.

# The options that define the design. The design, and everything that is
# computed with it, depends on these.
.saviTTestDesignOptions <- c(
  "designSource", "designFile", "designScenario", "minimalEffectSize",
  "powerSpecified", "power", "plannedSampleSize", "plannedSampleSize2",
  "alternative", "alpha", "relevanceTest", "alphaRelevance", "sigmaKnown",
  "sigma", "eType", "numberOfSimulations", "setSeed", "seed",
  "equalVariances")

.saviTTestType <- function(type) {
  switch(type, "one-sample"="oneSample", "paired"="paired",
         "independent"="twoSample")
}

# Main function, shared by the three analyses ----
.saviTTestMain <- function(jaspResults, dataset, options, type) {
  ready <- switch(
    type,
    "one-sample"=length(options[["dependent"]]) > 0,
    "paired"=length(.saviTTestPairs(options)) > 0,
    "independent"=length(options[["dependent"]]) > 0 &&
      !identical(options[["group"]], ""))

  # Step 1: the design, which does not need data
  designObj <- .saviDesign(
    jaspResults, options, designOptions=.saviTTestDesignOptions,
    makeDesign=function(pb) .saviTTestDesignFromOptions(options, type, pb=pb))

  .saviDesignTable(jaspResults, options, designObj, .saviTTestDesignOptions)
  .saviDesignPlot(jaspResults, options, designObj, .saviTTestDesignOptions)

  # Step 2: the test
  if (ready)
    .saviTTestCheckErrors(dataset, options, type)

  .saviTTestMainTable(jaspResults, dataset, options, designObj, ready, type)
  .saviTTestDescriptivesTable(jaspResults, dataset, options, designObj, ready, type)
  .saviTTestEValuePlots(jaspResults, dataset, options, designObj, ready, type)

  return()
}

.saviTTestPairs <- function(options) {
  pairs <- options[["pairs"]]

  Filter(function(pair) {
    length(pair) == 2 && !identical(pair[[1]], "") && !identical(pair[[2]], "")
  }, pairs)
}

.saviTTestCheckErrors <- function(dataset, options, type) {
  if (type == "independent") {
    .hasErrors(dataset, type="factorLevels",
               factorLevels.target=options[["group"]],
               factorLevels.amount="!= 2", exitAnalysisIfErrors=TRUE)
  }

  variables <- if (type == "paired") unique(unlist(.saviTTestPairs(options))) else
    unlist(options[["dependent"]])

  .hasErrors(dataset, type="infinity", all.target=variables,
             exitAnalysisIfErrors=TRUE)
}

# Step 1: Design ----

# From the options to a safestats design. Without jaspResults, so that it
# can be tested outside of JASP.
#
# The scenarios are those of the help file of safestats::designSaviT:
#   sampleSize: 1.a given deltaMin and power, 1.b given deltaMin only
#   power:      2   given deltaMin and nPlan
#   effectSize: 3.a given nPlan and power,    3.b given nPlan only
.saviTTestDesignFromOptions <- function(options, type, pb=FALSE) {
  if (identical(options[["designSource"]], "file"))
    return(.saviDesignFromFile(options, testNames=c("T-Test", "Z-Test"),
                               testType=.saviTTestType(type)))

  scenario <- options[["designScenario"]]
  sigmaKnown <- isTRUE(options[["sigmaKnown"]])
  relevanceTest <- isTRUE(options[["relevanceTest"]])

  deltaMin <- if (scenario != "effectSize") options[["minimalEffectSize"]]
  power <- if (scenario != "power" && isTRUE(options[["powerSpecified"]])) options[["power"]]

  nPlan <- if (scenario != "sampleSize") {
    if (type == "independent")
      c(options[["plannedSampleSize"]], options[["plannedSampleSize2"]])
    else
      options[["plannedSampleSize"]]
  }

  makeDesign <- function(relevanceTest, pb=FALSE) {
    someArgs <- list(
      power=power, nPlan=nPlan, alpha=options[["alpha"]],
      alternative=options[["alternative"]], testType=.saviTTestType(type),
      eType=options[["eType"]], relevanceTest=relevanceTest,
      alphaRelevance=if (relevanceTest) options[["alphaRelevance"]],
      seed=if (isTRUE(options[["setSeed"]])) options[["seed"]],
      nSim=options[["numberOfSimulations"]], pb=pb)

    # Note: With a known standard deviation the test is a z-test, of which
    # the minimal effect is a mean difference: delta times sigma
    if (sigmaKnown)
      do.call(safestats::designSaviZ, c(someArgs, list(
        meanDiffMin=if (!is.null(deltaMin)) deltaMin * options[["sigma"]],
        sigma=options[["sigma"]])))
    else
      do.call(safestats::designSaviT, c(someArgs, list(
        deltaMin=deltaMin, varEqual=!isFALSE(options[["equalVariances"]]))))
  }

  # Note: In scenario 3 the relevance test refers to the minimal effect size
  # that the design finds
  makeDesign(relevanceTest, pb=pb)
}

# A saved design, the preregistration, of one of the given tests
.saviDesignFromFile <- function(options, testNames, testType=NULL) {
  designFile <- options[["designFile"]]

  if (is.null(designFile) || identical(designFile, ""))
    stop(gettext("Please select the file of a saved design, under Advanced Design Options."), call.=FALSE)

  designObj <- readRDS(designFile)

  if (!inherits(designObj, "saviDesign") || !(designObj[["testName"]] %in% testNames))
    stop(gettextf("The file does not hold the design of a savi test of this kind (%s).",
                  paste(testNames, collapse=", ")), call.=FALSE)

  if (!is.null(testType) && !identical(designObj[["testType"]], testType))
    stop(gettextf("The saved design is for a %1$s test, and this analysis is a %2$s test.",
                  designObj[["testType"]], testType), call.=FALSE)

  return(designObj)
}

# The design is kept in the state of the analysis, and is only made again
# when one of the design options changes. Shared by all analyses:
# makeDesign(pb) makes the design from the options of the analysis.
.saviDesign <- function(jaspResults, options, designOptions, makeDesign) {
  if (!is.null(jaspResults[["designState"]]))
    return(jaspResults[["designState"]]$object)

  # Note: safestats reports its progress to the progress bar of JASP
  oldOptions <- options("safestats.progressBar"=.saviProgressBarJasp)
  on.exit(options(oldOptions), add=TRUE)

  designObj <- try(makeDesign(pb=TRUE), silent=TRUE)

  designState <- createJaspState(designObj)
  designState$dependOn(designOptions)
  jaspResults[["designState"]] <- designState

  # Note: Saving the design is the preregistration. It is saved again when
  # the path or the design changes.
  savePath <- options[["designSavePath"]]

  if (!isTryError(designObj) && !is.null(savePath) && !identical(savePath, "") &&
      is.null(jaspResults[["designSaved"]])) {
    saved <- try(saveRDS(designObj, file=savePath), silent=TRUE)

    savedState <- createJaspState(!isTryError(saved))
    savedState$dependOn(c(designOptions, "designSavePath"))
    jaspResults[["designSaved"]] <- savedState
  }

  return(designObj)
}

# safestats calls this function for a progress bar, see
# safestats::createSaviProgressBar()
.saviProgressBarJasp <- function(title) {
  nTicks <- 100L
  nDone <- 0L

  startProgressbar(nTicks, title)

  list(
    "update"=function(fraction) {
      nNow <- as.integer(floor(nTicks * min(max(fraction, 0), 1)))

      while (nDone < nNow) {
        progressbarTick()
        nDone <<- nDone + 1L
      }
    },
    "close"=function() invisible(NULL))
}

# The design as it is printed in R, see print.saviDesign() in safestats:
# a list of blocks, each with a title and the rows "name = value", and the
# notes below them. Without jaspResults.
.saviDesignPrintBlocks <- function(designObj) {
  lines <- utils::capture.output(print(designObj))
  lines <- lines[nzchar(trimws(lines))]

  blocks <- list()
  notes <- character(0)

  for (line in lines) {
    position <- regexpr(" = ", line, fixed=TRUE)

    if (grepl("^(Note|Timestamp):", trimws(line))) {
      # The notes below the blocks can hold " = " too
      notes <- c(notes, trimws(line))
    } else if (startsWith(line, "\t")) {
      # The title of a block, for instance "Savi One Sample T-Test Design"
      blocks[[length(blocks) + 1]] <- list(
        "title"=trimws(line), "setting"=character(0), "value"=character(0))
    } else if (position > 0 && length(blocks) > 0) {
      k <- length(blocks)
      blocks[[k]][["setting"]] <- c(blocks[[k]][["setting"]],
                                    trimws(substr(line, 1, position - 1)))
      blocks[[k]][["value"]] <- c(blocks[[k]][["value"]],
                                  trimws(substr(line, position + 3, nchar(line))))
    } else {
      notes <- c(notes, trimws(line))
    }
  }

  list("blocks"=blocks, "notes"=notes)
}

# The design is always shown: it is what the test is run with
.saviDesignTable <- function(jaspResults, options, designObj, designOptions) {
  if (!is.null(jaspResults[["designContainer"]]))
    return()

  designContainer <- createJaspContainer(title=gettext("Design"))
  designContainer$dependOn(c(designOptions, "designSavePath", "designPlot"))
  designContainer$position <- 1
  jaspResults[["designContainer"]] <- designContainer

  if (isTryError(designObj)) {
    designTable <- createJaspTable(title=gettext("Savi Design"))
    designTable$addColumnInfo(name="setting", title="", type="string")
    designTable$addColumnInfo(name="value", title="", type="string")
    designTable$setError(.extractErrorMessage(designObj))
    designContainer[["designTable1"]] <- designTable
    return()
  }

  printed <- .saviDesignPrintBlocks(designObj)

  for (k in seq_along(printed[["blocks"]])) {
    block <- printed[["blocks"]][[k]]

    designTable <- createJaspTable(title=block[["title"]])
    designTable$addColumnInfo(name="setting", title="", type="string")
    designTable$addColumnInfo(name="value", title="", type="string")
    designTable$showSpecifiedColumnsOnly <- TRUE
    designTable$addCitation(.saviCitation())
    designTable$setData(data.frame("setting"=block[["setting"]],
                                   "value"=block[["value"]],
                                   stringsAsFactors=FALSE))

    # Note: The notes of the design go with its first table
    if (k == 1) {
      for (note in printed[["notes"]])
        designTable$addFootnote(note)

      if (!is.null(designObj[["jaspNote"]]))
        designTable$addFootnote(designObj[["jaspNote"]])

      if (identical(options[["designSource"]], "file"))
        designTable$addFootnote(gettext("The design was loaded from a file."))

      if (isTRUE(options[["designPlot"]]) && !.saviDesignHasStoppingTimes(designObj))
        designTable$addFootnote(gettext("There is no plot of stopping times: only a design that computes the sample size or the power has simulated studies to show."))

      savedState <- jaspResults[["designSaved"]]

      if (!is.null(savedState))
        designTable$addFootnote(
          if (isTRUE(savedState$object)) gettextf("The design is saved as %s.", options[["designSavePath"]])
          else gettextf("The design could not be saved as %s.", options[["designSavePath"]]))
    }

    designContainer[[paste0("designTable", k)]] <- designTable
  }
}

# Whether the design has simulated studies to plot: not for a design that
# only defines the e-variable (scenario 1.b and 3.b)
.saviDesignHasStoppingTimes <- function(designObj) {
  !isTryError(designObj) && !is.null(designObj[["nPlan"]]) &&
    !is.null(tryCatch(safestats::ggplotSaviDesign(designObj),
                      error=function(e) NULL, warning=function(w) NULL))
}

.saviDesignPlot <- function(jaspResults, options, designObj, designOptions) {
  if (!isTRUE(options[["designPlot"]]) || !is.null(jaspResults[["designPlot"]]))
    return()

  # Note: A design without simulated studies has nothing to plot. The
  # design table then says so, instead of an empty plot with an error.
  if (isTryError(designObj) || !.saviDesignHasStoppingTimes(designObj))
    return()

  designPlot <- createJaspPlot(title=gettext("Stopping Times Under the Design"),
                               width=480, height=320)
  designPlot$dependOn(c(designOptions, "designPlot"))
  designPlot$position <- 2

  jaspResults[["designPlot"]] <- designPlot

  # Note: The plot is drawn here, and not passed on as a plot recipe: the
  # arguments of a recipe can't hold functions or environments, which a
  # design and a test of safestats do.
  plotObject <- try(.drawSaviDesignPlot(designObj), silent=TRUE)

  if (isTryError(plotObject))
    designPlot$setError(.extractErrorMessage(plotObject))
  else
    designPlot$plotObject <- plotObject
}

# Step 2: Test ----

# The data of one row of the main table. Without jaspResults.
.saviTTestData <- function(dataset, variable, options, type) {
  if (type == "one-sample") {
    x <- dataset[[variable]]
    return(list("x"=x[!is.na(x)], "y"=NULL, "name"=variable))
  }

  if (type == "paired") {
    x <- dataset[[variable[[1]]]]
    y <- dataset[[variable[[2]]]]
    isComplete <- stats::complete.cases(x, y)

    return(list("x"=x[isComplete], "y"=y[isComplete],
                "name"=paste(variable[[1]], "-", variable[[2]])))
  }

  outcome <- dataset[[variable]]
  group <- as.factor(dataset[[options[["group"]]]])
  isComplete <- !is.na(outcome) & !is.na(group)

  outcome <- outcome[isComplete]
  group <- droplevels(group[isComplete])
  groupLevels <- levels(group)

  # Note: The order of the rows is the order of arrival of the two groups
  list("x"=outcome[group == groupLevels[1]], "y"=outcome[group == groupLevels[2]],
       "groupOrder"=as.integer(group), "groupLevels"=groupLevels,
       "name"=variable)
}

# The test of one variable (or pair). Without jaspResults.
.saviTTestComputeRow <- function(dataset, variable, options, designObj, type) {
  someData <- .saviTTestData(dataset, variable, options, type)

  # Note: The design defines the test: a z-test if sigma is known
  result <- if (identical(designObj[["testName"]], "Z-Test"))
    safestats::saviZTest(
      x=someData[["x"]], y=someData[["y"]], designObj=designObj,
      paired=type == "paired",
      ciValue=options[["confidenceSequenceLevel"]],
      sequential=TRUE, groupOrder=someData[["groupOrder"]])
  else
    safestats::saviTTest(
      x=someData[["x"]], y=someData[["y"]], designObj=designObj,
      paired=type == "paired",
      varEqual=!isFALSE(options[["equalVariances"]]),
      ciValue=options[["confidenceSequenceLevel"]],
      sequential=TRUE, groupOrder=someData[["groupOrder"]])

  result[["variableName"]] <- someData[["name"]]
  result[["groupLevels"]] <- someData[["groupLevels"]]
  return(result)
}

# From a test to a row of the main table. Without jaspResults.
.saviTTestRow <- function(result, designObj) {
  alpha <- designObj[["alpha"]]
  eValue <- unname(result[["eValue"]])
  relevanceTest <- isTRUE(designObj[["relevanceTest"]])
  eRelevance <- if (relevanceTest) unname(result[["eRelevance"]]) else NA_real_
  alphaRelevance <- if (relevanceTest) designObj[["relevanceTestSim"]][["alpha"]] else NA_real_

  decision <- if (eValue >= 1 / alpha) gettext("Reject the null")
  else if (relevanceTest && eRelevance <= alphaRelevance) gettext("Smaller than relevant")
  else gettext("No decision yet")

  list(
    "variable"=result[["variableName"]],
    "statistic"=unname(result[["statistic"]]),
    "n1"=unname(result[["n"]][1]),
    "n2"=if (length(result[["n"]]) > 1) unname(result[["n"]][2]) else NA,
    "eValue"=eValue,
    "eRelevance"=eRelevance,
    "decision"=decision,
    "estimate"=unname(result[["meanObs"]]),
    "lower"=if (is.null(result[["confSeq"]])) NA_real_ else result[["confSeq"]][1],
    "upper"=if (is.null(result[["confSeq"]])) NA_real_ else result[["confSeq"]][2])
}

.saviTTestVariables <- function(options, type) {
  if (type == "paired") .saviTTestPairs(options) else as.list(unlist(options[["dependent"]]))
}

.saviTTestDataOptions <- function(type) {
  c(.saviTTestDesignOptions, "confidenceSequenceLevel",
    if (type == "paired") "pairs" else "dependent",
    if (type == "independent") "group")
}

# Results functions ----

# The tests of all variables, computed once and kept in the state of the
# analysis. Each entry has the row of the main table, and the test itself
# for the plots. An entry with error holds the message instead.
.saviTTestComputeTableResults <- function(jaspResults, dataset, options, designObj, type) {
  if (!is.null(jaspResults[["saviTTestResults"]]))
    return(jaspResults[["saviTTestResults"]]$object)

  results <- list()

  for (variable in .saviTTestVariables(options, type)) {
    name <- .saviTTestVariableName(variable)

    test <- try(.saviTTestComputeRow(dataset, variable, options, designObj, type),
                silent=TRUE)

    results[[name]] <- if (isTryError(test))
      list("row"=list("variable"=name), "error"=.extractErrorMessage(test))
    else
      list("row"=.saviTTestRow(test, designObj), "test"=test)
  }

  # Save results to state
  jaspResults[["saviTTestResults"]] <- createJaspState(results)
  jaspResults[["saviTTestResults"]]$dependOn(.saviTTestDataOptions(type))

  # Return results object
  return(results)
}

.saviTTestVariableName <- function(variable) {
  paste(unlist(variable), collapse=" - ")
}

# Output functions ----
.saviTTestMainTable <- function(jaspResults, dataset, options, designObj, ready, type) {
  if (!is.null(jaspResults[["ttest"]]))
    return()

  # Create table
  hasDesign <- !isTryError(designObj)
  isZTest <- hasDesign && identical(designObj[["testName"]], "Z-Test")

  title <- switch(type,
                  "one-sample"=if (isZTest) gettext("Savi One Sample Z-Test") else gettext("Savi One Sample T-Test"),
                  "paired"=if (isZTest) gettext("Savi Paired Samples Z-Test") else gettext("Savi Paired Samples T-Test"),
                  "independent"=if (isZTest) gettext("Savi Independent Samples Z-Test") else gettext("Savi Independent Samples T-Test"))

  ttest <- createJaspTable(title=title)
  ttest$dependOn(c(.saviTTestDataOptions(type), "confidenceSequence"))
  ttest$showSpecifiedColumnsOnly <- TRUE
  ttest$position <- 3
  ttest$addCitation(.saviCitation())

  relevanceTest <- hasDesign && isTRUE(designObj[["relevanceTest"]])

  # Add columns to table
  ttest$addColumnInfo(name="variable", title="", type="string", combine=TRUE)
  ttest$addColumnInfo(name="statistic", title=if (isZTest) gettext("z") else gettext("t"), type="number")

  if (type == "independent") {
    ttest$addColumnInfo(name="n1", title=gettext("n\u2081"), type="integer")
    ttest$addColumnInfo(name="n2", title=gettext("n\u2082"), type="integer")
  } else {
    ttest$addColumnInfo(name="n1", title=gettext("n"), type="integer")
  }

  ttest$addColumnInfo(name="eValue", title=gettext("e-value"), type="number")

  if (relevanceTest)
    ttest$addColumnInfo(name="eRelevance", title=gettext("e-relevance"), type="number")

  ttest$addColumnInfo(name="decision", title=gettext("Decision"), type="string")

  estimateTitle <- if (type == "one-sample") gettext("Mean") else gettext("Mean Difference")
  ttest$addColumnInfo(name="estimate", title=estimateTitle, type="number")

  if (isTRUE(options[["confidenceSequence"]])) {
    overtitle <- gettextf("%1$s%% Confidence Sequence", 100 * options[["confidenceSequenceLevel"]])
    ttest$addColumnInfo(name="lower", title=gettext("Lower"), type="number", overtitle=overtitle)
    ttest$addColumnInfo(name="upper", title=gettext("Upper"), type="number", overtitle=overtitle)
  }

  # Add footnote: the decision rule of the design
  if (hasDesign)
    ttest$addFootnote(gettextf(
      "The null hypothesis is rejected as soon as the e-value is at least 1/\u03B1 = %1$s. This holds at any moment: the data may be analysed after each observation, and the study may be stopped or continued.",
      format(1 / designObj[["alpha"]], digits=4)))

  jaspResults[["ttest"]] <- ttest

  # Note: Without a design there is no test
  if (!hasDesign) {
    ttest$setError(gettextf("The test needs a design: %s", .extractErrorMessage(designObj)))
    return()
  }

  if (!ready)
    return()

  ttest$setExpectedSize(length(.saviTTestVariables(options, type)))

  # Compute the results and fill the table
  results <- .saviTTestComputeTableResults(jaspResults, dataset, options, designObj, type)
  .saviTTestFillTableMain(ttest, results, type)
}

.saviTTestFillTableMain <- function(ttest, results, type) {
  for (name in names(results)) {
    result <- results[[name]]

    # Note: One row per variable, thus, each row is a new group
    ttest$addRows(c(list(.isNewGroup=TRUE), result[["row"]]), rowNames=name)

    if (!is.null(result[["error"]]))
      ttest$addFootnote(result[["error"]], colNames="eValue", rowNames=name)
  }

  groupLevels <- NULL

  for (result in results)
    if (is.null(groupLevels))
      groupLevels <- result[["test"]][["groupLevels"]]

  if (type == "independent" && !is.null(groupLevels))
    ttest$addFootnote(gettextf(
      "The mean difference is that of group %1$s minus group %2$s.",
      groupLevels[1], groupLevels[2]))
}

.saviTTestDescriptivesTable <- function(jaspResults, dataset, options, designObj, ready, type) {
  if (!isTRUE(options[["descriptives"]]) || !is.null(jaspResults[["descriptivesTable"]]))
    return()

  # Create table
  descriptivesTable <- createJaspTable(title=gettext("Descriptives"))
  descriptivesTable$dependOn(c(if (type == "paired") "pairs" else "dependent",
                               if (type == "independent") "group",
                               "descriptives"))
  descriptivesTable$showSpecifiedColumnsOnly <- TRUE
  descriptivesTable$position <- 4

  # Add columns to table
  descriptivesTable$addColumnInfo(name="variable", title="", type="string", combine=TRUE)

  if (type != "one-sample")
    descriptivesTable$addColumnInfo(name="group", title=gettext("Group"), type="string")

  descriptivesTable$addColumnInfo(name="n", title=gettext("N"), type="integer")
  descriptivesTable$addColumnInfo(name="mean", title=gettext("Mean"), type="number")
  descriptivesTable$addColumnInfo(name="sd", title=gettext("SD"), type="number")

  jaspResults[["descriptivesTable"]] <- descriptivesTable

  if (!ready)
    return()

  variables <- .saviTTestVariables(options, type)
  descriptivesTable$setExpectedSize(length(variables) * (if (type == "one-sample") 1 else 2))

  .saviTTestFillTableDescriptives(descriptivesTable, dataset, variables, options, type)
}

.saviTTestFillTableDescriptives <- function(descriptivesTable, dataset, variables, options, type) {
  for (variable in variables) {
    someData <- .saviTTestData(dataset, variable, options, type)

    groups <- if (type == "one-sample") list(someData[["x"]])
    else list(someData[["x"]], someData[["y"]])

    groupNames <- switch(type,
                         "one-sample"="",
                         "paired"=unlist(variable),
                         "independent"=someData[["groupLevels"]])

    # Note: The name of the variable is shown once, for its first row
    for (k in seq_along(groups))
      descriptivesTable$addRows(list(
        .isNewGroup=k == 1,
        "variable"=.saviTTestVariableName(variable), "group"=groupNames[k],
        "n"=length(groups[[k]]), "mean"=mean(groups[[k]]),
        "sd"=stats::sd(groups[[k]])))
  }
}

.saviTTestEValuePlots <- function(jaspResults, dataset, options, designObj, ready, type) {
  .saviTTestSequencePlots(jaspResults, dataset, options, designObj, ready, type,
                          option="eValuePlot", title=gettext("E-Value Sequences"),
                          position=5, wantConfSeqPlot=FALSE)
  .saviTTestSequencePlots(jaspResults, dataset, options, designObj, ready, type,
                          option="confidenceSequencePlot",
                          title=gettext("Confidence Sequences"),
                          position=6, wantConfSeqPlot=TRUE)
}

# The plots of the sequence of e-values, or of confidence intervals, in the
# order of the rows of the data: one plot per variable
.saviTTestSequencePlots <- function(jaspResults, dataset, options, designObj, ready, type,
                                    option, title, position, wantConfSeqPlot) {
  if (!isTRUE(options[[option]]))
    return()

  containerName <- paste0(option, "s")

  if (is.null(jaspResults[[containerName]])) {
    jaspResults[[containerName]] <- createJaspContainer(title)
    jaspResults[[containerName]]$dependOn(c(
      .saviTTestDesignOptions, "confidenceSequenceLevel", option,
      if (type == "independent") "group"))
    jaspResults[[containerName]]$position <- position
  }

  plotContainer <- jaspResults[[containerName]]

  if (!ready || isTryError(designObj)) {
    # show a placeholder plot if someone wants a plot, but there are no
    # variables, or no design yet
    plotContainer[["placeholder"]] <- createJaspPlot(
      width=480, height=320,
      dependencies=c(if (type == "paired") "pairs" else "dependent"))
    return()
  }

  results <- .saviTTestComputeTableResults(jaspResults, dataset, options, designObj, type)
  variables <- .saviTTestVariables(options, type)

  for (variable in variables) {
    name <- .saviTTestVariableName(variable)

    # If the plot for this variable already exists, we can skip it
    if (!is.null(plotContainer[[name]]))
      next

    plot <- createJaspPlot(title=name, width=480, height=320)

    if (type == "paired")
      plot$dependOn(optionContainsValue=list(pairs=unname(variable)))
    else
      plot$dependOn(optionContainsValue=list(dependent=variable))

    plotContainer[[name]] <- plot

    .saviTTestFillSequencePlot(plot, results[[name]], wantConfSeqPlot)
  }
}

.saviTTestFillSequencePlot <- function(plot, result, wantConfSeqPlot=FALSE) {
  if (!is.null(result[["error"]])) {
    plot$setError(result[["error"]])
    return()
  }

  # Note: Drawn here, and not as a plot recipe, see .saviDesignPlot()
  plotObject <- try(.drawSaviTestPlot(result[["test"]], wantConfSeqPlot),
                    silent=TRUE)

  if (isTryError(plotObject))
    plot$setError(.extractErrorMessage(plotObject))
  else
    plot$plotObject <- plotObject
}

.drawSaviTestPlot <- function(test, wantConfSeqPlot=FALSE) {
  plotObject <- safestats::ggplotSaviTest(test, wantConfSeqPlot=wantConfSeqPlot)

  if (is.null(plotObject))
    stop(if (wantConfSeqPlot) gettext("The test has no confidence sequence.")
         else gettext("The test has no sequence of e-values."), call.=FALSE)

  plotObject + jaspGraphs::themeJaspRaw()
}

.drawSaviDesignPlot <- function(designObj) {
  plotObject <- safestats::ggplotSaviDesign(designObj)

  if (is.null(plotObject))
    stop(gettext("The design has no simulated stopping times. Choose a power or a planned sample size under Planning."),
         call.=FALSE)

  plotObject + jaspGraphs::themeJaspRaw()
}

.saviCitation <- function() {
  paste0("Ly, A., Turner, R. J., Wang, Y., P\u00E9rez-Ortiz, M. F., Boehm, U., ",
         "ter Schure, J., & Gr\u00FCnwald, P. D. (2026). safestats: Safe ",
         "anytime-valid inference [Computer software].")
}
