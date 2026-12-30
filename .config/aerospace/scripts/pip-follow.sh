#!/bin/bash

current_workspace=$(aerospace list-workspaces --focused)

aerospace list-windows --all | grep "ピクチャーインピクチャー" | awk '{print $1}' | while read -r window_id; do
  if [ -n "$window_id" ]; then
    aerospace move-node-to-workspace --window-id "$window_id" "$current_workspace"
  fi
done
