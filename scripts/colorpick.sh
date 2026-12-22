#!/usr/bin/env bash

colors=("#0f43e7" "#e01b24" "orange" "lightblue" "#99cee4" "purple" "#ffc300" "#4d4d4d" "green" "brown" "#c8b2a1" "#620fe7" "#458588")
picked="${colors[RANDOM % ${#colors[@]}]}"

xfconf-query -c xfce4-terminal -p /color-background -n -t string -s "$picked"
