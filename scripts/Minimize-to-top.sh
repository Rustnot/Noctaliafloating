#!/usr/bin/env bash

TOAST_W=360
TOAST_H=120
MARGIN_X=80
MARGIN_Y=40   # 20px base margin + 200px clearance above bottom bar
STEP=0

ACTIVE_WS=$(niri msg -j workspaces | jq '.[] | select(.is_focused == true)')
WS_ID=$(echo "$ACTIVE_WS" | jq -r '.id')
OUTPUT_NAME=$(echo "$ACTIVE_WS" | jq -r '.output')
STATE_FILE="/tmp/niri-toast-state-${WS_ID}.json"

# ==========================================
# MODE 1: RESTORE (State file already exists)
# ==========================================
if [ -f "$STATE_FILE" ]; then
    SAVED_WINDOWS=$(cat "$STATE_FILE")
    COUNT=$(echo "$SAVED_WINDOWS" | jq 'length')

    for (( i=0; i<COUNT; i++ )); do
        WIN_ID=$(echo "$SAVED_WINDOWS" | jq -r ".[$i].id")
        WAS_FLOATING=$(echo "$SAVED_WINDOWS" | jq -r ".[$i].is_floating")
        ORIG_W=$(echo "$SAVED_WINDOWS" | jq -r ".[$i].width | round")
        ORIG_H=$(echo "$SAVED_WINDOWS" | jq -r ".[$i].height | round")
        ORIG_X=$(echo "$SAVED_WINDOWS" | jq -r ".[$i].x | round")
        ORIG_Y=$(echo "$SAVED_WINDOWS" | jq -r ".[$i].y | round")

        # Skip if window was closed while stacked
        EXISTS=$(niri msg -j windows | jq --argjson id "$WIN_ID" '[.[] | select(.id == $id)] | length')
        [ "$EXISTS" -eq 0 ] && continue

        niri msg action focus-window --id "$WIN_ID"
        niri msg action set-window-width "$ORIG_W"
        niri msg action set-window-height "$ORIG_H"

        if [ "$WAS_FLOATING" = "true" ]; then
            niri msg action move-floating-window -x "$ORIG_X" -y "$ORIG_Y"
        else
            niri msg action move-window-to-tiling
        fi
    done

    rm -f "$STATE_FILE"
    exit 0
fi

# ==========================================
# MODE 2: STACK (No state file exists yet)
# ==========================================
SCREEN_H=$(niri msg -j outputs | jq -r --arg out "$OUTPUT_NAME" '.[$out].logical.height')
WINDOWS_JSON=$(niri msg -j windows | jq -c --argjson ws "$WS_ID" '[.[] | select(.workspace_id == $ws)]')

COUNT=$(echo "$WINDOWS_JSON" | jq 'length')
[ "$COUNT" -eq 0 ] && exit 0

# Save original window state
echo "$WINDOWS_JSON" | jq '[.[] | {
    id: .id,
    is_floating: .is_floating,
    width: .layout.window_size[0],
    height: .layout.window_size[1],
    x: .layout.tile_pos_in_workspace_view[0],
    y: .layout.tile_pos_in_workspace_view[1]
}]' > "$STATE_FILE"

BASE_X=$MARGIN_X
BASE_Y=$((SCREEN_H - TOAST_H - MARGIN_Y))
HOZL=$MARGIN_X
for (( i=COUNT-1; i>=0; i-- )); do
    WIN_ID=$(echo "$WINDOWS_JSON" | jq -r ".[$i].id")
    IS_FLOATING=$(echo "$WINDOWS_JSON" | jq -r ".[$i].is_floating")
    
    #OFFSET=$((i * STEP))
    OFFSET=$((i ))
    TARGET_X=$((BASE_X + OFFSET))
    #TARGET_Y=$((BASE_Y - OFFSET))
    TARGET_Y=$((MARGIN_Y))
    
    niri msg action focus-window --id "$WIN_ID"

    if [ "$IS_FLOATING" = "false" ]; then
        niri msg action move-window-to-floating
    fi

    niri msg action set-window-width "$TOAST_W"
    niri msg action set-window-height "$TOAST_H"
    niri msg action move-floating-window -x "$TARGET_X" -y "$TARGET_Y"
    BASE_X=$((BASE_X+160))
done
