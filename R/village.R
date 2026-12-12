#' @export
#' @title Village
#' @docType class
#' @description This is an object that represents the state of a village at a particular time.
#' @details This class acts as a type of record that holds the values of the
#'  different village variables. This class can be subclassed to include more variables that aren't present.
#' @importFrom  R6 R6Class
#' @section Methods:
#' \describe{
#'   \item{\code{initialize()}}{Creates a new village}
#'   \item{\code{propagate()}}{Advances the village a single time step}
#'   \item{\code{advance_state()}}{Makes the current state the previous state and starts the next step}
#'   \item{\code{run_models()}}{Runs each of the village's models}
#'   \item{\code{record_state()}}{Records the current state's agent and resources}
#'   \item{\code{set_initial_state()}}{Initializes the initial state of the village}
#'   }
village <- R6::R6Class(
  "village",
  public = list(
    #' @field identifier Unique identifier for the village
    identifier = NA,
    #' @field name An optional name for the village
    name = NA,
    #' @field initial_condition A function that sets the initial state of the village
    initial_condition = NA,
    #' @field current_state The village's state at the current step. Its agent and resource tables are empty while the
    #' models run and are filled after every village's models have run.
    current_state = NA,
    #' @field previous_state The village's state at the end of the previous step, or the initial state at step 1. Every
    #' model in a step receives the same object, so models must treat it as read only.
    previous_state = NA,
    #' @field models A list of functions or a single function that should be run at each timestep
    models = NULL,
    #' @field model_data Optional data that models may need
    model_data = NULL,
    #' @field agent_mgr The manager that handles all of the agents
    agent_mgr = NULL,
    #' @field resource_mgr The manager that handles all of the resources
    resource_mgr = NULL,

    #' Initializes a village
    #'
    #' @description This method is meant to set the variables that are needed for a village to propagate through
    #' time.
    #' @param name An optional name for the village
    #' @param initial_condition A function that gets called on the first time step
    #' @param models A list of functions or a single function that should be run at each time step
    #' @param agent_class The class that's being used to represent agents
    #' @param resource_class The class being used to describe the resources
    initialize = function(
      name,
      initial_condition,
      models = list(),
      agent_class = villager::agent,
      resource_class = villager::resource
    ) {
      self$initial_condition <- initial_condition
      self$agent_mgr <- agent_manager$new(agent_class)
      self$resource_mgr <- resource_manager$new(resource_class)
      self$identifier <- uuid::UUIDgenerate()
      # Check to see if the user supplied a single model, outside of a list
      # If so, put it in a vector because other code expects 'models' to be a list
      if (!is.list(models) && !is.null(models)) {
        self$models <- list(models)
      } else {
        self$models <- models
      }
      self$name <- name
      # Creates empty states that the initial condition will populate
      self$current_state <- village_state$new()
      self$previous_state <- village_state$new()
      # Set the data
      self$model_data <- model_data$new()
    },

    #' Propagates the village a single time step
    #'
    #' @details Runs advance_state, run_models and record_state in order. It should NOT be used to set initial
    #' conditions.
    #' @param current_step The current time step
    #' @param village_mgr The village manager that is passed to the models
    #' @return None
    propagate = function(current_step, village_mgr = NULL) {
      self$advance_state(current_step)
      self$run_models(village_mgr)
      self$record_state()
    },

    #' Starts a new time step by updating the states
    #'
    #' @details The completed current state becomes the previous state, and an empty state is created for the new
    #' step.
    #' @param current_step The time step that is starting
    #' @return None
    advance_state = function(current_step) {
      self$previous_state <- self$current_state
      self$current_state <- village_state$new(step = current_step)
    },

    #' Runs each of the village's models once
    #'
    #' @details Every model receives the same previous state.
    #' @param village_mgr The village manager that is passed to the models
    #' @return None
    run_models = function(village_mgr = NULL) {
      for (model in self$models) {
        model(
          self$current_state,
          self$previous_state,
          self$model_data,
          self$agent_mgr,
          self$resource_mgr,
          village_mgr
        )
      }
    },

    #' Fills the current state's agent and resource tables from the managers
    #'
    #' @details A step column with the current step is added to both tables.
    #' @return None
    record_state = function() {
      step <- self$current_state$step
      agent_states <- self$agent_mgr$get_states()
      agent_states$step <- rep(step, nrow(agent_states))
      self$current_state$agent_states <- agent_states
      resource_states <- self$resource_mgr$get_states()
      resource_states$step <- rep(step, nrow(resource_states))
      self$current_state$resource_states <- resource_states
    },

    #' Runs the user defined function that sets the initial state of the village
    #'
    #' @description Removes the village's agents, resources and model data, then runs the initial condition model and
    #' records the resulting agents and resources as the state at step 0.
    #' @return None
    set_initial_state = function() {
      self$agent_mgr$agents <- vector()
      self$resource_mgr$resources <- vector()
      self$model_data <- model_data$new()
      self$previous_state <- village_state$new()
      self$current_state <- village_state$new(step = 0)
      self$initial_condition(
        self$current_state,
        self$model_data,
        self$agent_mgr,
        self$resource_mgr
      )
      self$record_state()
    }
  )
)
