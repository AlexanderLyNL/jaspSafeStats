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


# Shared by the savi meta-analysis of summary statistics (safestats::saviMa)
# and of individual participant data (safestats::saviIpdMa).
#
# As for the other analyses there are two steps: the design, which here is
# the design of the test of one study or site together with the thresholds
# of the meta-analysis, and the meta-analysis itself.

# The options of the design of one study or site
.saviMetaDesignOptions <- c(
  "designSource", "designFile", "minimalEffectSize", "alternative", "alpha",
  "relevanceTest", "alphaRelevance", "eType")

# From the options to the safestats design of one study or site. Without
# jaspResults.
#
# Note: The design only defines the e-variable (scenario 1.b): a
# meta-analysis has no planned sample size.
#
# kind: "z" for a z-test of which the minimal effect is on the scale of the
# estimates, "t" for a t-test with a standardised minimal effect
.saviMetaStudyDesign <- function(options, kind, testType, minimalEffect=NULL,
                                 sigma=1, testNames=c("T-Test", "Z-Test")) {
  if (identical(options[["designSource"]], "file"))
    return(.saviDesignFromFile(options, testNames=testNames))

  relevanceTest <- isTRUE(options[["relevanceTest"]])

  if (is.null(minimalEffect))
    minimalEffect <- options[["minimalEffectSize"]]

  someArgs <- list(
    alpha=options[["alpha"]], alternative=options[["alternative"]],
    testType=testType, eType=options[["eType"]], relevanceTest=relevanceTest,
    alphaRelevance=if (relevanceTest) options[["alphaRelevance"]])

  if (kind == "z")
    do.call(safestats::designSaviZ, c(someArgs, list(
      meanDiffMin=minimalEffect, sigma=sigma)))
  else
    do.call(safestats::designSaviT, c(someArgs, list(deltaMin=minimalEffect)))
}

# The decision of a meta-analysis in words: 1 effect, -1 smaller than
# relevant, 0 none yet
.saviMetaDecision <- function(decision) {
  if (is.null(decision) || is.na(decision))
    return("")

  switch(as.character(decision),
         "1"=gettext("Reject the null"),
         "-1"=gettext("Effect smaller than relevant"),
         gettext("No decision yet"))
}

# A plot of safestats that is drawn with base graphics: JASP draws it by
# calling the function.
.saviMetaBasePlot <- function(jaspPlot, object, ...) {
  plotArgs <- list(...)

  drawn <- try({
    # Note: First drawn on a null device, to show an error instead of an
    # empty plot
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off(), add=TRUE)
    do.call(graphics::plot, c(list(object), plotArgs))
  }, silent=TRUE)

  if (isTryError(drawn)) {
    jaspPlot$setError(.extractErrorMessage(drawn))
    return()
  }

  jaspPlot$plotObject <- function() do.call(graphics::plot, c(list(object), plotArgs))
}
