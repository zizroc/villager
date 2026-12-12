# villager (development version)

## Breaking changes

* villager requires R 4.1.0 or later.

## Improvements

* Recording the state of a village at each step is about 8 times faster for 1000 agents, and a simulation of 500 agents for 20 steps is about 5 times faster. `agent$as_table()` and `resource$as_table()` build their one-row data.frame without calling `data.frame()`, and `get_states()` combines the rows column by column. Fixes GH-101.

## Deprecations

* `village_manager$add_resource()` is renamed to `add_village()`. `add_resource()` still works and gives a deprecation warning. Fixes GH-120.

## Bug fixes

* `get_average_age()` divides by 365 days instead of 364. Fixes GH-119.
* `set_initial_state()` removes the village's agents, resources and model data before running the initial condition, so running a village again does not add its agents a second time. Fixes GH-118.
* `agent_manager$load()` and `resource_manager$load()` create objects of the manager's `agent_class` or `resource_class`, and pass every CSV column that matches a constructor argument. Fixes GH-121.
* `get_states()` builds its table from the `as_table()` method of each agent or resource, so a subclass's table has the columns of the class it inherits from. The extending-agents vignette's `gps_agent` only declares its new fields. Fixes GH-101.
* `remove_agent()` and `remove_resource()` leave the manager unchanged when no agent or resource has the identifier or name. Fixes GH-122.

# villager 2.1.0

## Breaking changes

* Models are called with a sixth argument, `village_mgr`. A model with five parameters from villager 2.0.0 fails with "unused argument (village_mgr)". Add `village_mgr` as the last parameter of each model.

## New features

* The `village_manager` class contains every village in a simulation. Models use the `village_mgr` argument to read or change other villages, for example to move agents between them. See the village-village-interactions vignette.
* `citation("villager")` returns the citation for the JOSS paper.

## Bug fixes

* `previous_state` now has the initial state as its first element, during t=1. Fixes GH-103.
* `data_writer$new()` no longer deletes the results directory. A new data writer replaces the CSV files it writes and leaves other files in the directory unchanged. Fixes GH-102.

## Behaviour changes

* The agent and resource tables of the initial state have a `step` column of 0.
* Each simulation step advances the state of every village, then runs the models of every village, then records and writes every village. A model reading another village's `previous_state` gets the end of the previous step whatever the village order. An agent moved between villages is written to its new village at the step it moved.
