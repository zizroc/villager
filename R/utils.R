#' Creates an object from one row of a data.frame
#'
#' @param class_generator An R6 class generator
#' @param row A single row of a data.frame
#' @return An object of class_generator, created with the columns of row that match its constructor's arguments
#' @noRd
new_from_row <- function(class_generator, row) {
  argument_names <- character()
  generator <- class_generator
  # A constructor with ... can pass arguments to the constructor of the class it inherits from, so the
  # arguments of the inherited constructors are also accepted
  repeat {
    initialize <- generator$public_methods$initialize
    if (!is.null(initialize)) {
      argument_names <- c(argument_names, names(formals(initialize)))
      if (!"..." %in% names(formals(initialize))) {
        break
      }
    }
    generator <- generator$get_inherit()
    if (is.null(generator)) {
      break
    }
  }
  arguments <- as.list(row)[intersect(names(row), setdiff(argument_names, "..."))]
  do.call(class_generator$new, arguments)
}

#' Creates a data.frame with one row for each object
#'
#' @param objects A list of R6 objects that have an as_table method
#' @param columns The column names of the data.frame when there are no objects
#' @return A data.frame of the rows returned by as_table
#' @noRd
states_table <- function(objects, columns) {
  if (length(objects) == 0) {
    state_table <- data.frame(matrix(nrow = 0, ncol = length(columns)))
    colnames(state_table) <- columns
    return(state_table)
  }
  rows <- lapply(objects, function(object) object$as_table())
  columns <- names(rows[[1]])
  names(columns) <- columns
  data.frame(lapply(columns, function(column) do.call(c, lapply(rows, `[[`, column))))
}
