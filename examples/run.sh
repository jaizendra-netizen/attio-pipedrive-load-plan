#!/bin/sh
# Made-up record counts for illustration only.
set -e
crystal run src/cli.cr -- --records 10000 --seats 2
crystal run src/cli.cr -- --records 80000 --seats 5 --annual --tokens-per-call 10
