#' @export
#' @title simulation
#' @docType class
#' @description Advances one or more villages through time
#' @field length The total number of time steps that the simulation runs for
#' @field village_mgr The village_manager that contains the villages that the simulator runs
#' @field writer An instance of a data_writer class for writing village data to disk
#' @section Methods:
#' \describe{
#'   \item{\code{run_model()}}{Runs the simulation}
#'   }
simulation <- R6::R6Class(
  "simulation",
  public = list(
    length = NA,
    village_mgr = NA,
    writer = NA,

    #' Creates a new Simulation instance
    #'
    #' @description Creates a new simulation object to control the experiment
    #' @param length The number of steps the simulation takes
    #' @param villages A list of villages that will be simulated
    #' @param writer The data writer to be used with the villages
    initialize = function(
      length,
      villages,
      writer = villager::data_writer$new()
    ) {
      self$village_mgr <- village_manager$new(villages)
      self$length <- length
      self$writer <- writer
    },

    #' Runs the simulation
    #'
    #' @details Four things happen in the sumualtion:
    #' 1. Each village advances its internal state by compying the previous
    #' 2. Each village executes its model
    #' 3. Each model records its state
    #' 4. Time advances and the simulation loops back to (1)
    #' @return None
    run_model = function() {
      for (village in self$village_mgr$get_villages()) {
        village$set_initial_state()
      }
      # The initial condition is step 0, so the first propagated step is 1
      current_step <- 1
      while (current_step <= self$length) {
        villages <- self$village_mgr$get_villages()
        for (village in villages) {
          village$advance_state(current_step)
        }
        for (village in villages) {
          village$run_models(self$village_mgr)
        }
        for (village in villages) {
          village$record_state()
          self$writer$write(village$current_state, village$name)
        }
        current_step <- current_step + 1
      }
    }
  )
)
