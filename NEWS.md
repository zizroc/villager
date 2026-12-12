# villager (development version)

## Deprecations

* `village_manager$add_resource()` is renamed to `add_village()`. `add_resource()` still works and gives a deprecation warning. Fixes GH-120.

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
