# Unit tests for the data_writer

test_that("the constructor properly saves the parameters", {
  # Create a data writer with default values
  results_dir <- "./test_results"
  villagers_file <- "my_villagers.csv"
  resources_file <- "my_resources.csv"
  writer <- data_writer$new(results_dir, villagers_file, resources_file)

  testthat::expect_equal(writer$results_directory, results_dir)
  testthat::expect_equal(writer$agent_filename, villagers_file)
  testthat::expect_equal(writer$resource_filename, resources_file)
})

test_that("the default village states are properly saved to disk for an individual day", {
  # Create a data writer with default values
  writer <- data_writer$new("./test_results", "my_villagers.csv", "my_resources.csv")
  test_env <- readRDS("test-files/small_village_single_day.rds")
  state_to_write <- test_env$current_state
  writer$write(state_to_write, "test_village")

  # Read the data back
  agents <- read.csv("./test_results/test_village/my_villagers.csv")
  resources <- read.csv("./test_results/test_village/my_resources.csv")
  testthat::expect_equal(agents, state_to_write$agent_states)
})

test_that("creating a data writer does not change the results directory", {
  results <- tempfile()
  dir.create(file.path(results, "old_village"), recursive = TRUE)
  writeLines("x", file.path(results, "old_village", "agents.csv"))

  data_writer$new(results)

  testthat::expect_true(file.exists(file.path(results, "old_village", "agents.csv")))
})

test_that("running again with a new writer replaces the results and keeps other files", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new())
  }
  results <- tempfile()
  dir.create(results)
  writeLines("keep me", file.path(results, "notes.txt"))

  for (run in 1:2) {
    simulation$new(3, list(village$new("v", initial_condition)), data_writer$new(results))$run_model()
  }

  agents <- read.csv(file.path(results, "v", "agents.csv"))
  testthat::expect_equal(agents$step, c(1, 2, 3))
  testthat::expect_true(file.exists(file.path(results, "notes.txt")))
})
