# Unit tests for the simulation engine

test_that("the consrtructor works", {
  initial_condition <- function(current_state, model_ata, population_manager, resource_mgr) {
  }
  village <- village$new(name = "Random Population Village", initial_condition = initial_condition)

  mayan_simulation <- simulation$new(4, villages = c(village))
  testthat::expect_length(mayan_simulation$village_mgr$get_villages(), 1)
})

test_that("the number of villages added is correct", {
  initial_condition <- function(current_state, model_ata, population_manager, resource_mgr) {
  }
  coastal_village <- village$new("Test_Village", initial_condition)
  simulator <- simulation$new(2, villages = list(coastal_village))
  testthat::expect_length(simulator$village_mgr$get_villages(), 1)

  # Check with a second village
  plains_village  <- village$new("Test plains village", initial_condition)
  valley_village  <- village$new("Test valley village", initial_condition)
  new_siumulator <- simulation$new(2, villages = list(valley_village, plains_village))
  testthat::expect_length(new_siumulator$village_mgr$get_villages(), 2)
})

test_that("models read another village's previous state at the previous step in either village order", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new())
  }
  # Returns villages "a" and "b" whose models record the step of the other village's previous and current state
  make_villages <- function(seen) {
    watch <- function(other) {
      function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
        neighbour <- village_mgr$get_village(other)
        seen[[other]] <- rbind(seen[[other]], c(step = current_state$step,
                                                previous = neighbour$previous_state$step,
                                                current = neighbour$current_state$step,
                                                filled = length(neighbour$current_state$agent_states)))
      }
    }
    list(a = village$new("a", initial_condition, watch("b")), b = village$new("b", initial_condition, watch("a")))
  }

  for (order in list(c("a", "b"), c("b", "a"))) {
    seen <- new.env()
    villages <- make_villages(seen)
    simulation$new(3, unname(villages[order]), data_writer$new(tempfile()))$run_model()
    for (other in c("a", "b")) {
      record <- seen[[other]]
      testthat::expect_equal(unname(record[, "previous"]), unname(record[, "step"]) - 1)
      testthat::expect_equal(unname(record[, "current"]), unname(record[, "step"]))
      testthat::expect_equal(unname(record[, "filled"]), c(0, 0, 0))
    }
  }
})

test_that("an agent moved between villages is written to its new village at the step it moved", {
  initial_a <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(identifier = "mover"), agent$new(identifier = "stays_a"))
  }
  initial_b <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(identifier = "stays_b"))
  }
  # Village b runs first so that the move happens after b's models have run
  move <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    if (current_state$step == 1) {
      village_mgr$get_village("b")$agent_mgr$add_agent(agent_mgr$get_agent("mover"))
      agent_mgr$remove_agent("mover")
    }
  }
  b_previous <- list()
  watch <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    b_previous[[current_state$step]] <<- sort(previous_state$agent_states$identifier)
  }
  village_a <- village$new("a", initial_a, move)
  village_b <- village$new("b", initial_b, watch)
  results <- tempfile()
  simulation$new(2, list(village_b, village_a), data_writer$new(results))$run_model()

  agents_a <- read.csv(file.path(results, "a", "agents.csv"))
  agents_b <- read.csv(file.path(results, "b", "agents.csv"))
  testthat::expect_equal(sort(agents_a$identifier[agents_a$step == 1]), "stays_a")
  testthat::expect_equal(sort(agents_b$identifier[agents_b$step == 1]), c("mover", "stays_b"))
  testthat::expect_equal(b_previous[[1]], "stays_b")
  testthat::expect_equal(b_previous[[2]], c("mover", "stays_b"))
})
