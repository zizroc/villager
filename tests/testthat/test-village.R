# Unit tests for the village

test_that("the initial models can properly set village states", {

  # Create the function that sets the initial state
  initial_condition <- function(curent_state, model_data, population_manager, resource_mgr) {
    # Set some initial conditions for resource stocks
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 5))
    resource_mgr$add_resource(resource$new(name = "salmon", quantity = 6))
  }

  new_village <- village$new("Test_Village", initial_condition = initial_condition, models = list())
  simulator <- simulation$new(1, villages = list(new_village))
  simulator$run_model()

  last_record <- simulator$village_mgr$get_villages()[[1]]$current_state$resource_states

  # Check that the initial state of corn is 5
  corn_row <- match("corn", last_record$name)
  corn_row <- last_record[corn_row, ]

  testthat::expect_equal(corn_row$quantity, 5)
  # Check that it was copied to the second day's state
  salmon_row <- match("salmon", last_record$name)
  salmon_row <- last_record[salmon_row, ]
  testthat::expect_equal(salmon_row$quantity, 6)

})

test_that("the initial condition is properly set", {
  # Check that the initial state is passed into the user's model on the first year
  # This makes sure that models can set initial states inside their code
  initial_condition <- function(curent_state, model_data, population_manager, resource_mgr) {
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 5))
    resource_mgr$add_resource(resource$new(name = "salmon", quantity = 6))
  }

  new_village <- village$new("Test_Village", initial_condition)
  simulator <- simulation$new(1, villages = list(new_village))
  simulator$run_model()
  last_record <- simulator$village_mgr$get_villages()[[1]]$current_state$resource_states
  # Check that the initial state of corn is 5
  corn_row <- match("corn", last_record$name)
  corn_row <- last_record[corn_row, ]

  testthat::expect_equal(corn_row$quantity, 5)
  # Check that it was copied to the second day's state
  salmon_row <- match("salmon", last_record$name)
  salmon_row <- last_record[salmon_row, ]
  testthat::expect_equal(salmon_row$quantity, 6)
})

test_that("propagate runs a custom model", {
  initial_condition <- function(curent_state, model_data, agent_mgr, resource_mgr) {
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 5))
  }

  corn_model <- function(curent_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
      if (curent_state$step == 3) {
        # On the third day add 5 corn
        corn_resource <- resource_mgr$get_resource("corn")
        corn_resource$quantity <- corn_resource$quantity + 5
      }
  }

  new_village <- village$new("Test_Village", initial_condition, models = corn_model)
  simulator <- simulation$new(3, villages = list(new_village))
  simulator$run_model()

  last_record <- simulator$village_mgr$get_villages()[[1]]$current_state$resource_states

  corn_row <- match("corn", last_record$name)
  corn_row <- last_record[corn_row, ]
  testthat::expect_equal(corn_row$quantity, 10)
})

test_that("propagate runs multiple custom models", {
  initial_conditions <- function(curent_state, model_data, agent_mgr, resource_mgr) {
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 5))
    resource_mgr$add_resource(resource$new(name = "salmon", quantity = 1))
  }

  corn_model <- function(curent_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    corn <- resource_mgr$get_resource("corn")
    corn$quantity <- corn$quantity + 1
  }

  salmon_model <- function(curent_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    salmon <- resource_mgr$get_resource("salmon")
    salmon$quantity <- salmon$quantity + 1
  }

  new_village <- village$new("Test_Village", initial_conditions, models = list(corn_model, salmon_model))

  simulator <- simulation$new(2, villages = list(new_village))
  simulator$run_model()
  testthat::expect_length(simulator$village_mgr$get_villages(), 1)

  last_record <- simulator$village_mgr$get_villages()[[1]]$current_state$resource_states
  corn_row <- match("corn", last_record$name)
  corn_row <- last_record[corn_row, ]
  salmon_row <- match("salmon", last_record$name)
  salmon_row <- last_record[salmon_row, ]
  testthat::expect_equal(corn_row$quantity, 7)
  testthat::expect_equal(salmon_row$quantity, 3)
})


test_that("models see the initial state as the previous state at step 1", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(), agent$new(), agent$new())
  }
  seen <- list()
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    seen[[current_state$step]] <<- list(step = previous_state$step, agents = nrow(previous_state$agent_states))
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  simulation$new(3, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_identical(vapply(seen, function(x) x$step, numeric(1)), c(0, 1, 2))
  testthat::expect_identical(vapply(seen, function(x) x$agents, integer(1)), c(3L, 3L, 3L))
})

test_that("previous_state has the agent values from the end of the previous step", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(identifier = "a1", age = 0), agent$new(identifier = "a2", age = 10))
  }
  previous_ages <- c()
  current_ages <- c()
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    for (person in agent_mgr$get_living_agents()) {
      person$age <- person$age + 1
    }
    agents <- previous_state$agent_states
    previous_ages[current_state$step] <<- agents$age[agents$identifier == "a1"]
    current_ages[current_state$step] <<- agent_mgr$get_agent("a1")$age
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  simulation$new(3, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(previous_ages, c(0, 1, 2))
  testthat::expect_equal(current_ages, c(1, 2, 3))
})

test_that("previous_state has the resource values from the end of the previous step", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 64))
  }
  previous_corn <- c()
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    corn <- resource_mgr$get_resource("corn")
    corn$quantity <- corn$quantity / 2
    resources <- previous_state$resource_states
    previous_corn[current_state$step] <<- resources$quantity[resources$name == "corn"]
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  simulation$new(3, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(previous_corn, c(64, 32, 16))
})

test_that("every model in a step receives the same previous state", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 64))
  }
  empty_corn <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    corn <- resource_mgr$get_resource("corn")
    corn$quantity <- 0
  }
  previous_corn <- c()
  read_corn <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    resources <- previous_state$resource_states
    previous_corn[current_state$step] <<- resources$quantity[resources$name == "corn"]
  }
  new_village <- village$new("Test_Village", initial_condition, list(empty_corn, read_corn))
  simulation$new(2, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(previous_corn, c(64, 0))
})

test_that("previous_state includes agents added and killed in the previous step", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(identifier = "a1"))
  }
  previous_counts <- c()
  a1_alive <- c()
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    agents <- previous_state$agent_states
    previous_counts[current_state$step] <<- nrow(agents)
    a1_alive[current_state$step] <<- agents$alive[agents$identifier == "a1"]
    agent_mgr$add_agent(agent$new())
    first <- agent_mgr$get_agent("a1")
    first$alive <- FALSE
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  simulation$new(3, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(previous_counts, c(1, 2, 3))
  testthat::expect_equal(a1_alive, c(TRUE, FALSE, FALSE))
})

test_that("a village without agents or resources has empty tables with named columns", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
  }
  seen <- NULL
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    if (current_state$step == 1) {
      seen <<- previous_state
    }
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  simulation$new(2, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(seen$step, 0)
  testthat::expect_equal(nrow(seen$agent_states), 0)
  testthat::expect_equal(nrow(seen$resource_states), 0)
  testthat::expect_true(all(c("identifier", "age", "step") %in% names(seen$agent_states)))
  testthat::expect_true(all(c("name", "quantity", "step") %in% names(seen$resource_states)))
})

test_that("the initial state tables have a step column of 0", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(), agent$new())
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 1))
  }
  new_village <- village$new("Test_Village", initial_condition)
  new_village$set_initial_state()
  new_village$set_initial_state()

  testthat::expect_equal(new_village$current_state$agent_states$step, c(0, 0))
  testthat::expect_equal(new_village$current_state$resource_states$step, 0)
})

test_that("current_state tables are empty while the models run", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new())
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 1))
  }
  sizes <- c()
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    sizes <<- c(sizes, length(current_state$agent_states), length(current_state$resource_states))
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  simulation$new(2, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(sizes, c(0, 0, 0, 0))
  testthat::expect_equal(nrow(new_village$current_state$agent_states), 1)
})

test_that("after a run the previous state is the second to last step", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    agent_mgr$add_agent(agent$new(), agent$new())
  }
  new_village <- village$new("Test_Village", initial_condition)
  simulation$new(4, list(new_village), data_writer$new(tempfile()))$run_model()

  testthat::expect_equal(new_village$previous_state$step, 3)
  testthat::expect_equal(nrow(new_village$previous_state$agent_states), 2)
  testthat::expect_equal(new_village$current_state$step, 4)
})

test_that("propagate advances a village a single step without a village manager", {
  initial_condition <- function(current_state, model_data, agent_mgr, resource_mgr) {
    resource_mgr$add_resource(resource$new(name = "corn", quantity = 5))
  }
  seen <- NULL
  model <- function(current_state, previous_state, model_data, agent_mgr, resource_mgr, village_mgr) {
    seen <<- list(step = previous_state$step, corn = previous_state$resource_states$quantity, manager = village_mgr)
    corn <- resource_mgr$get_resource("corn")
    corn$quantity <- 6
  }
  new_village <- village$new("Test_Village", initial_condition, model)
  new_village$set_initial_state()
  new_village$propagate(1)

  testthat::expect_equal(seen$step, 0)
  testthat::expect_equal(seen$corn, 5)
  testthat::expect_null(seen$manager)
  testthat::expect_equal(new_village$current_state$step, 1)
  testthat::expect_equal(new_village$current_state$resource_states$quantity, 6)
})
