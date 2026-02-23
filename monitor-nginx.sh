#!/usr/bin/bash
#
# Script: monitor-nginx.sh
# Description: A simple script that will monitor nginx access log files
# produced from docker-compose.yml nginx service. It continuously
# display how many a particular HTTP code has appeared since the
# script was executed.
# Author: Elmer Rivera
# Created: Mon Feb 23 08:58:07 AM PST 2026
# Version: 0.0.1beta
#
# Usage:
# (from the same directory where docker-compose.yml is)
# $ ./monitor-nginx.sh
#
# Requirements:
# - Modern Bash (4+) [Tested on GNU bash, version 5.2.21

ACCESS_LOG="./nginx-logs/access.log"
TRACKING_FILE=".nginx.log"

# global / map to hold values
declare -A values

echo "======== Starting"

# setup tracking file
[ ! -f "$TRACKING_FILE" ] && echo 0 > "$TRACKING_FILE"

# reportying function
report() {
  # whats the last line we read
  local offset
  offset=$(cat $TRACKING_FILE)

  # open file descriptor 3 and store the access log
  exec 3< $ACCESS_LOG || return

  # create tmp file for the loop
  tmpfile=$(mktemp)

  # fill it up from the "latest" unread
  dd bs=1 skip="$offset" of=$tmpfile <&3 2>/dev/null

  # count
  while IFS= read -r line; do
    code=$(echo $line | awk '{print $9}')
    ## increment
    ((values["$code"]++))
  done < $tmpfile

  # print
  for code in "${!values[@]}"; do
    echo "http code $code: ${values[$code]}"
  done
  echo "========"

  # track it
  local new_offset
  new_offset=$(stat -c %s $ACCESS_LOG 2>/dev/null)
  echo $new_offset > $TRACKING_FILE
  exec 3<&- # close the file descriptor
  rm -f $tmpfile
}

# track changes, logrotates
inotifywait -q -m -e modify -e move_self -e delete_self "$ACCESS_LOG" |
while read -r path event file; do

  # if logrotated reset tracker to beginning
  if [[ "$event" == *"MOVE_SELF"* ]] || [[ "$event" == *"DELETE_SELF" ]]; then
    echo 0 > $TRACKING_FILE
    continue
  fi

  # if log came in
  report
done
