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
