test_that("add_village adds villages and add_resource is deprecated", {
  village_mgr <- village_manager$new(list())

  village_mgr$add_village(village$new("a", initial_condition = function(...) NULL))
  testthat::expect_warning(
    village_mgr$add_resource(village$new("b", initial_condition = function(...) NULL)),
    "add_village"
  )

  testthat::expect_equal(sapply(village_mgr$get_villages(), function(v) v$name), c("a", "b"))
})
