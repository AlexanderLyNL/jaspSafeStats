context("Savi One Sample T-Test")

saviTTestOptions <- function(analysis) {
  # The defaults of the form are a complete design
  options <- jaspTools::analysisOptions(analysis)
  options$designScenario <- "sampleSize"
  options$powerSpecified <- FALSE
  options$numberOfSimulations <- 100
  options$setSeed <- TRUE
  options$seed <- 1
  options
}

test_that("The e-value of the main table equals that of safestats", {
  options <- saviTTestOptions("saviTTestOneSample")
  options$dependent <- "contNormal"

  results <- jaspTools::runAnalysis("saviTTestOneSample", "test.csv", options)
  table <- results[["results"]][["ttest"]][["data"]]

  dataset <- utils::read.csv(jaspTools::testFile("test.csv"))
  designObj <- safestats::designSaviT(deltaMin=0.5, testType="oneSample",
                                      relevanceTest=TRUE, alphaRelevance=0.05)
  reference <- safestats::saviTTest(dataset$contNormal, designObj=designObj)

  testthat::expect_equal(table[[1]][["eValue"]], unname(reference$eValue),
                         tolerance=1e-6)
  testthat::expect_equal(table[[1]][["statistic"]], unname(reference$statistic),
                         tolerance=1e-6)
})

test_that("The design is shown without data", {
  options <- saviTTestOptions("saviTTestOneSample")
  results <- jaspTools::runAnalysis("saviTTestOneSample", NULL, options)

  testthat::expect_true(length(results[["results"]][["designContainer"]][["collection"]]) > 0)
})
