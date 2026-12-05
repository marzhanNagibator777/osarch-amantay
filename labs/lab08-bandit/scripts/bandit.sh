#!/usr/bin/env bash



if [ $# -ne 1 ]; then

    echo "usage: $0 <level>" >&2

    exit 1

fi



if ! [[ "$1" =~ ^[0-9]+$ ]]; then

    echo "error: level must be a number, got '$1'" >&2

    exit 1

fi



ssh "bandit${1}@bandit.labs.overthewire.org" -p 2220

