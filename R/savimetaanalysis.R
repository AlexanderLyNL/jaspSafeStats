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


# Savi meta-analysis of summary statistics: one row per study, in the order
# in which the studies became available, see safestats::saviMa().

saviMetaAnalysisInternal <- function(jaspResults, dataset = NULL, options, ...) {
  variables <- .saviMaVariables(options)
  ready <- all(vapply(variables[["required"]], function(v) !is.null(v) && !identical(v, ""), logical(1))) &&
    length(variables[["required"]]) > 0

  if (ready)
    .saviMaCheckErrors(dataset, variables)

  # Step 1: the design of one study
  designObj <- .saviDesign(
    jaspResults, options, designOptions=c(.saviMetaDesignOptions, "measure"),
    makeDesign=function(pb) .saviMaDesignFromOptions(options))

  .saviDesignTable(jaspResults, options, designObj, c(.saviMetaDesignOptions, "measure"))

  # Step 2: the meta-analysis
  .saviMaTableMain(jaspResults, dataset, options, designObj, ready)
  .saviMaTableStudies(jaspResults, dataset, options, designObj, ready)
  .saviMaPlots(jaspResults, dataset, options, designObj, ready)

  return()
}

# Note: JASP calls this function as long as hasWrappers is false in
# inst/Description.qml.
saviMetaAnalysis <- function(jaspResults, dataset = NULL, options, ...) {
  saviMetaAnalysisInternal(jaspResults, dataset, options, ...)
}

# The measures, with per argument of safestats::saviMa() the option that
# holds its column
.saviMaMeasureArguments <- function(measure) {
  switch(measure,
         "GEN"=c("yi"="effectSize", "sei"="standardError"),
         "ZCOR"=c("ri"="correlation", "ni"="sampleSize1"),
         "MD"=c("m1i"="mean1", "sd1i"="sd1", "n1i"="sampleSize1",
                "m2i"="mean2", "sd2i"="sd2", "n2i"="sampleSize2"),
         "MN"=c("mi"="mean1", "sdi"="sd1", "ni"="sampleSize1"))
}

.saviMaVariableOptions <- c("effectSize", "standardError", "correlation", "mean1",
                            "sd1", "sampleSize1", "mean2", "sd2", "sampleSize2",
                            "studyLabel")

.saviMaDataOptions <- c(.saviMetaDesignOptions, "measure", .saviMaVariableOptions,
                        "alphaMeta", "alphaRelevanceMeta", "method",
                        "confidenceSequenceLevel")

.saviMaVariables <- function(options) {
  arguments <- .saviMaMeasureArguments(options[["measure"]])
  required <- lapply(arguments, function(name) options[[name]])

  list("arguments"=arguments, "required"=required,
       "label"=options[["studyLabel"]])
}

.saviMaCheckErrors <- function(dataset, variables) {
  .hasErrors(dataset, type=c("infinity", "observations"),
             all.target=unlist(variables[["required"]]),
             observations.amount="< 1", exitAnalysisIfErrors=TRUE)
}

# Step 1: Design ----

# From the options to the design of one study. Without jaspResults.
#
# Note: For the generic measure and the correlations the test of a study is
# a z-test with standard deviation one, thus, the minimal effect is on the
# scale of the estimates: the effect size itself, or Fisher's z of the
# minimal correlation. For the means it is a t-test with a standardised
# minimal effect.
.saviMaDesignFromOptions <- function(options) {
  measure <- options[["measure"]]
  minimalEffect <- options[["minimalEffectSize"]]

  if (measure == "ZCOR") {
    if (minimalEffect >= 1)
      stop(gettext("The minimal correlation should be smaller than 1."), call.=FALSE)

    minimalEffect <- atanh(minimalEffect)
  }

  designObj <- .saviMetaStudyDesign(
    options, kind=if (measure %in% c("GEN", "ZCOR")) "z" else "t",
    testType=if (measure == "MD") "twoSample" else "oneSample",
    minimalEffect=minimalEffect)

  if (measure == "GEN" && !identical(options[["designSource"]], "file"))
    designObj[["jaspNote"]] <- gettext(
      "Each study is analysed with a z-test of its effect size and standard error. The minimal effect is on the scale of the effect sizes.")

  if (measure == "ZCOR" && !identical(options[["designSource"]], "file"))
    designObj[["jaspNote"]] <- gettextf(
      "The minimal correlation %1$s is %2$s on the scale of Fisher's z, on which the studies are analysed.",
      options[["minimalEffectSize"]], format(minimalEffect, digits=4))

  return(designObj)
}

# Step 2: Meta-analysis ----

# The meta-analysis. Without jaspResults.
.saviMaCompute <- function(dataset, options, designObj) {
  variables <- .saviMaVariables(options)
  columns <- unlist(variables[["required"]])
  label <- variables[["label"]]
  hasLabel <- !is.null(label) && !identical(label, "") && length(label) > 0

  complete <- stats::complete.cases(dataset[, columns, drop=FALSE])
  someData <- dataset[complete, , drop=FALSE]

  if (nrow(someData) == 0)
    stop(gettext("There are no studies without missing values."), call.=FALSE)

  someArgs <- lapply(variables[["required"]], function(column) as.numeric(someData[[column]]))

  # Note: For the generic measure the sample sizes are optional. They do
  # not change the e-values, and are only reported.
  sampleSize <- options[["sampleSize1"]]

  if (options[["measure"]] == "GEN" && !is.null(sampleSize) &&
      !identical(sampleSize, "") && length(sampleSize) > 0)
    someArgs[["ni"]] <- as.numeric(someData[[sampleSize]])

  result <- do.call(safestats::saviMa, c(someArgs, list(
    slab=if (hasLabel) as.character(someData[[label]]),
    measure=options[["measure"]], designObj=designObj,
    method=options[["method"]], alphaMeta=options[["alphaMeta"]],
    alphaRelevanceMeta=options[["alphaRelevanceMeta"]],
    ciValue=options[["confidenceSequenceLevel"]])))

  result[["nExcluded"]] <- sum(!complete)
  return(result)
}

# The meta-analysis, computed once and kept in the state of the analysis.
# With an error it holds the message instead.
.saviMaComputeResults <- function(jaspResults, dataset, options, designObj) {
  if (!is.null(jaspResults[["saviMaResults"]]))
    return(jaspResults[["saviMaResults"]]$object)

  result <- try(.saviMaCompute(dataset, options, designObj), silent=TRUE)

  results <- if (isTryError(result)) list("error"=.extractErrorMessage(result))
  else list("result"=result)

  jaspResults[["saviMaResults"]] <- createJaspState(results)
  jaspResults[["saviMaResults"]]$dependOn(.saviMaDataOptions)

  return(results)
}

.saviMaHasConfSeq <- function(options) options[["measure"]] %in% c("GEN", "ZCOR")

# Output functions ----
.saviMaTableMain <- function(jaspResults, dataset, options, designObj, ready) {
  if (!is.null(jaspResults[["metaTable"]]))
    return()

  hasDesign <- !isTryError(designObj)
  relevanceTest <- hasDesign && isTRUE(designObj[["relevanceTest"]])
  hasConfSeq <- .saviMaHasConfSeq(options)

  metaTable <- createJaspTable(title=gettext("Savi Meta-Analysis"))
  metaTable$dependOn(.saviMaDataOptions)
  metaTable$showSpecifiedColumnsOnly <- TRUE
  metaTable$position <- 3
  metaTable$addCitation(.saviCitation())

  metaTable$addColumnInfo(name="studies", title=gettext("Studies"), type="integer")
  metaTable$addColumnInfo(name="n", title=gettext("N"), type="integer")
  metaTable$addColumnInfo(name="eValue", title=gettext("Meta e-value"), type="number")
  metaTable$addColumnInfo(name="logEValue", title=gettext("log(meta e-value)"), type="number")

  if (relevanceTest)
    metaTable$addColumnInfo(name="eRelevance", title=gettext("Meta e-relevance"), type="number")

  metaTable$addColumnInfo(name="decision", title=gettext("Decision"), type="string")

  if (hasConfSeq) {
    overTitle <- gettextf("%s%% Confidence Sequence", format(100 * options[["confidenceSequenceLevel"]]))
    metaTable$addColumnInfo(name="estimate", title=gettext("Estimate"), type="number")
    metaTable$addColumnInfo(name="se", title=gettext("SE"), type="number")
    metaTable$addColumnInfo(name="lower", title=gettext("Lower"), type="number", overtitle=overTitle)
    metaTable$addColumnInfo(name="upper", title=gettext("Upper"), type="number", overtitle=overTitle)
  }

  metaTable$addFootnote(gettextf(
    "The null hypothesis is rejected as soon as the meta e-value is at least 1/\u03B1 = %1$s. The meta-analysis can be updated whenever a new study becomes available.",
    format(1 / options[["alphaMeta"]], digits=4)))

  metaTable$addFootnote(
    if (identical(options[["method"]], "CE"))
      gettext("Method: common effect. The meta e-value is the e-value of the inverse-variance weighted estimate.")
    else
      gettext("Method: the meta e-value is the product of the e-values of the studies."))

  if (relevanceTest)
    metaTable$addFootnote(gettextf(
      "The effect is declared smaller than relevant as soon as the meta e-relevance is at most %s.",
      format(options[["alphaRelevanceMeta"]], digits=4)))

  if (hasConfSeq && identical(options[["measure"]], "ZCOR"))
    metaTable$addFootnote(gettext("The estimate and its confidence sequence are on the scale of Fisher's z."))

  jaspResults[["metaTable"]] <- metaTable

  if (!hasDesign) {
    metaTable$setError(gettextf("The meta-analysis needs a design: %s", .extractErrorMessage(designObj)))
    return()
  }

  if (!ready)
    return()

  results <- .saviMaComputeResults(jaspResults, dataset, options, designObj)

  if (!is.null(results[["error"]])) {
    metaTable$setError(results[["error"]])
    return()
  }

  result <- results[["result"]]
  confSeq <- result[["confSeq"]]

  metaTable$addRows(list(
    "studies"=nrow(result[["studies"]]),
    "n"=if (all(is.na(result[["studies"]][["nSamples"]]))) NULL
    else sum(result[["studies"]][["nSamples"]], na.rm=TRUE),
    "eValue"=exp(result[["logMetaE"]]), "logEValue"=result[["logMetaE"]],
    "eRelevance"=if (relevanceTest) exp(result[["logMetaERelevance"]]),
    "decision"=.saviMetaDecision(result[["metaDecision"]]),
    "estimate"=unname(result[["estimate"]]["estimate"]),
    "se"=unname(result[["estimate"]]["se"]),
    "lower"=if (length(confSeq) == 2) confSeq[1] else NA,
    "upper"=if (length(confSeq) == 2) confSeq[2] else NA))

  if (hasConfSeq && length(confSeq) == 2 && all(is.na(confSeq)))
    metaTable$addFootnote(gettext(
      "The confidence sequence is empty: no single effect is compatible with all studies, which is evidence against a common effect."))

  if (result[["nExcluded"]] > 0)
    metaTable$addFootnote(gettextf("%s studies with missing values are left out.", result[["nExcluded"]]))
}

.saviMaTableStudies <- function(jaspResults, dataset, options, designObj, ready) {
  if (!isTRUE(options[["studiesTable"]]) || !is.null(jaspResults[["studiesTable"]]))
    return()

  relevanceTest <- !isTryError(designObj) && isTRUE(designObj[["relevanceTest"]])
  hasConfSeq <- .saviMaHasConfSeq(options)

  studiesTable <- createJaspTable(title=gettext("Studies"))
  studiesTable$dependOn(c(.saviMaDataOptions, "studiesTable"))
  studiesTable$showSpecifiedColumnsOnly <- TRUE
  studiesTable$position <- 4

  studiesTable$addColumnInfo(name="study", title=gettext("Study"), type="string")
  studiesTable$addColumnInfo(name="estimate", title=gettext("Estimate"), type="number")
  studiesTable$addColumnInfo(name="se", title=gettext("SE"), type="number")
  studiesTable$addColumnInfo(name="n", title=gettext("N"), type="integer")
  studiesTable$addColumnInfo(name="eValue", title=gettext("e-value"), type="number")

  if (relevanceTest)
    studiesTable$addColumnInfo(name="eRelevance", title=gettext("e-relevance"), type="number")

  studiesTable$addColumnInfo(name="metaEValue", title=gettext("Meta e-value"), type="number",
                             overtitle=gettext("Up to and including the study"))

  if (hasConfSeq) {
    studiesTable$addColumnInfo(name="lower", title=gettext("Lower"), type="number",
                               overtitle=gettext("Up to and including the study"))
    studiesTable$addColumnInfo(name="upper", title=gettext("Upper"), type="number",
                               overtitle=gettext("Up to and including the study"))
  }

  studiesTable$addFootnote(gettext("The studies are in the order of the rows of the data."))

  jaspResults[["studiesTable"]] <- studiesTable

  if (!ready || isTryError(designObj))
    return()

  results <- .saviMaComputeResults(jaspResults, dataset, options, designObj)

  # Note: The main table shows the error
  if (!is.null(results[["error"]]))
    return()

  studies <- results[["result"]][["studies"]]

  rows <- data.frame(
    "study"=rownames(studies), "estimate"=studies[["yi"]],
    "se"=sqrt(studies[["vi"]]), "n"=studies[["nSamples"]],
    "eValue"=studies[["eValue"]], "metaEValue"=exp(studies[["logMetaE"]]),
    stringsAsFactors=FALSE)

  if (relevanceTest)
    rows[["eRelevance"]] <- studies[["eRelevance"]]

  if (hasConfSeq) {
    rows[["lower"]] <- studies[["ciLower"]]
    rows[["upper"]] <- studies[["ciUpper"]]
  }

  studiesTable$setData(rows)
}

.saviMaPlots <- function(jaspResults, dataset, options, designObj, ready) {
  .saviMaPlot(jaspResults, dataset, options, designObj, ready, option="eValuePlot",
              title=gettext("Meta E-Value Sequence"), position=5)

  if (.saviMaHasConfSeq(options))
    .saviMaPlot(jaspResults, dataset, options, designObj, ready,
                option="confidenceSequencePlot",
                title=gettext("Confidence Sequence"), position=6,
                wantConfSeqPlot=TRUE)
}

.saviMaPlot <- function(jaspResults, dataset, options, designObj, ready, option,
                        title, position, ...) {
  if (!isTRUE(options[[option]]) || !is.null(jaspResults[[option]]))
    return()

  jaspPlot <- createJaspPlot(title=title, width=530, height=400)
  jaspPlot$dependOn(c(.saviMaDataOptions, option))
  jaspPlot$position <- position

  # Note: Without variables or design this is the placeholder plot
  jaspResults[[option]] <- jaspPlot

  if (!ready || isTryError(designObj))
    return()

  results <- .saviMaComputeResults(jaspResults, dataset, options, designObj)

  if (!is.null(results[["error"]])) {
    jaspPlot$setError(results[["error"]])
    return()
  }

  .saviMetaBasePlot(jaspPlot, results[["result"]], ...)
}
