# villager (development version)

## Bug fixes

* `previous_state` now has the initial state as its first element, during t=1. Fixes GH-103.
* `data_writer$new()` no longer deletes the results directory. A new data writer replaces the CSV files it writes and leaves other files in the directory unchanged. Fixes GH-102.

## Behaviour changes

* The agent and resource tables of the initial state have a `step` column of 0.
* Each simulation step advances the state of every village, then runs the models of every village, then records and writes every village. A model reading another village's `previous_state` gets the end of the previous step whatever the village order. An agent moved between villages is written to its new village at the step it moved.
